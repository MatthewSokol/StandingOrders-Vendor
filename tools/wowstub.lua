-- Minimal WoW Forever (16001) API stubs: enough to load Vendor, open a vendor and sell from fake bags.
-- Smoke scripts set up STUB_BAGS (and optionally a fake Custodian or Mechanic), then call LOAD_ADDON().

-- Only events that exist on Forever: registering an unknown event throws in game and stops the file
-- loading, so the stub does the same. Check an event exists before adding it here.
KNOWN_EVENTS = { ADDON_LOADED = true, PLAYER_LOGIN = true, MERCHANT_SHOW = true, MERCHANT_CLOSED = true,
  BAG_UPDATE_DELAYED = true, PLAYER_ENTERING_WORLD = true, PLAYER_REGEN_ENABLED = true }

local frames = {}
local function stub(name)
  local o = { __name = name }
  return setmetatable(o, { __index = function(t, k)
    return function(self, ...)
      local a = { ... }
      if k == "CreateTexture" or k == "CreateFontString" then return stub(name .. "." .. k) end
      if k == "GetFontString" then
        local fs = rawget(t, "__fs") or stub(name .. ".FontString"); rawset(t, "__fs", fs); return fs
      end
      if k == "GetStringWidth" or k == "GetWidth" then return 40 end
      if k == "SetPoint" then rawset(t, "__point", a); return end
      if k == "GetLeft" or k == "GetRight" or k == "GetTop" or k == "GetBottom" then return rawget(t, "__" .. k:sub(4):lower()) end
      if k == "GetText" then return rawget(t, "__text") or "" end
      if k == "SetText" then rawset(t, "__text", a[1]); rawset(_G, "SET_TEXTS", (rawget(_G, "SET_TEXTS") or "") .. "\n" .. tostring(a[1])); return end
      if k == "IsShown" or k == "IsVisible" then return rawget(t, "__shown") or false end
      if k == "Show" then rawset(t, "__shown", true); return end
      if k == "Hide" then rawset(t, "__shown", false); return end
      if k == "SetScript" then rawset(t, "__s_" .. a[1], a[2]); return end
      if k == "GetScript" then return rawget(t, "__s_" .. a[1]) end
      if k == "RegisterEvent" then
        if not KNOWN_EVENTS[a[1]] then error("Frame:RegisterEvent(): Attempt to register unknown event \"" .. tostring(a[1]) .. "\"", 2) end
        local ev = rawget(t, "__ev") or {}; ev[a[1]] = true; rawset(t, "__ev", ev); return
      end
      if k == "UnregisterEvent" then local ev = rawget(t, "__ev"); if ev then ev[a[1]] = nil end return end
      if k == "SetChecked" then rawset(t, "__checked", a[1] and true or false); return end
      if k == "GetChecked" then return rawget(t, "__checked") or false end
      if k == "Click" then local fn = rawget(t, "__s_OnClick"); if fn then fn(t, a[1] or "LeftButton") end return end
      return nil
    end
  end })
end

function CreateFrame(kind, name, parent, template)
  local f = stub(name or kind)
  frames[#frames + 1] = f
  if name then _G[name] = f end
  if template == "UICheckButtonTemplate" then rawset(f, "Text", stub((name or kind) .. ".Text")) end
  if template == "BasicFrameTemplateWithInset" then
    rawset(f, "TitleText", stub((name or kind) .. ".TitleText"))
    rawset(f, "CloseButton", stub((name or kind) .. ".CloseButton"))
  end
  return f
end

function FIRE(event, ...)
  for _, f in ipairs(frames) do
    local ev, fn = rawget(f, "__ev"), rawget(f, "__s_OnEvent")
    if ev and ev[event] and fn then
      local ok, err = xpcall(fn, debug.traceback, f, event, ...)
      if not ok then print("ERROR in " .. event .. ": " .. err) end
    end
  end
end

-- CALL runs a function and reports a crash; EXPECT checks a condition.
function CALL(label, fn, ...)
  if type(fn) ~= "function" then return print("ERROR " .. label .. ": not a function") end
  local ok, err = xpcall(fn, debug.traceback, ...)
  if not ok then print("ERROR " .. label .. ": " .. err) end
end
function EXPECT(label, cond, detail)
  print((cond and "ok    " or "FAIL  ") .. label .. ((not cond and detail) and (": " .. tostring(detail)) or ""))
end

-- C_Timer: callbacks queue up; RUN_TIMERS() drains them (including ones they add), like time passing.
local timers = {}
C_Timer = { After = function(_, fn) timers[#timers + 1] = fn end }
function RUN_TIMERS()
  local n = 0
  while #timers > 0 and n < 1000 do
    local fn = table.remove(timers, 1); n = n + 1
    local ok, err = xpcall(fn, debug.traceback)
    if not ok then print("ERROR in timer: " .. err) end
  end
end

-- Bags: STUB_BAGS[bag][slot] = { itemID, quality, price, classID, hasNoValue }. UseContainerItem at an
-- open vendor sells: the slot empties, STUB_SOLD records the ID and money goes up.
STUB_BAGS, STUB_SOLD, STUB_MONEY = { [0] = {} }, {}, 0
STUB_MERCHANT = false
local function item(bag, slot) return STUB_BAGS[bag] and STUB_BAGS[bag][slot] end
C_Container = {
  GetContainerNumSlots = function(bag) return STUB_BAGS[bag] and 16 or 0 end,
  GetContainerItemInfo = function(bag, slot)
    local it = item(bag, slot)
    if not it then return nil end
    return { itemID = it.itemID, quality = it.quality, hasNoValue = it.hasNoValue or false, isLocked = false,
      hyperlink = "[item:" .. it.itemID .. "]", stackCount = 1 }
  end,
  UseContainerItem = function(bag, slot)
    local it = item(bag, slot)
    if not (it and STUB_MERCHANT) then return end
    STUB_BAGS[bag][slot] = nil
    STUB_SOLD[#STUB_SOLD + 1] = it.itemID
    STUB_MONEY = STUB_MONEY + (it.price or 1)
  end,
}
local function find(id)
  for _, bag in pairs(STUB_BAGS) do for _, it in pairs(bag) do if it.itemID == id then return it end end end
  return STUB_ITEMS and STUB_ITEMS[id]
end
STUB_ITEMS = {
  [2589] = { itemID = 2589, quality = 1, classID = 7 }, -- Linen Cloth (Trade Goods)
  [25] = { itemID = 25, quality = 1, classID = 2 },     -- Worn Shortsword (Weapon)
}
GetItemInfo = function(id)
  local it = find(id)
  if not it then return nil end
  return "item" .. id, "[item:" .. id .. "]", it.quality, 1, 1, "", "", 1, "", 0, it.price or 1, it.classID or 15, 0,
    0, 0, 0, it.reagent or false
end
GetItemInfoInstant = function(id)
  local it = find(id)
  return id, "", "", "", 0, it and it.classID or 15, 0
end
C_Item = { GetItemInfo = GetItemInfo, GetItemInfoInstant = GetItemInfoInstant }
GetMoney = function() return STUB_MONEY end
GetCoinTextureString = function(c) return c .. "c" end

-- Settings panel (Dragonflight-style API, which Forever has)
Settings = {
  RegisterCanvasLayoutCategory = function(panel, name)
    STUB_CATEGORY = { panel = panel, name = name, GetID = function() return 42 end }
    return STUB_CATEGORY
  end,
  RegisterAddOnCategory = function() end,
  OpenToCategory = function(id) STUB_OPENED = id; SettingsPanel:Show() end,
}

Enum = { ItemClass = { Tradegoods = 7, Reagent = 5 } }
NUM_BAG_SLOTS = 4
SlashCmdList = {}
DEFAULT_CHAT_FRAME = { AddMessage = function(_, msg) LAST_CHAT = msg; print("[chat] " .. msg) end }
UIErrorsFrame = { AddMessage = function(_, msg) print("[error frame] " .. msg) end }
GameTooltip = stub("GameTooltip")
GameTooltip_Hide = function() end
UIParent = stub("UIParent")
MerchantFrame = CreateFrame("Frame", "MerchantFrame")
MerchantFrameTab2 = CreateFrame("Button", "MerchantFrameTab2") -- the Buyback tab
debugprofilestop = function() return 0 end
SettingsPanel = CreateFrame("Frame", "SettingsPanel")
HideUIPanel = function(f) f:Hide() end
UISpecialFrames = {}
tinsert = table.insert
InCombatLockdown = function() return STUB_COMBAT or false end
time = os.time
C_AddOns = { GetAddOnMetadata = function(_, key) return key == "Version" and "test" or nil end }

-- Optional globals Vendor checks for on purpose; reading them while they're nil is fine.
local OPTIONAL = { LAST_CHAT = true, STUB_COMBAT = true, StandingOrdersCustodian = true, StandingOrdersQuartermaster = true, VendorFlip = true, LibStub = true, MenuUtil = true, StandingOrdersVendorDB = true,
  StandingOrdersVendorSellAllButton = true, InterfaceOptions_AddCategory = true, InterfaceOptionsFrame_OpenToCategory = true,
  GetMoneyString = true, ITEM_QUALITY_COLORS = true, GetAddOnMetadata = true, InterfaceOptionsFrame = true }
setmetatable(_G, { __index = function(_, k)
  if OPTIONAL[k] or (type(k) == "string" and k:match("^ITEM_QUALITY%d_DESC$")) then return nil end
  print("UNDEFINED global read: " .. tostring(k))
end })

-- Loads the addon's files in .toc order, like the client: each gets (addonName, namespace).
function LOAD_ADDON()
  local ns = {}
  for _, f in ipairs(ADDON_FILES) do
    local chunk, err = load(f.src, "@" .. f.name)
    if not chunk then
      print("COMPILE ERROR " .. err)
    else
      local ok, e = xpcall(chunk, debug.traceback, ADDON_NAME, ns)
      if not ok then print("LOAD ERROR " .. f.name .. ": " .. e) end
    end
  end
end

-- Login the way the client does it.
function LOGIN()
  LOAD_ADDON()
  FIRE("ADDON_LOADED", ADDON_NAME)
  FIRE("PLAYER_LOGIN")
  RUN_TIMERS()
end

-- Helpers for checks
function SOLD(id) for _, s in ipairs(STUB_SOLD) do if s == id then return true end end return false end
function SOLD_LIST() local t = {}; for i, s in ipairs(STUB_SOLD) do t[i] = tostring(s) end return table.concat(t, ",") end
function OPEN_VENDOR() STUB_MERCHANT = true; FIRE("MERCHANT_SHOW"); RUN_TIMERS() end
function CLOSE_VENDOR() STUB_MERCHANT = false; FIRE("MERCHANT_CLOSED"); RUN_TIMERS() end
function SLASH(msg) CALL("/sov " .. msg, SlashCmdList.SOV, msg); RUN_TIMERS() end
