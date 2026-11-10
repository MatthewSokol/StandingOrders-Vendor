-- SellAll: one-click "sell everything" for vendors. Item protection lives in Keepsake (a required
-- dependency): Sell All skips Confirm/Locked items, and Junk items sell when a vendor opens.

local ADDON = ...
local SA = {}
_G.SellAll = SA

local KS = _G.Keepsake
local L = KS.LEVELS
local JUNK, NORMAL = L.JUNK, L.NORMAL

-- Older addons (VendorFlip) ask SellAll about locks; they're Keepsake's answers now.
SA.LEVELS = L
SA.GetLevel = KS.GetLevel
SA.IsLocked = KS.IsLocked
SA.Guard = KS.Guard
SA.SetLevel = KS.SetLevel

-- Selling pace, matching what this client's vendors accept without dropping sales.
local BATCH, DELAY, SETTLE, MAX_PASSES, MAX_SETTLES = 4, 0.1, 0.5, 3, 6

local C = C_Container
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
      if info and info.itemID and not info.hasNoValue and filter(KS.GetLevel(info.itemID), info.itemID) then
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
      if info and info.itemID == item.id and not info.isLocked and filter(KS.GetLevel(info.itemID), info.itemID) then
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
-- The vendor button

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
    GameTooltip:AddLine("Skips items Keepsake has as Confirm or Locked, and what VendorFlip is holding to post on the AH or to disenchant.", 1, 1, 1, true)
    GameTooltip:Show()
  end)
  b:SetScript("OnLeave", GameTooltip_Hide)
end

---------------------------------------------------------------------------------------------------
-- Moving levels from SellAll test builds (SellAllDB.items) into Keepsake, once.

local function MigrateLevels()
  if type(db.items) ~= "table" then return end
  local n = KS.ImportLevels(db.items)
  db.items = nil
  db.log, db.introSeen = nil, nil -- now kept by Keepsake
  if n > 0 then Print("Moved %d item levels to Keepsake, which now handles item protection.", n) end
end

---------------------------------------------------------------------------------------------------
-- Slash commands

local function Help()
  Print("Commands:")
  print("  /sellall - sell everything except Confirm/Locked items and VendorFlip's held flips (vendor must be open)")
  print("  /sellall junk - sell only Junk items")
  print("  /sellall auto - toggle selling Junk when a vendor opens (now " .. (db.autoJunk and "on" or "off") .. ")")
  print("  /sellall status - show settings")
  print("  /sellall debug - toggle debug messages")
  print("  Item levels (Junk, Confirm, Locked) are set with Keepsake: Alt+Click items in your bags, or /keepsake help.")
end

local function Status()
  Print("Status:")
  print("  vendor open: " .. tostring(merchantOpen) .. ", auto-sell Junk: " .. tostring(db.autoJunk))
  local VF = _G.VendorFlip
  print("  VendorFlip's held flips (to post / to disenchant): " ..
    ((VF and VF.IsHeld) and "skipped by Sell All" or "VendorFlip not loaded"))
  print("  item protection: Keepsake (/keepsake status)")
end

SLASH_SELLALL1 = "/sellall"
SlashCmdList.SELLALL = function(msg)
  local cmd, rest = (msg or ""):match("^%s*(%S*)%s*(.-)%s*$")
  cmd = cmd:lower()
  if cmd == "" then
    SA:SellAll()
  elseif cmd == "junk" and rest == "" then
    SA:SellJunk()
  elseif cmd == "auto" then
    db.autoJunk = not db.autoJunk
    Print("Auto-sell Junk when a vendor opens: %s.", db.autoJunk and "on" or "off")
  elseif cmd == "status" then
    Status()
  elseif cmd == "debug" then
    db.debug = not db.debug
    Print("Debug messages %s.", db.debug and "on" or "off")
  elseif cmd == "help" then
    Help()
  else
    -- Commands that moved to Keepsake (levels, list, intro, log): pass them on.
    SlashCmdList.KEEPSAKE(msg)
  end
end

---------------------------------------------------------------------------------------------------
-- Events

local f = CreateFrame("Frame")
f:RegisterEvent("ADDON_LOADED")
f:RegisterEvent("PLAYER_LOGIN")
f:RegisterEvent("MERCHANT_SHOW")
f:RegisterEvent("MERCHANT_CLOSED")

f:SetScript("OnEvent", function(_, event, arg1)
  if event == "ADDON_LOADED" and arg1 == ADDON then
    SellAllDB = SellAllDB or {}
    db = SellAllDB
    if db.autoJunk == nil then db.autoJunk = true end
  elseif event == "PLAYER_LOGIN" then
    MigrateLevels()
    CreateMerchantButton()
  elseif event == "MERCHANT_SHOW" then
    merchantOpen = true
    if db.autoJunk then C_Timer.After(0.3, function() SA:SellJunk(true) end) end
  elseif event == "MERCHANT_CLOSED" then
    merchantOpen = false
  end
end)
