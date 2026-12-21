-- Standing Orders: Vendor (folder StandingOrders_Vendor, global StandingOrdersVendor): one-click selling at vendors, three ways: Sell All, Sell up to a quality, and Sell Junk.
-- Item protection lives in Custodian (an optional dependency): with it, every mode skips Confirm/Locked
-- items and Junk means Custodian Junk, going by the mark of the copy in each bag slot when Custodian has
-- per-copy marks. Without it Vendor still works, warns at login, and Junk means gray.

local ADDON = ...
local SA = {}
_G.StandingOrdersVendor = SA

-- Custodian is loaded first when installed (## OptionalDeps). StandingOrdersQuartermaster is its old name.
local KS = _G.StandingOrdersCustodian or _G.StandingOrdersQuartermaster
local JUNK, NORMAL, CONFIRM, LOCK = 1, 2, 3, 4
SA.LEVELS = KS and KS.LEVELS or { JUNK = JUNK, NORMAL = NORMAL, CONFIRM = CONFIRM, LOCK = LOCK }

-- Selling pace, matching what this client's vendors accept without dropping sales.
local BATCH, DELAY, SETTLE, MAX_PASSES, MAX_SETTLES = 4, 0.1, 0.5, 3, 6

local C = C_Container
local GetItemInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo
local NUM_BAGS = NUM_BAG_SLOTS or 4
local CUSTODIAN_URL = "curseforge.com/projects/1806484"

-- The addon's icon (the .toc's IconTexture), shown in chat, the button tooltips and the settings panel.
local ICON = "Interface\\AddOns\\" .. ADDON .. "\\Icon"
local ICON_TAG = "|T" .. ICON .. ":0|t" -- sized to the text it sits in

-- Qualities the "up to" picker offers: Poor (gray) to Epic.
local MAX_QUALITY = 4
local AUTOPILOT_MODES = { "off", "junk", "quality", "all" }

local db
local merchantOpen = false

---------------------------------------------------------------------------------------------------
-- Output

local function Print(msg, ...)
  if select("#", ...) > 0 then msg = msg:format(...) end
  DEFAULT_CHAT_FRAME:AddMessage(ICON_TAG .. " |cff33ff99Standing Orders: Vendor|r: " .. msg)
end

-- Chat logging (wow-mod-dev ui.md §5): off, basic or verbose. It limits logging only: sale
-- summaries, warnings, errors and replies to commands always use Print. Log("basic") is for routine
-- lines, Debug() for verbose detail. The default is off on every build (the user's choice); only a
-- choice the player made is saved (db.chatLog), so changing the default later reaches everyone who never chose.
local LOG_LEVELS = { off = 0, basic = 1, verbose = 2 }
SA.LOG_LEVELS = LOG_LEVELS

-- A dev build's version came from git describe (install.ps1) or is still the unfilled token.
local function IsDevVersion(v)
  v = v or ""
  return v == "" or v == "dev" or v:find("@project%-version@") ~= nil or v:find("%-g%x+") ~= nil
    or v:find("dirty", 1, true) ~= nil or v:find("candidate/", 1, true) ~= nil
    or v:find("^%x+$") ~= nil -- git describe --always with no tag: a bare hash
end
SA.IsDevVersion = IsDevVersion

local function IsDevBuild()
  local get = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
  return IsDevVersion(get and get(ADDON, "Version"))
end
SA.IsDevBuild = IsDevBuild

function SA.ChatLevel()
  return (db and LOG_LEVELS[db.chatLog or ""] and db.chatLog) or "off"
end

-- One-time upgrade (wow-mod-dev 1.13.0): dev builds used to show Basic when nothing was chosen, and
-- now everything starts at Off. An existing dev install with no saved choice keeps Basic, saved as
-- its own choice; a fresh install starts at Off. A saved choice is never changed. The flag makes it
-- run once.
function SA.UpgradeChatLog(t, existed, dev)
  if t.chatLogDefaultOff then return end
  if existed and dev and t.chatLog == nil then t.chatLog = "basic" end
  t.chatLogDefaultOff = true
end

local function LogText()
  local level = SA.ChatLevel()
  if db and LOG_LEVELS[db.chatLog or ""] then return level end
  return level .. " (the default)"
end

-- Every logged line is kept (the last 200) so Mechanic's console can show it, whatever the chat
-- level. SA.OnDebug is set by Mechanic.lua when Mechanic is installed.
local debugBuffer = {}
SA.debugBuffer = debugBuffer

local function Log(level, msg, ...)
  if select("#", ...) > 0 then msg = msg:format(...) end
  debugBuffer[#debugBuffer + 1] = msg
  if #debugBuffer > 200 then table.remove(debugBuffer, 1) end
  if SA.OnDebug then SA.OnDebug(msg) end
  if LOG_LEVELS[SA.ChatLevel()] >= LOG_LEVELS[level] then
    Print(level == "verbose" and ("|cff888888[debug]|r " .. msg) or msg)
  end
end
SA.Log = Log

local function Debug(msg, ...) Log("verbose", msg, ...) end

-- Test journal (wow-mod-dev): a short capped log in StandingOrdersVendorDB, each entry stamped with this build's
-- version, which tools/release-check.js reads after the game exits to tick release-checklist steps.
-- Step ids match TESTING.md. Only counts and results go in: never names.
local JOURNAL_MAX = 200
local GetMetadata = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata

local function Journal(step, ok, info)
  if not (db and step) then return end
  db.journal = db.journal or {}
  local j = db.journal
  j[#j + 1] = { t = time(), v = GetMetadata and GetMetadata(ADDON, "Version") or "?", step = step,
    ok = ok and true or false, info = info }
  while #j > JOURNAL_MAX do table.remove(j, 1) end
end

local function Err(msg)
  UIErrorsFrame:AddMessage(msg, 1, 0.2, 0.2)
  Print("|cffff4040%s|r", msg)
end

-- The demo tour (Demo.lua, /sov demo) shows features but never acts: while SA.demo is on, every action
-- that sells, marks or writes another addon's data starts here and stops. quiet: automatic runs say nothing.
-- A sell button clicked during the demo shows the summary a real sale would print, with made-up numbers
-- and a DEMO marker (hidden in screenshot mode), and sells nothing.
local DEMO_SALES = { ["Junk"] = { 6, 12000 }, ["Sell All"] = { 14, 34500 } }
local function DemoBlocked(quiet, saleLabel)
  if not SA.demo then return false end
  if quiet then return true end
  if saleLabel then
    local sale = DEMO_SALES[saleLabel] or { 9, 21000 } -- Up to <quality>
    local n, copper = sale[1], sale[2]
    local copperText = GetCoinTextureString and GetCoinTextureString(copper)
      or (GetMoneyString and GetMoneyString(copper)) or (copper .. "c")
    Print("%s: sold %d of %d stacks for %s.%s", saleLabel, n, n, copperText,
      SA.demoShots and "" or "  |cffff4040DEMO|r (nothing was sold)")
  else
    Print("Not in demo mode: the tour only shows what this does. /sov demo off ends it.")
  end
  return true
end
SA.DemoBlocked = DemoBlocked

-- LagLens (optional, API.md): Vendor's work and state in its lag snapshots, so a hitch at a vendor can be
-- told apart from other addons. Every call is guarded: nothing happens without LagLens. Keys are constant
-- words; no item, player or chat text is ever sent.
local LL = rawget(_G, "LagLens")
local Clock = rawget(_G, "GetTimePreciseSec")
local lag = { scanMs = 0, queued = 0, lastSold = 0, selling = false }
-- The worst scan in two 30-second slots (this one and the one before), so the worst covers the last 30 to
-- 60 seconds, ages out with no new scan, and costs no table per scan.
local slot = { cur = -1, curMs = 0, curAt = 0, prev = -1, prevMs = 0, prevAt = 0 }
local function LagCount(key, n) if LL and LL.Count then LL.Count(ADDON, key, n) end end
local function LagMark(text) if LL and LL.Mark then LL.Mark(ADDON, text) end end
-- A bag scan's time in ms: the latest, and the slot's worst (see slot above).
local function LagScan(started, slots)
  LagCount("bagSlots", slots)
  if not (Clock and started) then return end
  local now = Clock()
  local ms = (now - started) * 1000
  lag.scanMs = ms
  local b = math.floor(now / 30)
  if b ~= slot.cur then
    if slot.cur == b - 1 then slot.prev, slot.prevMs, slot.prevAt = slot.cur, slot.curMs, slot.curAt
    else slot.prev, slot.prevMs, slot.prevAt = -1, 0, 0 end
    slot.cur, slot.curMs, slot.curAt = b, 0, 0
  end
  if ms >= slot.curMs then slot.curMs, slot.curAt = ms, now end
end
if LL and LL.Provide then
  LL.Provide(ADDON, function()
    -- Read only: the worst of the slots still inside the window (0 and age -1 when none are).
    local worst, at = 0, nil
    if Clock then
      local b = math.floor(Clock() / 30)
      if slot.cur == b or slot.cur == b - 1 then worst, at = slot.curMs, slot.curAt end
      if slot.prev == b - 1 and slot.prevMs > worst then worst, at = slot.prevMs, slot.prevAt end
    end
    local age = at and math.floor(Clock() - at) or -1
    return {
      selling = lag.selling, queued = lag.queued, lastSold = lag.lastSold,
      scanMs = math.floor(lag.scanMs * 100) / 100, worstScanMs = math.floor(worst * 100) / 100,
      worstScanAge = age, autopilot = db and db.autopilot or "?", autoMark = db and db.autoMark or false,
      custodian = KS ~= nil, demo = SA.demo or false,
    }
  end)
end

local function Money(copper)
  if copper < 0 then return "-" .. Money(-copper) end
  if GetCoinTextureString then return GetCoinTextureString(copper) end
  return GetMoneyString and GetMoneyString(copper) or (copper .. "c")
end

local QUALITY_FALLBACK = { [0] = "Poor", "Common", "Uncommon", "Rare", "Epic" }

local function QualityName(q)
  return _G["ITEM_QUALITY" .. q .. "_DESC"] or QUALITY_FALLBACK[q] or tostring(q)
end

-- The quality's name in its own color.
local function QualityText(q)
  local hex
  if C_Item and C_Item.GetItemQualityColor then
    local ok, _, _, _, h = pcall(C_Item.GetItemQualityColor, q)
    if ok then hex = h end
  end
  if not hex and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q] then hex = ITEM_QUALITY_COLORS[q].hex end
  if type(hex) == "string" then
    if hex:sub(1, 2) == "|c" then return hex .. QualityName(q) .. "|r" end
    return "|c" .. hex .. QualityName(q) .. "|r"
  end
  return QualityName(q)
end

---------------------------------------------------------------------------------------------------
-- Levels (Custodian when it's installed)

-- Without Custodian, levels kept by Vendor test builds (StandingOrdersVendorDB.items, left in place so Custodian can
-- import them later) still count, and gray items are Junk.
local function Level(id, quality)
  if KS then return KS.GetLevel(id) end
  local kept = id and db and db.items and db.items[id]
  if kept then return kept end
  if quality == nil and id then quality = select(3, GetItemInfo(id)) end
  return quality == 0 and JUNK or NORMAL
end

-- The level that counts for the copy in a bag slot. With per-copy marks (Custodian 1.2.0, GetSlotLevel) a
-- copy can differ from its item: a BoE item you've equipped is yours, so its item's Junk mark doesn't sell
-- it, and a copy locked on its own stays though its item is Junk. Without GetSlotLevel (Custodian 1.1.0),
-- or if it fails: the item's mark, as before.
local slotLevelFailed = false
local function SlotLevel(bag, slot, id, quality)
  if KS and KS.GetSlotLevel and bag and slot then
    local ok, level = pcall(KS.GetSlotLevel, bag, slot)
    if ok and type(level) == "number" then return level end
    if not slotLevelFailed then
      slotLevelFailed = true
      Debug("Custodian's GetSlotLevel failed (%s): selling by item marks", tostring(level))
    end
  end
  return Level(id, quality)
end

-- Older addons (VendorFlip) ask Vendor about locks; they're Custodian's answers when it's installed. These
-- stay the item's mark: they get an item ID, not a bag slot.
SA.GetLevel = function(id) return Level(id) end
SA.IsLocked = function(id) return Level(id) >= CONFIRM end
SA.Guard = KS and KS.Guard or function() return false end
SA.SetLevel = KS and KS.SetLevel or function() end

---------------------------------------------------------------------------------------------------
-- Selling

-- Items VendorFlip bought to post on the AH or to disenchant (its flip ledger). Sell All and Sell up
-- to a quality leave them alone; Junk is your own call, so Junk runs still sell them.
local function HeldByVendorFlip(id)
  local VF = _G.VendorFlip
  if not (VF and VF.IsHeld and id) then return false end
  local ok, held = pcall(VF.IsHeld, id)
  return ok and held == true
end

-- Crafting materials: Trade Goods (cloth, herbs, ore, leather...) and Reagents, or anything the client
-- flags as a crafting reagent.
local TRADEGOODS = (Enum and Enum.ItemClass and Enum.ItemClass.Tradegoods) or 7
local REAGENT = (Enum and Enum.ItemClass and Enum.ItemClass.Reagent) or 5
local GetItemInfoInstant = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant

local function IsCraftingMat(id)
  local classID = GetItemInfoInstant and select(6, GetItemInfoInstant(id))
  if classID == TRADEGOODS or classID == REAGENT then return true end
  return select(17, GetItemInfo(id)) == true
end

-- White (Common) crafting materials are kept out of "up to a quality" selling and auto-marking
-- unless the setting to include them is on. Gear, weapons and everything else white still count.
local function KeepWhiteMat(id, quality)
  return quality == 1 and not db.includeWhiteMats and IsCraftingMat(id)
end

-- Filters get (level, itemID, quality).
local function SellAllFilter(level, id) return level == JUNK or (level == NORMAL and not HeldByVendorFlip(id)) end
local function JunkFilter(level) return level == JUNK end
local function UpToFilter(maxQuality)
  return function(level, id, quality)
    if level == JUNK then return true end
    return level == NORMAL and quality ~= nil and quality <= maxQuality and not KeepWhiteMat(id, quality)
      and not HeldByVendorFlip(id)
  end
end

-- For VendorFlip's autopilot: this version skips its held flips and calls back when done.
SA.SkipsHeldFlips = true

-- Whether the filter sells the item in this slot, by its copy's level. A copy kept only by a mark of its
-- own (its item's mark would have sold it) also returns that level, for the test journal.
local function Allowed(filter, info, bag, slot)
  local id, quality = info.itemID, info.quality
  local level = SlotLevel(bag, slot, id, quality)
  if filter(level, id, quality) then return true end
  local item = Level(id, quality)
  if item ~= level and filter(item, id, quality) then return false, level end
  return false
end

-- Sellable slots that pass the filter. `pending` counts matching slots still locked by an earlier sale;
-- `kept` counts copies kept by a mark of their own, by kind: "normal" (soulbound now, or marked Normal on
-- their own) or "protected" (Disenchant, Mail, Locked or Always on me on their own).
local function Collect(filter)
  local list, pending, kept = {}, 0, { normal = 0, protected = 0 }
  local started, slots = Clock and Clock(), 0
  for bag = 0, NUM_BAGS do
    for slot = 1, C.GetContainerNumSlots(bag) do
      slots = slots + 1
      local info = C.GetContainerItemInfo(bag, slot)
      if info and info.itemID and not info.hasNoValue then
        local allowed, copyLevel = Allowed(filter, info, bag, slot)
        if copyLevel then
          local kind = copyLevel == NORMAL and "normal" or "protected"
          kept[kind] = kept[kind] + 1
        end
        if allowed and info.isLocked then
          pending = pending + 1
        elseif allowed then
          list[#list + 1] = { bag = bag, slot = slot, id = info.itemID }
        end
      end
    end
  end
  LagScan(started, slots)
  return list, pending, kept
end

local run = 0

-- onDone(soldStacks, moneyGained, stacksLeft): called when the run ends (not if a newer run replaced it).
-- step: the test journal's step id for a run the player started (quiet runs from the autopilot have none).
local function StartSelling(filter, label, quiet, onDone, step)
  if DemoBlocked(quiet, label) then return "demo" end
  if quiet then step = nil end
  if not merchantOpen then
    if not quiet then Err("Talk to a vendor first.") end
    return
  end
  local queue, _, kept = Collect(filter)
  for kind, n in pairs(kept) do
    if n > 0 then -- the test journal: copies kept by a mark of their own (TESTING.md 2.2.36)
      Debug("%s: %d kept by their copy's own mark (%s)", label, n, kind)
      Journal("acc-copy-" .. kind, true, n .. " kept")
    end
  end
  if #queue == 0 then
    Journal(step, true, "nothing to sell")
    if not quiet then Print("%s: nothing to sell.", label) end
    if onDone then onDone(0, 0, 0) end
    return
  end

  run = run + 1
  local id, passes, settles = run, 0, 0
  local startMoney, startCount = GetMoney(), #queue
  local Step, Verify
  Debug("%s: %d stacks queued", label, startCount)
  lag.selling, lag.queued = true, startCount
  LagMark("sell started")

  local function Finish()
    if id ~= run then return end
    local left = #(Collect(filter))
    local sold, gained = math.max(0, startCount - left), GetMoney() - startMoney
    lag.selling, lag.queued, lag.lastSold = false, 0, sold
    LagMark("sell done")
    Print("%s: sold %d of %d stacks for %s.", label, sold, startCount, Money(gained))
    if left > 0 and merchantOpen then Print("%d left (the vendor was busy). Click again to sell the rest.", left) end
    Journal(step, left == 0, ("sold %d of %d"):format(sold, startCount))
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
      if info and info.itemID == item.id and not info.isLocked and Allowed(filter, info, item.bag, item.slot) then
        C.UseContainerItem(item.bag, item.slot)
        LagCount("sell", 1)
      end
    end
    lag.queued = #queue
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

function SA:SellAll(onDone, quiet) StartSelling(SellAllFilter, "Sell All", quiet, onDone, "acc-sell-all") end
function SA:SellJunk(quiet) StartSelling(JunkFilter, "Junk", quiet, nil, "acc-sell-junk") end
function SA:SellUpTo(quality, quiet, onDone)
  quality = quality or db.quality
  StartSelling(UpToFilter(quality), "Up to " .. QualityText(quality), quiet, onDone, "acc-sell-upto")
end

-- What the autopilot does when a vendor opens (Settings > AddOns > Vendor).
local function RunAutopilot()
  if SA.demo then return end -- paused for the demo (a vendor opening ends it anyway)
  local mode = db.autopilot
  Debug("Vendor opened, autopilot: %s", tostring(mode))
  if mode ~= "off" then Journal("acc-autopilot-" .. tostring(mode), true); LagMark("autopilot") end
  if mode == "junk" then SA:SellJunk(true)
  elseif mode == "quality" then SA:SellUpTo(db.quality, true)
  elseif mode == "all" then SA:SellAll(nil, true) end
end

---------------------------------------------------------------------------------------------------
-- Auto-marking Junk (needs Custodian). Unmarked items at or below the chosen quality become Junk when
-- they land in your bags. Each item ID is only auto-marked once, so if you change it back, it stays.

-- Custodian can do its own auto-marking (Junk and Mail, set in /soc settings). Then Vendor's is off,
-- so the two never fight over an item (e.g. Vendor junking a white material Custodian marked Mail).
local function CustodianAutoMarks() return KS and KS.AUTO_MARKS end

-- manual: "Mark Junk now" (button or /sov mark), which runs even with the automatic marking off.
-- Returns how many items it marked.
local function AutoMark(manual)
  if SA.demo or not KS or CustodianAutoMarks() or not (manual or db.autoMark) then return 0 end
  local marked = {}
  local started, slots = Clock and Clock(), 0
  for bag = 0, NUM_BAGS do
    for slot = 1, C.GetContainerNumSlots(bag) do
      slots = slots + 1
      local info = C.GetContainerItemInfo(bag, slot)
      local id = info and info.itemID
      if id and not info.hasNoValue and info.quality and info.quality <= db.autoMarkQuality
          and not db.autoMarked[id] and KS.GetLevel(id) == NORMAL
          and not (KS.GetItemScope and KS.GetItemScope(id)) -- marked Normal on purpose
          and not KeepWhiteMat(id, info.quality)
          and not HeldByVendorFlip(id) then
        db.autoMarked[id] = true
        KS.SetLevel(id, JUNK, info.hyperlink, { quiet = true })
        marked[#marked + 1] = info.hyperlink
      end
    end
  end
  LagScan(started, slots)
  LagCount("autoMarked", #marked)
  Debug("Auto-mark: %d items marked Junk", #marked)
  if #marked > 0 then
    local shown = table.concat(marked, ", ", 1, math.min(#marked, 5))
    if #marked > 5 then shown = shown .. (" and %d more"):format(#marked - 5) end
    -- A reply when the player asked (Mark Junk now); a routine line when it happened by itself.
    if manual then Print("Marked as Junk: %s.", shown) else Log("basic", "Marked as Junk: %s.", shown) end
  end
  return #marked
end

-- The second and third way to mark: a settings button and /sov mark (the first is automatic).
function SA:MarkJunkNow()
  if DemoBlocked() then return end
  if not KS then
    return Print("Marking Junk needs Standing Orders: Custodian (%s).", CUSTODIAN_URL)
  elseif CustodianAutoMarks() then
    return Print("Standing Orders: Custodian marks new items itself: choose what it marks in its settings (/soc settings).")
  end
  if AutoMark(true) == 0 then
    Print("Nothing to mark: no unmarked items at %s or lower.", QualityText(db.autoMarkQuality))
  end
end

local autoMarkQueued = false
local function QueueAutoMark()
  if autoMarkQueued or not (KS and db and db.autoMark) or CustodianAutoMarks() then return end
  autoMarkQueued = true
  C_Timer.After(0.5, function()
    autoMarkQueued = false
    AutoMark()
  end)
end

---------------------------------------------------------------------------------------------------
-- Quality picker: a button showing the chosen quality in its color; click it for a menu.

local pickers = {}

local function RefreshPickers()
  for _, p in ipairs(pickers) do p:Refresh() end
end

-- get() returns the current quality, set(q) stores a new one.
local function CreateQualityPicker(parent, width, get, set, tooltip)
  local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
  b:SetSize(width, 22)
  b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  local arrow = b:CreateTexture(nil, "OVERLAY")
  arrow:SetTexture("Interface\\ChatFrame\\ChatFrameExpandArrow")
  arrow:SetRotation(-math.pi / 2)
  arrow:SetSize(10, 10)
  if width < 30 then arrow:SetPoint("CENTER") else arrow:SetPoint("RIGHT", -6, 0) end
  function b:Refresh()
    self:SetText(QualityText(get()) .. "   ")
  end
  b:SetScript("OnClick", function(self, mouse)
    if MenuUtil and MenuUtil.CreateContextMenu then
      MenuUtil.CreateContextMenu(self, function(_, root)
        for q = 0, MAX_QUALITY do
          root:CreateRadio(QualityText(q), function() return get() == q end, function()
            set(q)
            RefreshPickers()
          end)
        end
      end)
    else
      -- No menu API on this client: left-click steps up, right-click steps down.
      local q = get() + (mouse == "RightButton" and -1 or 1)
      if q > MAX_QUALITY then q = 0 elseif q < 0 then q = MAX_QUALITY end
      set(q)
      RefreshPickers()
    end
  end)
  if tooltip then
    b:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      tooltip(GameTooltip)
      GameTooltip:Show()
    end)
    b:SetScript("OnLeave", GameTooltip_Hide)
  end
  b:Refresh()
  pickers[#pickers + 1] = b
  return b
end

---------------------------------------------------------------------------------------------------
-- The vendor buttons: [Sell All] [Up to <quality> v] [Junk], right-aligned under the vendor window.

local function ProtectionLine(tip)
  if KS then
    tip:AddLine("Skips items you protect with Standing Orders (Locked or Always on me).", 1, 1, 1, true)
  else
    tip:AddLine("Standing Orders: Custodian isn't installed, so no items are protected. Get it to mark items to keep.", 1, 0.5, 0.25, true)
  end
end

local function Tip(button, build)
  button:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    build(GameTooltip)
    GameTooltip:AddLine(ICON_TAG .. " Standing Orders: Vendor. Settings: /sov config", 0.6, 0.6, 0.6)
    GameTooltip:Show()
  end)
  button:SetScript("OnLeave", GameTooltip_Hide)
end

local function SmallButton(name, parent, text, width)
  local b = CreateFrame("Button", name, parent, "UIPanelButtonTemplate")
  b:SetSize(width, 22)
  b:SetText(text)
  return b
end

local function CreateMerchantButtons()
  if not MerchantFrame or StandingOrdersVendorSellAllButton then return end

  local junk = SmallButton("StandingOrdersVendorJunkButton", MerchantFrame, "Junk", 46)
  junk:SetPoint("TOPRIGHT", MerchantFrame, "BOTTOMRIGHT", 0, -2)
  junk:SetScript("OnClick", function() SA:SellJunk() end)
  Tip(junk, function(tip)
    tip:AddLine("Sell Junk")
    tip:AddLine(KS and "Sells only items marked Junk in Standing Orders." or "Sells only gray items.", 1, 1, 1, true)
  end)

  -- "Up to <quality>" sells; its arrow (or a right-click) picks the quality.
  local upTo = SmallButton("StandingOrdersVendorUpToButton", MerchantFrame, "", 62)
  local pick = CreateQualityPicker(MerchantFrame, 22, function() return db.quality end,
    function(q) db.quality = q end, function(tip)
      tip:AddLine("Sell up to which quality?")
    end)
  pick:SetPoint("RIGHT", junk, "LEFT", -2, 0)
  pick:SetText("")
  pick.Refresh = function(self)
    self:SetText("")
    upTo:SetText(QualityText(db.quality))
    upTo:SetWidth(math.max(62, upTo:GetFontString():GetStringWidth() + 18))
    if SA.LayoutMerchantButtons then SA.LayoutMerchantButtons() end -- the row's width changed
  end
  upTo:SetPoint("RIGHT", pick, "LEFT", 0, 0)
  upTo:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  upTo:SetScript("OnClick", function(_, mouse)
    if mouse == "RightButton" then return pick:Click("LeftButton") end
    SA:SellUpTo(db.quality)
  end)
  Tip(upTo, function(tip)
    tip:AddLine("Sell up to " .. QualityText(db.quality))
    tip:AddLine("Sells every bag item of this quality or lower, plus Junk. Click the arrow (or right-click) to pick the quality.", 1, 1, 1, true)
    if db.quality >= 1 and not db.includeWhiteMats then
      tip:AddLine("Keeps white crafting materials (cloth, herbs, ore...). Change that in /sov config.", 1, 1, 1, true)
    end
    ProtectionLine(tip)
  end)
  pick:Refresh()

  local all = SmallButton("StandingOrdersVendorSellAllButton", MerchantFrame, "Sell All", 64)
  all:SetPoint("RIGHT", upTo, "LEFT", -2, 0)
  all:SetScript("OnClick", function() SA:SellAll() end)
  Tip(all, function(tip)
    tip:AddLine("Sell All")
    tip:AddLine("Sells every bag item with a vendor price, no confirmation.", 1, 1, 1, true)
    ProtectionLine(tip)
    tip:AddLine("Also skips what VendorFlip is holding to post on the AH or to disenchant.", 1, 1, 1, true)
  end)
  SA.merchantRow = { junk = junk, pick = pick, upTo = upTo, all = all } -- the demo shows them on their own
end

-- The row sits right-aligned under the vendor window, beside its Merchant and Buyback tabs. When the
-- window is too narrow for both (the default one is, once Up to shows a long quality), the row moves
-- down below the tabs, so no button hides behind one.
local function LayoutMerchantButtons()
  local junk, all, tab = StandingOrdersVendorJunkButton, StandingOrdersVendorSellAllButton, _G.MerchantFrameTab2
  if not (junk and all) then return end
  junk:ClearAllPoints()
  junk:SetPoint("TOPRIGHT", MerchantFrame, "BOTTOMRIGHT", 0, -2)
  local tabRight, rowLeft = tab and tab:IsShown() and tab:GetRight(), all:GetLeft()
  if tabRight and rowLeft and rowLeft < tabRight + 2 then
    junk:ClearAllPoints()
    junk:SetPoint("TOPRIGHT", MerchantFrame, "BOTTOMRIGHT", 0, -32)
  end
  Debug("Vendor buttons: %s the tabs", (tabRight and rowLeft and rowLeft < tabRight + 2) and "below" or "beside")
end
SA.LayoutMerchantButtons = LayoutMerchantButtons

---------------------------------------------------------------------------------------------------
-- Settings panel (Esc > Options > AddOns > Standing Orders: Vendor, or /sov config)

local category
local panelRefreshers = {}

local function RefreshPanel()
  for _, fn in ipairs(panelRefreshers) do fn() end
end

local function SetChatLevel(level)
  db.chatLog = level -- nil: back to the default (off)
  Journal("sm-chatlog", true, SA.ChatLevel())
  RefreshPanel()
  Print("Chat logging: %s.", LogText())
end

local function Check(panel, text, anchor, x, y, onClick)
  local cb = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
  cb:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", x or 0, y or -2)
  cb.Text:SetText(text)
  cb:SetScript("OnClick", onClick)
  return cb
end

local function Note(panel, text, anchor, x, y)
  local fs = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  fs:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", x or 0, y or -4)
  fs:SetWidth(530)
  fs:SetJustifyH("LEFT")
  fs:SetText(text)
  return fs
end

-- x: how far the anchor is indented from the panel's left column, so every header lines up.
local function Header(panel, text, anchor, y, x)
  local fs = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
  if anchor then fs:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", -(x or 0), y or -18) else fs:SetPoint("TOPLEFT", 16, -16) end
  fs:SetText(text)
  return fs
end

local AUTOPILOT_NAMES = { off = "Do nothing", junk = "Sell Junk", quality = "Sell up to a quality", all = "Sell All" }
local AUTOPILOT_TEXT = {
  off = "Nothing happens until you click a button or press a key.",
  junk = "Sells your Junk items as soon as you open a vendor.",
  quality = "Sells everything up to the quality picked below (the same one as on the vendor button).",
  all = "Sells everything with a vendor price that isn't protected.",
}

-- A dropdown (wow-mod-dev ui.md §1): a button showing the current choice; click it for a menu, or,
-- on a client without the menu API, left-click steps forward and right-click back.
local function Dropdown(parent, width, choices, nameOf, get, set)
  local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
  b:SetSize(width, 22)
  b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  local arrow = b:CreateTexture(nil, "OVERLAY")
  arrow:SetTexture("Interface\\ChatFrame\\ChatFrameExpandArrow")
  arrow:SetRotation(-math.pi / 2)
  arrow:SetSize(10, 10)
  arrow:SetPoint("RIGHT", -6, 0)
  b:SetScript("OnClick", function(self, mouse)
    local list = choices()
    if MenuUtil and MenuUtil.CreateContextMenu then
      MenuUtil.CreateContextMenu(self, function(_, root)
        for _, v in ipairs(list) do
          root:CreateRadio(nameOf(v), function() return get() == v end, function() set(v) end)
        end
      end)
    else
      local at = 1
      for i, v in ipairs(list) do if v == get() then at = i end end
      at = at + (mouse == "RightButton" and -1 or 1)
      if at > #list then at = 1 elseif at < 1 then at = #list end
      set(list[at])
    end
  end)
  function b:Refresh() self:SetText(nameOf(get()) .. "   ") end
  return b
end

local function CreatePanel()
  -- The settings page scrolls: its content is taller than the Options window's AddOns area.
  local outer = CreateFrame("Frame")
  outer.name = "Standing Orders: Vendor"
  local scroll = CreateFrame("ScrollFrame", nil, outer, "UIPanelScrollFrameTemplate")
  scroll:SetPoint("TOPLEFT", 0, -4)
  scroll:SetPoint("BOTTOMRIGHT", -28, 4)
  local panel = CreateFrame("Frame", nil, scroll)
  panel:SetSize(600, 800)
  scroll:SetScrollChild(panel)

  local icon = panel:CreateTexture(nil, "ARTWORK")
  icon:SetSize(32, 32)
  icon:SetPoint("TOPLEFT", 16, -10)
  icon:SetTexture(ICON)

  local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
  title:SetPoint("LEFT", icon, "RIGHT", 8, 0)
  title:SetText("Standing Orders: Vendor")
  local demoMark = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
  demoMark:SetPoint("LEFT", title, "RIGHT", 10, 0)
  demoMark:SetText("|cffff4040DEMO|r") -- while the tour runs: these settings aren't kept
  panelRefreshers[#panelRefreshers + 1] = function() demoMark:SetShown(SA.demo and not SA.demoShots or false) end

  -- When a vendor opens: a dropdown with a line saying what the choice does, then the quality that
  -- "Sell up to" (here and on the vendor button) goes to.
  local h1 = Header(panel, "When a vendor opens", icon, -12)
  local apPick = Dropdown(panel, 190, function() return AUTOPILOT_MODES end, function(m) return AUTOPILOT_NAMES[m] end,
    function() return db.autopilot end, function(m)
      db.autopilot = m
      RefreshPanel()
    end)
  apPick:SetPoint("LEFT", h1, "RIGHT", 12, 0)
  local apNote = Note(panel, "", h1, 0, -10)
  local qLabel = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
  qLabel:SetPoint("TOPLEFT", apNote, "BOTTOMLEFT", 0, -12)
  qLabel:SetText("Sell up to:")
  local qPick = CreateQualityPicker(panel, 110, function() return db.quality end, function(q) db.quality = q end)
  qPick:SetPoint("LEFT", qLabel, "RIGHT", 8, 0)
  panelRefreshers[#panelRefreshers + 1] = function()
    apPick:Refresh()
    apNote:SetText(AUTOPILOT_TEXT[db.autopilot] or "")
  end
  local prev = qLabel

  local h1b = Header(panel, "Selling up to a quality", prev)
  local mats = Check(panel, "Include white crafting materials (cloth, herbs, ore, leather...)", h1b, 0, -6, function(self)
    db.includeWhiteMats = self:GetChecked() and true or false
  end)
  local matsNote = Note(panel, "Off: \"up to Common\" or higher sells white gear and weapons but keeps white crafting materials. Also applies to auto-marking Junk. Items marked Junk always sell.", mats, 26, -2)
  panelRefreshers[#panelRefreshers + 1] = function() mats:SetChecked(db.includeWhiteMats) end
  prev = matsNote

  local h2 = Header(panel, "Auto-mark Junk", prev, nil, 26)
  local markNote, markIndent = nil, 0
  if CustodianAutoMarks() then
    markNote = Note(panel, "Standing Orders marks new items as Junk or Mail for you. Choose what it marks in its settings.", h2, 0, -6)
    local open = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    open:SetPoint("TOPLEFT", markNote, "BOTTOMLEFT", 0, -6)
    open:SetText("Open Standing Orders settings")
    local label = open.GetFontString and open:GetFontString()
    open:SetSize(math.max(150, (label and label:GetStringWidth() or 0) + 24), 22) -- fit the text
    open:SetScript("OnClick", function()
      local soc = SlashCmdList.SOC or SlashCmdList.SOQ
      if KS.OpenSettings then KS.OpenSettings() elseif soc then soc("settings") end
    end)
    markNote = open
  else
    local mark = Check(panel, "Mark new items as Junk when they're this quality or lower:", h2, 0, -6, function(self)
      db.autoMark = self:GetChecked() and true or false
      if db.autoMark then AutoMark() end
    end)
    local mPick = CreateQualityPicker(panel, 110, function() return db.autoMarkQuality end, function(q)
      db.autoMarkQuality = q
      AutoMark()
    end)
    mPick:SetPoint("LEFT", mark.Text, "RIGHT", 8, 0)
    markNote = Note(panel, KS
      and "Only unmarked items, and each item only once: if you change an auto-marked item's level, it stays changed. Items with no vendor price and VendorFlip's held items are left alone."
      or ("|cffff8040Needs Standing Orders: Custodian (" .. CUSTODIAN_URL .. "): it keeps the Junk marks.|r"), mark, 26, -2)
    local now = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    now:SetSize(130, 22)
    now:SetPoint("TOPLEFT", markNote, "BOTTOMLEFT", 0, -6)
    now:SetText("Mark Junk now")
    now:SetScript("OnClick", function() SA:MarkJunkNow() end)
    markNote, markIndent = now, 26
    panelRefreshers[#panelRefreshers + 1] = function()
      mark:SetChecked(db.autoMark)
      mark:SetEnabled(KS ~= nil)
      now:SetEnabled(KS ~= nil)
    end
  end

  local h3 = Header(panel, "Standing Orders: Custodian", markNote, nil, markIndent)
  local last, lastIndent = nil, 0
  if KS and KS.GetScope then
    -- Custodian's "Default marking" setting, mirrored: one dropdown with Custodian's own choices (an older
    -- Custodian has only Account wide and Per character).
    local scopes = KS.SCOPES or { "account", "char" }
    local scopeNames = KS.SCOPE_NAMES or { account = "Account wide", char = "Per character" }
    local scopeLabel = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    scopeLabel:SetPoint("TOPLEFT", h3, "BOTTOMLEFT", 0, -12)
    scopeLabel:SetText("Default marking:")
    local scopePick = Dropdown(panel, 150, function() return scopes end,
      function(s) return scopeNames[s] or s end, KS.GetScope, function(s)
        if DemoBlocked() then return RefreshPanel() end -- Custodian's saved setting
        KS.SetScope(s)
        RefreshPanel()
      end)
    scopePick:SetPoint("LEFT", scopeLabel, "RIGHT", 8, 0)
    last = Note(panel, "Where new marks go; the same setting as Custodian's Default marking. Alt+Click an item in your bags to change its level.", scopeLabel, 0, -12)
    panelRefreshers[#panelRefreshers + 1] = function() scopePick:Refresh() end
  else
    last = Note(panel, "|cffff8040Standing Orders: Custodian isn't installed, so no items are protected.|r Get it (" .. CUSTODIAN_URL ..
      ") to mark items Junk, Locked or Always on me, for all characters or just one.", h3, 0, -6)
  end

  -- Chat logging: a dropdown with Off and Basic, plus Verbose on dev builds (or when it's already the
  -- choice), and a line saying what the current level shows.
  local h4 = Header(panel, "Chat logging", last, nil, lastIndent)
  local LOG_NAMES = { off = "Off", basic = "Basic", verbose = "Verbose" }
  local LOG_TEXT = { off = "Only sales, warnings and replies to your commands.",
    basic = "Also what it does by itself, like auto-marking Junk.",
    verbose = "Also debugging detail, for addon developers." }
  local function LogChoices()
    local list = { "off", "basic" }
    if IsDevBuild() or SA.ChatLevel() == "verbose" then list[3] = "verbose" end
    return list
  end
  local logPick = Dropdown(panel, 110, LogChoices, function(level) return LOG_NAMES[level] end, SA.ChatLevel, SetChatLevel)
  logPick:SetPoint("LEFT", h4, "RIGHT", 12, 0)
  local logNote = Note(panel, "", h4, 0, -10)
  panelRefreshers[#panelRefreshers + 1] = function()
    local level = SA.ChatLevel()
    logPick:Refresh()
    local default = not (db and LOG_LEVELS[db.chatLog or ""])
    logNote:SetText(LOG_TEXT[level] .. (default and " (The default.)" or "")
      .. " Also /sov log off, basic or verbose.")
  end
  local prevLog = logNote

  outer:SetScript("OnShow", function()
    RefreshPanel()
    -- Size the scrolling content to what's on it, so the scroll bar reaches the last option.
    local top, bottom = panel:GetTop(), prevLog:GetBottom()
    if top and bottom then panel:SetHeight(top - bottom + 16) end
    local w = scroll:GetWidth()
    if w and w > 0 then panel:SetWidth(w) end
    Journal("acc-settings", true)
  end)

  if Settings and Settings.RegisterCanvasLayoutCategory then
    category = Settings.RegisterCanvasLayoutCategory(outer, outer.name)
    Settings.RegisterAddOnCategory(category)
  elseif InterfaceOptions_AddCategory then
    InterfaceOptions_AddCategory(outer)
    category = outer
  end
end

function SA:OpenSettings()
  if not category then return end
  if Settings and Settings.OpenToCategory and category.GetID then
    Settings.OpenToCategory(category:GetID())
  elseif InterfaceOptionsFrame_OpenToCategory then
    InterfaceOptionsFrame_OpenToCategory(category)
    InterfaceOptionsFrame_OpenToCategory(category)
  end
end

---------------------------------------------------------------------------------------------------
-- Moving levels from Vendor test builds (StandingOrdersVendorDB.items) into Custodian, once.

local function MigrateLevels()
  if not KS or type(db.items) ~= "table" then return end
  local n = KS.ImportLevels(db.items)
  db.items = nil
  db.log, db.introSeen = nil, nil -- now kept by Custodian
  if n > 0 then
    Print("Moved %d item levels to Standing Orders: Custodian, which now handles item protection.", n)
    Journal("upgrade-migrate", true, n .. " levels")
  end
end

-- Without Custodian, say so at every login: nothing is protected.
local function WarnNoCustodian()
  if KS then return end
  Print("|cffff8040Standing Orders: Custodian isn't installed, so no items are protected: Sell All sells everything with a vendor price.|r " ..
    "Get it (%s) to mark items Junk, Locked or Always on me.", CUSTODIAN_URL)
end

---------------------------------------------------------------------------------------------------
-- Slash commands

local MODE_NAMES = { off = "do nothing", junk = "sell Junk", quality = "sell up to a quality", all = "Sell All" }

local function ModeText()
  local text = MODE_NAMES[db.autopilot]
  if db.autopilot == "quality" then text = text .. " (" .. QualityText(db.quality) .. ")" end
  return text
end

-- Custodian's commands that /sov passes on (item levels and protection live there). Words Vendor
-- handles itself (config, status, log, debug, test, help, junk, mark) are checked before these.
-- Taken from Custodian's /soc handler and its level words (main and its open branches, 2026-11-29);
-- a Custodian that lists its own commands (KS.COMMANDS) is asked instead, so new words just work.
local CUSTODIAN_WORDS = {}
for word in ([[junk disenchant de mail normal confirm lock locked onme always list intro mark marks scope
    protect why set sets automail icon icons altclick click clicks simple chat highlight selftest]]):gmatch("%a+") do
  CUSTODIAN_WORDS[word] = true
end
SA.CUSTODIAN_WORDS = CUSTODIAN_WORDS

local function IsCustodianWord(word)
  if KS and type(KS.COMMANDS) == "table" then return KS.COMMANDS[word] and true or false end
  return CUSTODIAN_WORDS[word] or false
end

local function Help()
  Journal("sm-help", true)
  Print("Commands (/sov settings opens the settings):")
  print("  /sov - sell everything except protected items and VendorFlip's held flips (vendor must be open)")
  print("  /sov upto [poor||common||uncommon||rare||epic] - sell that quality and lower (default: the one picked)")
  print("  /sov junk - sell only Junk items")
  print("  /sov auto off||junk||quality||all - what to do when a vendor opens (now: " .. ModeText() .. ")")
  print("  /sov mark - mark unmarked items at the auto-mark quality or lower as Junk now (needs Custodian)")
  print("  /sov settings (or config) - open the settings")
  print("  /sov help (or ?) - this list")
  print("  Keybindings for Sell Junk, Sell up to and Sell All: Esc > Key Bindings > AddOns > Standing Orders: Vendor")
  print("  /sov status - show settings")
  print("  /sov log off||basic||verbose - how much the addon logs to chat (now: " .. LogText() .. ")")
  print("  /sov debug - turn verbose logging on or off")
  print("  /sov test - run the self-tests")
  print("  /sov demo - a two-minute tour of every feature (next, back, off, list, or a step's name). It never sells.")
  print("  /sov whatsnew - what's new in this version, with a button for the tour")
  if KS then
    print("  Item levels (Junk, Locked, Always on me) are set with Standing Orders: Custodian: Alt+Click items in your bags, or /soc help.")
  else
    print("  Without Standing Orders: Custodian, Junk means gray items. Install it (" .. CUSTODIAN_URL .. ") to mark items Junk, Locked or Always on me.")
  end
end

local function Status()
  Print("Status:")
  print("  vendor open: " .. tostring(merchantOpen) .. ", when a vendor opens: " .. ModeText())
  print("  up to a quality: " .. QualityText(db.quality) .. ", white crafting materials " ..
    (db.includeWhiteMats and "included" or "kept"))
  if CustodianAutoMarks() then print("  auto-mark Junk: done by Standing Orders (/soc settings)") else
  print("  auto-mark Junk: " .. (db.autoMark and ("on, " .. QualityText(db.autoMarkQuality) .. " and lower") or "off") ..
    (KS and "" or " (needs Standing Orders: Custodian)"))
  end
  local VF = _G.VendorFlip
  print("  VendorFlip's held flips (to post / to disenchant): " ..
    ((VF and VF.IsHeld) and "skipped by Sell All" or "VendorFlip not loaded"))
  print("  item protection: " .. (KS and "Standing Orders: Custodian (/soc status)" or ("|cffff8040none, Standing Orders: Custodian isn't installed|r (" .. CUSTODIAN_URL .. ")")))
  print("  chat logging: " .. LogText())
end

local function ParseQuality(word)
  word = word and word:lower()
  if not word or word == "" then return nil end
  local n = tonumber(word)
  if n and n >= 0 and n <= MAX_QUALITY then return n end
  for q = 0, MAX_QUALITY do
    if QUALITY_FALLBACK[q]:lower() == word or QualityName(q):lower() == word then return q end
  end
  if word == "gray" or word == "grey" then return 0 end
  if word == "white" then return 1 end
  if word == "green" then return 2 end
  if word == "blue" then return 3 end
  if word == "purple" then return 4 end
end

-- Keybindings (Bindings.xml): they click the vendor buttons, so they do exactly what a click does.
BINDING_HEADER_STANDINGORDERSVENDOR = "Standing Orders: Vendor"
_G["BINDING_NAME_CLICK StandingOrdersVendorJunkButton:LeftButton"] = "Sell Junk (vendor open)"
_G["BINDING_NAME_CLICK StandingOrdersVendorUpToButton:LeftButton"] = "Sell up to (vendor open)"
_G["BINDING_NAME_CLICK StandingOrdersVendorSellAllButton:LeftButton"] = "Sell All (vendor open)"

SLASH_SOV1 = "/sov"
SlashCmdList.SOV = function(msg)
  local cmd, rest = (msg or ""):match("^%s*(%S*)%s*(.-)%s*$")
  cmd = cmd:lower()
  if cmd == "" then
    SA:SellAll()
  elseif cmd == "junk" and rest == "" then
    SA:SellJunk()
  elseif cmd == "mark" and rest == "" then -- "/sov mark <item>" still goes to Custodian below
    SA:MarkJunkNow()
  elseif cmd == "upto" then
    local q = ParseQuality(rest)
    if rest ~= "" and not q then return Err("Pick poor, common, uncommon, rare or epic.") end
    if q then
      db.quality = q
      RefreshPickers()
    end
    SA:SellUpTo(db.quality)
  elseif cmd == "auto" then
    local mode = rest:lower()
    if MODE_NAMES[mode] then
      db.autopilot = mode
      RefreshPanel()
    elseif rest ~= "" then
      return Err("Use /sov auto off, junk, quality or all.")
    end
    Print("When a vendor opens: %s.", ModeText())
  elseif cmd == "config" or cmd == "settings" or cmd == "options" then
    SA:OpenSettings()
  elseif cmd == "status" then
    Status()
  elseif cmd == "log" then
    local level = rest:lower()
    if level == "" then
      Print("Chat logging: %s.", LogText())
    elseif LOG_LEVELS[level] then
      SetChatLevel(level)
    else
      return Err("Use /sov log off, basic or verbose.")
    end
  elseif cmd == "debug" then
    -- An alias for verbose: it remembers the level it switched from (a saved choice, or none) and
    -- goes back to it. Verbose chosen some other way goes back to Basic, never to a reset.
    if SA.ChatLevel() ~= "verbose" then
      db.chatLogBeforeDebug = db.chatLog or "default"
      SetChatLevel("verbose")
    else
      local before = db.chatLogBeforeDebug
      db.chatLogBeforeDebug = nil
      if before == "default" then SetChatLevel(nil) else SetChatLevel(LOG_LEVELS[before or ""] and before or "basic") end
    end
  elseif cmd == "whatsnew" and SA.WhatsNewCommand then
    SA.WhatsNewCommand()
  elseif cmd == "demo" and SA.Demo then
    SA.Demo.Command(rest)
  elseif cmd == "test" and SA.RunTests then
    SA.RunTests()
  elseif cmd == "help" or cmd == "?" then
    Help()
  elseif IsCustodianWord(cmd) then
    -- Item levels and protection are Custodian's (levels, list, intro...): pass them on.
    if DemoBlocked() then return end -- they can change Custodian's saved marks
    local soc = SlashCmdList.SOC or SlashCmdList.SOQ -- SOQ: Custodian's old name
    if soc then
      soc(msg)
    else
      Print("'%s' needs Standing Orders: Custodian (%s). /sov help lists this addon's own commands.", cmd, CUSTODIAN_URL)
    end
  else
    Print("Unknown command '%s': /sov help lists them.", cmd)
  end
end

---------------------------------------------------------------------------------------------------
-- For Vendor's own Tests.lua and Mechanic.lua. Not an API for other addons.

SA.internal = {
  LEVELS = { JUNK = JUNK, NORMAL = NORMAL, CONFIRM = CONFIRM, LOCK = LOCK },
  MAX_QUALITY = MAX_QUALITY,
  AUTOPILOT_MODES = AUTOPILOT_MODES,
  SellAllFilter = SellAllFilter,
  JunkFilter = JunkFilter,
  UpToFilter = UpToFilter,
  KeepWhiteMat = KeepWhiteMat,
  IsCraftingMat = IsCraftingMat,
  SlotLevel = SlotLevel,
  StartSelling = StartSelling,
  AutoMark = AutoMark,
  ParseQuality = ParseQuality,
  Custodian = function() return KS end,
  DB = function() return db end,
  Category = function() return category end,
  -- The demo swaps the saved settings for an in-memory copy, and puts them back.
  UseDB = function(t) db = t end,
  RefreshPanel = function() RefreshPanel() end,
  RefreshPickers = function() RefreshPickers() end,
  Money = Money,
  QualityText = QualityText,
  Err = Err,
  Print = Print,
  Journal = Journal,
}

---------------------------------------------------------------------------------------------------
-- Events

local f = CreateFrame("Frame")
f:RegisterEvent("ADDON_LOADED")
f:RegisterEvent("PLAYER_LOGIN")
f:RegisterEvent("MERCHANT_SHOW")
f:RegisterEvent("MERCHANT_CLOSED")
f:RegisterEvent("BAG_UPDATE_DELAYED")

f:SetScript("OnEvent", function(_, event, arg1)
  if event == "ADDON_LOADED" and arg1 == ADDON then
    local existed = StandingOrdersVendorDB ~= nil
    StandingOrdersVendorDB = StandingOrdersVendorDB or {}
    db = StandingOrdersVendorDB
    -- Settings. Defaults: sell Junk at vendors, no auto-marking. (autoJunk was the old on/off switch.)
    if db.autopilot == nil then db.autopilot = (db.autoJunk == false) and "off" or "junk" end
    db.autoJunk = nil
    if db.quality == nil then db.quality = 1 end
    if db.autoMark == nil then db.autoMark = false end
    if db.autoMarkQuality == nil then db.autoMarkQuality = 0 end
    if db.includeWhiteMats == nil then db.includeWhiteMats = false end
    db.autoMarked = db.autoMarked or {}
    if db.debug then db.chatLog = db.chatLog or "verbose" end -- the old /sov debug switch
    db.debug = nil
    SA.UpgradeChatLog(db, existed, IsDevBuild())
    SA.freshInstall = not existed -- the welcome popup (WhatsNew.lua)
    Journal("smoke-login", true, "autopilot " .. tostring(db.autopilot))
  elseif event == "PLAYER_LOGIN" then
    MigrateLevels()
    CreateMerchantButtons()
    CreatePanel()
    C_Timer.After(5, WarnNoCustodian)
    QueueAutoMark()
  elseif event == "MERCHANT_SHOW" then
    merchantOpen = true
    Debug("MERCHANT_SHOW")
    -- A real vendor is where you could act: the demo ends first, so its buttons are back and real.
    if SA.demo and SA.Demo then
      SA.Demo.Stop(true)
      Print("Demo ended: you opened a vendor, and that always uses your real settings. /sov demo starts the tour again.")
    end
    LayoutMerchantButtons()
    C_Timer.After(0.3, RunAutopilot)
  elseif event == "MERCHANT_CLOSED" then
    merchantOpen = false
  elseif event == "BAG_UPDATE_DELAYED" then
    QueueAutoMark()
  end
end)
