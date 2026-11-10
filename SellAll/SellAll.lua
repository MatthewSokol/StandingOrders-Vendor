-- SellAll: one-click "sell everything" for vendors, with per-item favorite levels that every
-- item-losing action (vendor, disenchant, destroy, trade, mail) honors.
--
-- Levels (stored per item ID, account wide):
--   Junk     sold automatically when a vendor opens
--   Normal   sold by Sell All (the default, stored as nil)
--   Confirm  "levelling favorite": meant to ask first. No confirm window yet, so for now it acts as Locked
--   Locked   never sold, disenchanted, destroyed, traded or mailed until you lower it

local ADDON = ...
local SA = {}
_G.SellAll = SA

local JUNK, NORMAL, CONFIRM, LOCK = 1, 2, 3, 4
SA.LEVELS = { JUNK = JUNK, NORMAL = NORMAL, CONFIRM = CONFIRM, LOCK = LOCK }

local NAMES = { [JUNK] = "Junk", [NORMAL] = "Normal", [CONFIRM] = "Confirm", [LOCK] = "Locked" }
local COLORS = { [JUNK] = "ff9d9d9d", [NORMAL] = "ffffffff", [CONFIRM] = "ffffd100", [LOCK] = "ffff4040" }
local ICONS = {
  [JUNK] = "Interface\\Buttons\\UI-GroupLoot-Coin-Up",
  [CONFIRM] = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_1",
  [LOCK] = "Interface\\Icons\\INV_Misc_Key_03",
}
-- Spells that destroy the item you click: Disenchant, Prospecting, Milling (ignored if the client lacks them).
local DESTRUCTIVE_SPELLS = { 13262, 31252, 51005 }
local DELETE_POPUPS = { DELETE_ITEM = true, DELETE_GOOD_ITEM = true, DELETE_QUEST_ITEM = true, DELETE_GOOD_QUEST_ITEM = true }

-- Selling pace, matching what this client's vendors accept without dropping sales.
local BATCH, DELAY, SETTLE, MAX_PASSES, MAX_SETTLES = 4, 0.1, 0.5, 3, 6

local C = C_Container
local GetItemInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo
local IsCurrentSpell = (C_Spell and C_Spell.IsCurrentSpell) or IsCurrentSpell
local NUM_BAGS = NUM_BAG_SLOTS or 4

local db
local merchantOpen = false

---------------------------------------------------------------------------------------------------
-- Output

local function Print(msg, ...)
  if select("#", ...) > 0 then msg = msg:format(...) end
  DEFAULT_CHAT_FRAME:AddMessage("|cff33ff99SellAll|r: " .. msg)
end

local function Debug(msg, ...)
  if db and db.debug then Print("|cff888888[debug]|r " .. msg, ...) end
end

local function Err(msg)
  UIErrorsFrame:AddMessage(msg, 1, 0.2, 0.2)
  Print("|cffff4040%s|r", msg)
end

local function Money(copper)
  if copper < 0 then return "-" .. Money(-copper) end
  if GetCoinTextureString then return GetCoinTextureString(copper) end
  return GetMoneyString and GetMoneyString(copper) or (copper .. "c")
end

local function LinkID(link) return link and tonumber(link:match("item:(%d+)")) end

local function ItemLink(id) return select(2, GetItemInfo(id)) or ("item:" .. id) end

local function LevelText(level)
  local text = "|c" .. COLORS[level] .. NAMES[level] .. "|r"
  if level == CONFIRM then text = text .. " (no confirm window yet: acts as Locked)" end
  return text
end

---------------------------------------------------------------------------------------------------
-- Levels and the guard every action goes through

function SA.GetLevel(id) return (id and db and db.items[id]) or NORMAL end

-- True when the item must not leave your bags without you lowering its level first.
function SA.IsLocked(id) return SA.GetLevel(id) >= CONFIRM end

local RefreshBags -- defined with the bag hooks below

function SA.SetLevel(id, level, link)
  if not id then return end
  db.items[id] = (level ~= NORMAL) and level or nil
  Print("%s is now %s.", link or ItemLink(id), LevelText(level))
  RefreshBags()
end

-- The one check for any action that would lose an item. Returns true (and shows the error) when the
-- item is locked, so callers just do: if SA.Guard(id, link, "sell") then <undo or block> end
function SA.Guard(id, link, action)
  if not SA.IsLocked(id) then return false end
  local level = SA.GetLevel(id)
  Err(("%s is %s. Unfavorite it to %s it (Alt+Right-click it in your bags, or /sellall normal <item>).")
    :format(link or ItemLink(id), NAMES[level], action))
  Debug("blocked %s of item %d (level %s)", action, id, NAMES[level])
  return true
end

---------------------------------------------------------------------------------------------------
-- Selling

-- Items VendorFlip bought to post on the AH or to disenchant (its flip ledger). Sell All leaves them
-- alone; Junk is your own call, so the Junk run still sells them.
local function HeldByVendorFlip(id)
  local VF = _G.VendorFlip
  if not (VF and VF.IsHeld and id) then return false end
  local ok, held = pcall(VF.IsHeld, id)
  return ok and held == true
end

local function SellAllFilter(level, id) return level == JUNK or (level == NORMAL and not HeldByVendorFlip(id)) end
local function JunkFilter(level) return level == JUNK end

-- For VendorFlip's autopilot: this version skips its held flips and calls back when done.
SA.SkipsHeldFlips = true

-- Sellable slots that pass the filter. `pending` counts matching slots still locked by an earlier sale.
local function Collect(filter)
  local list, pending = {}, 0
  for bag = 0, NUM_BAGS do
    for slot = 1, C.GetContainerNumSlots(bag) do
      local info = C.GetContainerItemInfo(bag, slot)
      if info and info.itemID and not info.hasNoValue and filter(SA.GetLevel(info.itemID), info.itemID) then
        if info.isLocked then
          pending = pending + 1
        else
          list[#list + 1] = { bag = bag, slot = slot, id = info.itemID }
        end
      end
    end
  end
  return list, pending
end

local run = 0

-- onDone(soldStacks, moneyGained, stacksLeft): called when the run ends (not if a newer run replaced it).
local function StartSelling(filter, label, quiet, onDone)
  if not merchantOpen then
    if not quiet then Err("Talk to a vendor first.") end
    return
  end
  local queue = Collect(filter)
  if #queue == 0 then
    if not quiet then Print("Nothing to sell.") end
    if onDone then onDone(0, 0, 0) end
    return
  end

  run = run + 1
  local id, passes, settles = run, 0, 0
  local startMoney, startCount = GetMoney(), #queue
  local Step, Verify
  Debug("%s: %d stacks queued", label, startCount)

  local function Finish()
    if id ~= run then return end
    local left = #(Collect(filter))
    local sold, gained = math.max(0, startCount - left), GetMoney() - startMoney
    Print("%s: sold %d of %d stacks for %s.", label, sold, startCount, Money(gained))
    if left > 0 and merchantOpen then Print("%d left (the vendor was busy). Click again to sell the rest.", left) end
    if onDone then onDone(sold, gained, left) end
  end

  function Step()
    if id ~= run then return end
    if not merchantOpen then return Finish() end -- never "use" items once the vendor is gone
    for _ = 1, BATCH do
      local item = table.remove(queue, 1)
      if not item then break end
      local info = C.GetContainerItemInfo(item.bag, item.slot)
      -- Bags can change mid-run: only sell a slot that still holds the same, still-allowed item.
      if info and info.itemID == item.id and not info.isLocked and filter(SA.GetLevel(info.itemID), info.itemID) then
        C.UseContainerItem(item.bag, item.slot)
      end
    end
    if #queue > 0 then C_Timer.After(DELAY, Step) else C_Timer.After(SETTLE, Verify) end
  end

  function Verify()
    if id ~= run then return end
    if not merchantOpen then return Finish() end
    local pending
    queue, pending = Collect(filter)
    if pending > 0 and settles < MAX_SETTLES then
      settles = settles + 1
      return C_Timer.After(SETTLE, Verify)
    end
    if #queue == 0 or passes >= MAX_PASSES then return Finish() end
    passes = passes + 1
    Step()
  end

  Step()
end

function SA:SellAll(onDone) StartSelling(SellAllFilter, "Sell All", nil, onDone) end
function SA:SellJunk(quiet) StartSelling(JunkFilter, "Junk", quiet) end

---------------------------------------------------------------------------------------------------
-- Guard: vendor. Selling can't be blocked before it happens (right-click, drag to vendor, other
-- addons' auto-sell), so any locked item that lands in the buyback list is bought straight back.
-- One per pass, with a pause, so a stale list can never make us buy back the wrong slot.

local rescuing = false

local function RescueBuyback()
  if rescuing or not merchantOpen then return end
  for i = GetNumBuybackItems(), 1, -1 do
    local link = GetBuybackItemLink(i)
    local id = LinkID(link)
    if id and SA.IsLocked(id) then
      rescuing = true
      SA.Guard(id, link, "sell")
      Print("Bought %s back.", link)
      BuybackItem(i)
      C_Timer.After(0.7, function()
        rescuing = false
        RescueBuyback()
      end)
      return
    end
  end
end

local rescueQueued = false
local function QueueRescue()
  if rescueQueued then return end
  rescueQueued = true
  C_Timer.After(0.2, function()
    rescueQueued = false
    RescueBuyback()
  end)
end

---------------------------------------------------------------------------------------------------
-- Guard: disenchant / prospect / mill (cancel the targeting cursor before the click lands)

local function DestructiveSpellTargeting()
  if not (SpellIsTargeting() and IsCurrentSpell) then return false end
  for _, spellID in ipairs(DESTRUCTIVE_SPELLS) do
    if IsCurrentSpell(spellID) then return true, spellID end
  end
  return false
end

---------------------------------------------------------------------------------------------------
-- Guard: destroy (hide the delete confirmation and put the item back)

local function HookDestroy()
  if not StaticPopup_Show then return end
  hooksecurefunc("StaticPopup_Show", function(which)
    if not DELETE_POPUPS[which] then return end
    local kind, id, link = GetCursorInfo()
    if kind == "item" and SA.Guard(id, link, "destroy") then
      StaticPopup_Hide(which)
      ClearCursor()
    end
  end)
end

---------------------------------------------------------------------------------------------------
-- Guard: trade and mail (take a locked item back out as soon as it's put in)

local function CheckTrade(slot)
  local link = GetTradePlayerItemLink(slot)
  if link and SA.Guard(LinkID(link), link, "trade") then
    ClearCursor()
    ClickTradeButton(slot) -- picks the item up off the trade window...
    ClearCursor()          -- ...and drops it back in your bags
  end
end

local function CheckMail()
  for i = 1, ATTACHMENTS_MAX_SEND or 12 do
    local link = GetSendMailItemLink(i)
    if link and SA.Guard(LinkID(link), link, "mail") then
      ClickSendMailItemButton(i, true) -- true = remove the attachment
    end
  end
end

---------------------------------------------------------------------------------------------------
-- Bag buttons: level icons, Alt+Click to change levels, and the disenchant guard

local hooked = setmetatable({}, { __mode = "k" })
local hookedCount = 0

local function ButtonSlot(btn)
  if btn.GetBagID then return btn:GetBagID(), btn:GetID() end
  local parent = btn:GetParent()
  return parent and parent:GetID(), btn:GetID()
end

local function UpdateButton(btn)
  local bag, slot = ButtonSlot(btn)
  local info = bag and slot and C.GetContainerItemInfo(bag, slot)
  local icon = ICONS[info and SA.GetLevel(info.itemID) or NORMAL]
  local tex = btn.sellAllIcon
  if icon then
    if not tex then
      tex = btn:CreateTexture(nil, "OVERLAY", nil, 7)
      tex:SetSize(14, 14)
      tex:SetPoint("TOPLEFT", 1, -1)
      btn.sellAllIcon = tex
    end
    tex:SetTexture(icon)
    tex:Show()
  elseif tex then
    tex:Hide()
  end
end

local function PreClick(btn, mouse)
  btn.sellAllHandled = nil
  local bag, slot = ButtonSlot(btn)
  local info = bag and slot and C.GetContainerItemInfo(bag, slot)
  if not info or not info.itemID then return end

  -- Alt+Left-click raises protection (Junk > Normal > Confirm > Locked); Alt+Right-click lowers it.
  if IsAltKeyDown() and not IsShiftKeyDown() and not IsControlKeyDown() then
    local cur = SA.GetLevel(info.itemID)
    local new = math.max(JUNK, math.min(LOCK, cur + (mouse == "LeftButton" and 1 or -1)))
    btn.sellAllHandled, btn.sellAllCursorEmpty = true, GetCursorInfo() == nil
    if new == cur then
      Print("%s is already %s.", info.hyperlink, LevelText(cur))
    else
      SA.SetLevel(info.itemID, new, info.hyperlink)
    end
    return
  end

  local destructive, spellID = DestructiveSpellTargeting()
  if destructive then
    Debug("click on item %d while targeting spell %d", info.itemID, spellID)
    local action = spellID == 13262 and "disenchant" or (spellID == 31252 and "prospect" or "mill")
    if SA.Guard(info.itemID, info.hyperlink, action) then
      SpellStopTargeting()
      btn.sellAllHandled, btn.sellAllCursorEmpty = true, GetCursorInfo() == nil
    end
  end
end

local function PostClick(btn)
  -- If the default click went on to pick the item up, put it back.
  if btn.sellAllHandled and btn.sellAllCursorEmpty and GetCursorInfo() then ClearCursor() end
  btn.sellAllHandled = nil
end

local function HookButton(btn)
  if hooked[btn] then return end
  hooked[btn] = true
  hookedCount = hookedCount + 1
  btn:HookScript("PreClick", PreClick)
  btn:HookScript("PostClick", PostClick)
end

local function UpdateFrame(frame)
  if not (frame and frame.EnumerateValidItems and frame:IsShown()) then return end
  for _, btn in frame:EnumerateValidItems() do
    HookButton(btn)
    UpdateButton(btn)
  end
end

-- Not ContainerFrameUtil_EnumerateContainerFrames: it builds its list lazily, and building it from
-- addon code taints it.
local function BagFrames()
  local frames = {}
  if ContainerFrameCombinedBags then frames[#frames + 1] = ContainerFrameCombinedBags end
  for i = 1, NUM_CONTAINER_FRAMES or 13 do
    local f = _G["ContainerFrame" .. i]
    if f then frames[#frames + 1] = f end
  end
  return frames
end

function RefreshBags()
  for _, frame in ipairs(BagFrames()) do UpdateFrame(frame) end
end

local function HookBags()
  for _, frame in ipairs(BagFrames()) do
    if frame.UpdateItems then hooksecurefunc(frame, "UpdateItems", UpdateFrame) end
  end
end

---------------------------------------------------------------------------------------------------
-- Tooltip line and the vendor button

local function HookTooltip()
  if not (TooltipDataProcessor and Enum and Enum.TooltipDataType) then return end
  TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tip, data)
    local level = SA.GetLevel(data and data.id)
    if level ~= NORMAL then tip:AddLine("SellAll: " .. LevelText(level)) end
  end)
end

local function CreateMerchantButton()
  if not MerchantFrame or SellAllMerchantButton then return end
  local b = CreateFrame("Button", "SellAllMerchantButton", MerchantFrame, "UIPanelButtonTemplate")
  b:SetSize(90, 22)
  b:SetText("Sell All")
  b:SetPoint("TOPRIGHT", MerchantFrame, "BOTTOMRIGHT", 0, -2)
  b:SetScript("OnClick", function() SA:SellAll() end)
  b:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine("Sell All")
    GameTooltip:AddLine("Sells every bag item with a vendor price, no confirmation.", 1, 1, 1, true)
    GameTooltip:AddLine("Skips Confirm and Locked items, and what VendorFlip is holding to post on the AH or to disenchant.", 1, 1, 1, true)
    GameTooltip:Show()
  end)
  b:SetScript("OnLeave", GameTooltip_Hide)
end

---------------------------------------------------------------------------------------------------
-- Slash commands

local function ListItems()
  local any = false
  for _, level in ipairs({ JUNK, CONFIRM, LOCK }) do
    for id, l in pairs(db.items) do
      if l == level then
        any = true
        Print("%s: %s", LevelText(level), ItemLink(id))
      end
    end
  end
  if not any then Print("No items are marked. Alt+Click an item in your bags to mark it.") end
end

local function Help()
  Print("Commands:")
  print("  /sellall - sell everything except Confirm/Locked items and VendorFlip's held flips (vendor must be open)")
  print("  /sellall junk - sell only Junk items")
  print("  /sellall junk|normal|confirm|lock <item link or ID> - set an item's level")
  print("  /sellall list - show marked items")
  print("  /sellall auto - toggle selling Junk when a vendor opens (now " .. (db.autoJunk and "on" or "off") .. ")")
  print("  /sellall status - check which guards are active")
  print("  /sellall debug - toggle debug messages")
  print("  In bags: Alt+Left-click raises protection, Alt+Right-click lowers it.")
end

local function Status()
  Print("Status:")
  print("  vendor open: " .. tostring(merchantOpen) .. ", auto-sell Junk: " .. tostring(db.autoJunk))
  print("  bag buttons hooked: " .. hookedCount .. " (open your bags to hook more)")
  print("  disenchant guard: " .. (IsCurrentSpell and "on" or "OFF (IsCurrentSpell missing)"))
  print("  destroy guard: " .. (StaticPopup_Show and "on" or "OFF"))
  print("  tooltip line: " .. ((TooltipDataProcessor and "on") or "OFF"))
  print("  trade/mail/vendor buyback guards: on")
  local VF = _G.VendorFlip
  print("  VendorFlip's held flips (to post / to disenchant): " ..
    ((VF and VF.IsHeld) and "skipped by Sell All" or "VendorFlip not loaded"))
  if C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded("ArkInventory") then
    print("  |cffffd100ArkInventory is loaded: Alt+Click, bag icons and the disenchant guard only work in the default bags.|r")
  end
end

local LEVEL_CMDS = { junk = JUNK, normal = NORMAL, confirm = CONFIRM, lock = LOCK, locked = LOCK }

SLASH_SELLALL1 = "/sellall"
SlashCmdList.SELLALL = function(msg)
  local cmd, rest = (msg or ""):match("^%s*(%S*)%s*(.-)%s*$")
  cmd = cmd:lower()
  if cmd == "" then
    SA:SellAll()
  elseif LEVEL_CMDS[cmd] and rest ~= "" then
    local id = LinkID(rest) or tonumber(rest)
    if not id then return Err("Shift-click an item into the command, or give its item ID.") end
    SA.SetLevel(id, LEVEL_CMDS[cmd], rest:match("|c.-|r") or ItemLink(id))
  elseif cmd == "junk" then
    SA:SellJunk()
  elseif cmd == "list" then
    ListItems()
  elseif cmd == "auto" then
    db.autoJunk = not db.autoJunk
    Print("Auto-sell Junk when a vendor opens: %s.", db.autoJunk and "on" or "off")
  elseif cmd == "status" then
    Status()
  elseif cmd == "debug" then
    db.debug = not db.debug
    Print("Debug messages %s.", db.debug and "on" or "off")
  else
    Help()
  end
end

---------------------------------------------------------------------------------------------------
-- Events

local f = CreateFrame("Frame")
f:RegisterEvent("ADDON_LOADED")
f:RegisterEvent("PLAYER_LOGIN")
f:RegisterEvent("MERCHANT_SHOW")
f:RegisterEvent("MERCHANT_CLOSED")
f:RegisterEvent("MERCHANT_UPDATE")
f:RegisterEvent("BAG_UPDATE_DELAYED")
f:RegisterEvent("TRADE_PLAYER_ITEM_CHANGED")
f:RegisterEvent("MAIL_SEND_INFO_UPDATE")

f:SetScript("OnEvent", function(_, event, arg1)
  if event == "ADDON_LOADED" and arg1 == ADDON then
    SellAllDB = SellAllDB or {}
    db = SellAllDB
    db.items = db.items or {}
    if db.autoJunk == nil then db.autoJunk = true end
  elseif event == "PLAYER_LOGIN" then
    HookBags()
    HookTooltip()
    HookDestroy()
    CreateMerchantButton()
  elseif event == "MERCHANT_SHOW" then
    merchantOpen = true
    if db.autoJunk then C_Timer.After(0.3, function() SA:SellJunk(true) end) end
    QueueRescue()
  elseif event == "MERCHANT_CLOSED" then
    merchantOpen = false
  elseif event == "MERCHANT_UPDATE" then
    QueueRescue()
  elseif event == "BAG_UPDATE_DELAYED" then
    RefreshBags()
    if merchantOpen then QueueRescue() end
  elseif event == "TRADE_PLAYER_ITEM_CHANGED" then
    if arg1 then CheckTrade(arg1) end
  elseif event == "MAIL_SEND_INFO_UPDATE" then
    CheckMail()
  end
end)
