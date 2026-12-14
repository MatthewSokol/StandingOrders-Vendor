-- With Custodian and Mechanic installed. Custodian is faked with just the API Vendor uses; Mechanic with
-- LibStub and the parts of MechanicLib-1.0 Vendor calls.
local JUNK, MAIL, NORMAL, CONFIRM, LOCK = 1, 1.5, 2, 3, 4
local levels = { [100] = JUNK, [2589] = JUNK, [200] = MAIL, [300] = CONFIRM, [500] = LOCK }
local imported = 0
StandingOrdersCustodian = {
  LEVELS = { JUNK = JUNK, MAIL = MAIL, NORMAL = NORMAL, CONFIRM = CONFIRM, LOCK = LOCK },
  AUTO_MARKS = true,
  GetLevel = function(id) return levels[id] or NORMAL end,
  IsLocked = function(id) return (levels[id] or NORMAL) >= CONFIRM end,
  Guard = function() return false end,
  SetLevel = function(id, level) levels[id] = level end,
  ImportLevels = function(t) for id, lv in pairs(t) do levels[id] = lv; imported = imported + 1 end return imported end,
  GetScope = function() return STUB_SCOPE or "account" end,
  SetScope = function(s) STUB_SCOPE = s end,
  SCOPES = { "account", "char", "copy" },
  SCOPE_NAMES = { account = "Account wide", char = "Per character", copy = "Per copy" },
  OpenSettings = function() CUSTODIAN_SETTINGS_OPENED = true end,
}

STUB_SCOPE, SET_TEXTS = nil, nil
local registered, logged = {}, {}
local MechanicLib = {
  Categories = { CORE = "[Core]" },
  Register = function(_, name, caps) registered[name] = caps end,
  Log = function(_, name, msg) logged[#logged + 1] = name .. ": " .. msg end,
}
LibStub = function(major, silent)
  if major == "MechanicLib-1.0" then return MechanicLib end
  if not silent then error("Cannot find a library instance of " .. tostring(major)) end
end

-- A Vendor test build kept item levels itself: they move to Custodian at login.
StandingOrdersVendorDB = { items = { [600] = LOCK }, debug = true } -- debug: the old /sov debug switch

STUB_BAGS[0] = {
  [1] = { itemID = 100, quality = 0, price = 5 },               -- Junk
  [2] = { itemID = 2589, quality = 1, price = 10, classID = 7 }, -- white cloth marked Junk
  [3] = { itemID = 25, quality = 1, price = 7, classID = 2 },   -- Normal
  [4] = { itemID = 200, quality = 2, price = 50 },              -- Mail
  [5] = { itemID = 300, quality = 3, price = 90 },              -- Confirm
  [6] = { itemID = 500, quality = 0, price = 1 },               -- Locked (gray, but kept)
  [7] = { itemID = 600, quality = 1, price = 1 },               -- Locked by the old Vendor levels
}

LOGIN()
local SA = StandingOrdersVendor
EXPECT("old levels moved to Custodian", imported == 1 and levels[600] == LOCK, imported)
EXPECT("old levels removed from StandingOrdersVendorDB", StandingOrdersVendorDB.items == nil)
EXPECT("the old debug switch became verbose chat logging", StandingOrdersVendorDB.chatLog == "verbose" and StandingOrdersVendorDB.debug == nil, StandingOrdersVendorDB.chatLog)

-- Mechanic registration
local caps = registered.StandingOrders_Vendor
EXPECT("registered with Mechanic", caps ~= nil)
EXPECT("version passed to Mechanic", caps and caps.version == "test", caps and caps.version)
EXPECT("Mechanic gets the debug buffer", caps and caps.getDebugBuffer() == SA.debugBuffer)
local all = caps and caps.tests.getAll() or {}
EXPECT("Mechanic sees the self-tests", #all >= 6, #all)
-- Called the way Mechanic's Run All calls it (Mechanic/UI/Tests.lua): passed, total = runAll()
local passedCount, total = caps.tests.runAll()
EXPECT("runAll returns passed and total counts", type(passedCount) == "number" and total == #all, tostring(passedCount) .. "/" .. tostring(total))
EXPECT("Mechanic Run All: every test passes", passedCount == total, tostring(passedCount) .. "/" .. tostring(total))
for _, t in ipairs(all) do
  local r = caps.tests.getResult(t.id)
  EXPECT("Mechanic test " .. t.id, r and r.passed, r and r.message)
end
EXPECT("Mechanic test result has details", caps and caps.tests.getResult("filters.levels").details ~= nil)
EXPECT("categories listed", caps and #caps.tests.getCategories() == 3)
EXPECT("debug lines go to Mechanic's console", #logged > 0, #logged)
caps.clearDebugBuffer()
EXPECT("Mechanic can clear the debug buffer", #SA.debugBuffer == 0, #SA.debugBuffer)

-- Autopilot (Junk) sells Custodian Junk: the gray item and the cloth marked Junk.
OPEN_VENDOR()
EXPECT("autopilot sold Custodian Junk", SOLD(100) and SOLD(2589), SOLD_LIST())
EXPECT("autopilot sold only Junk", #STUB_SOLD == 2, SOLD_LIST())

-- Sell All: the Normal sword only. Mail, Confirm and both Locked items stay.
SLASH("")
EXPECT("Sell All sold the Normal item", SOLD(25))
EXPECT("Sell All kept Mail", not SOLD(200))
EXPECT("Sell All kept Confirm", not SOLD(300))
EXPECT("Sell All kept the Locked gray", not SOLD(500))
EXPECT("Sell All kept the migrated Locked item", not SOLD(600))
CLOSE_VENDOR()

-- Custodian does the auto-marking, so Vendor's panel points there.
SLASH("status")
STUB_SCOPE, SET_TEXTS = "copy", ""
CALL("panel OnShow", STUB_CATEGORY.panel:GetScript("OnShow"))
EXPECT("settings: Default marking shows Custodian's choice (Per copy)", SET_TEXTS and SET_TEXTS:find("Per copy", 1, true), "")
EXPECT("settings: no old scope checkboxes", not SET_TEXTS:find("New marks apply to", 1, true), "")
STUB_SCOPE = nil

-- Commands Vendor doesn't know go to Custodian.
local passed
SlashCmdList.SOC = function(msg) passed = msg end
SLASH("list")
EXPECT("Custodian's commands pass to /soc", passed == "list", passed)
SLASH("mark 25")
EXPECT("/sov mark <item> still goes to /soc", passed == "mark 25", passed)

-- Mark Junk now (button and /sov mark): while Custodian auto-marks, it points there...
SLASH("mark")
EXPECT("/sov mark defers to Custodian's own auto-marking", LAST_CHAT and LAST_CHAT:find("marks new items itself", 1, true), LAST_CHAT)
-- ...and without that, it marks unmarked grays now, even with the automatic marking off.
StandingOrdersCustodian.AUTO_MARKS = nil
STUB_BAGS[0][8] = { itemID = 700, quality = 0, price = 2 }
StandingOrdersVendorDB.autoMark = false
SLASH("mark")
EXPECT("/sov mark marked the unmarked gray Junk", levels[700] == JUNK, levels[700])
EXPECT("/sov mark left the Locked gray alone", levels[500] == LOCK, levels[500])
SLASH("mark")
EXPECT("/sov mark again: nothing to mark", LAST_CHAT and LAST_CHAT:find("Nothing to mark", 1, true), LAST_CHAT)

local migrated
for _, e in ipairs(StandingOrdersVendorDB.journal or {}) do if e.step == "upgrade-migrate" then migrated = e end end
EXPECT("journal proves upgrade-migrate", migrated and migrated.ok and migrated.info == "1 levels", migrated and migrated.info)

-- Every Custodian word /sov passes on reaches /soc with its arguments (e.g. /sov locked <item>).
local missed = {}
for word in pairs(SA.CUSTODIAN_WORDS) do
  passed = nil
  SLASH(word .. " 25")
  if passed ~= word .. " 25" then missed[#missed + 1] = word end
end
EXPECT("every Custodian word passes to /soc", #missed == 0, table.concat(missed, ", "))
-- A Custodian that lists its own commands is asked instead of Vendor's list.
StandingOrdersCustodian.COMMANDS = { newword = true }
passed = nil
SLASH("newword 7")
EXPECT("a word Custodian lists itself passes to /soc", passed == "newword 7", passed)
SLASH("locked 7")
EXPECT("with Custodian's own list, a word it doesn't list is unknown", LAST_CHAT and LAST_CHAT:find("Unknown command 'locked'", 1, true), LAST_CHAT)
StandingOrdersCustodian.COMMANDS = nil

-- Per-copy marks (Custodian 1.2.0): Vendor goes by the copy in each slot (GetSlotLevel), not its item's mark.
local DISENCHANT = 1.25
levels[800], levels[810] = JUNK, JUNK
STUB_BAGS[0] = {
  [1] = { itemID = 800, quality = 2, price = 40 }, -- a BoE green you equipped: soulbound, Normal for this copy
  [2] = { itemID = 810, quality = 1, price = 30 }, -- this copy Locked on its own
  [3] = { itemID = 100, quality = 0, price = 5 },  -- ordinary Junk
  [4] = { itemID = 820, quality = 1, price = 20 }, -- a Normal item, this copy marked Disenchant
}
local copyLevel = { [1] = NORMAL, [2] = LOCK, [4] = DISENCHANT }
local function GetSlotLevel(bag, slot)
  local it = STUB_BAGS[bag] and STUB_BAGS[bag][slot]
  if not it then return NORMAL end
  return (bag == 0 and copyLevel[slot]) or StandingOrdersCustodian.GetLevel(it.itemID)
end
-- The self-test env.custodian (/sov test) reads every bag slot through GetSlotLevel, and notes when there's none.
local function CustodianTest()
  local r, note = SA.tests.run("env.custodian"), nil
  for _, row in ipairs(r.details or {}) do if row.label == "Per-copy marks" then note = row.value end end
  return r, note
end
StandingOrdersCustodian.GetSlotLevel = GetSlotLevel
STUB_SOLD = {}
local before = #StandingOrdersVendorDB.journal
OPEN_VENDOR() -- the autopilot sells Junk
EXPECT("per-copy: autopilot sold ordinary Junk", SOLD(100), SOLD_LIST())
EXPECT("per-copy: autopilot kept the soulbound copy of a Junk item", not SOLD(800), SOLD_LIST())
EXPECT("per-copy: autopilot kept the Locked copy of a Junk item", not SOLD(810), SOLD_LIST())
SLASH("junk")
EXPECT("per-copy: Junk kept both copies", not SOLD(800) and not SOLD(810), SOLD_LIST())
SLASH("upto common")
EXPECT("per-copy: Up to Common kept the soulbound green", not SOLD(800), SOLD_LIST())
EXPECT("per-copy: Up to Common kept the Locked and Disenchant copies", not SOLD(810) and not SOLD(820), SOLD_LIST())
SLASH("")
EXPECT("per-copy: Sell All sold the soulbound green, Normal for its copy", SOLD(800), SOLD_LIST())
EXPECT("per-copy: Sell All kept the Locked and Disenchant copies", not SOLD(810) and not SOLD(820), SOLD_LIST())
local kept, earlier = {}, false
for i, e in ipairs(StandingOrdersVendorDB.journal) do
  if i <= before then earlier = earlier or e.step:find("^acc%-copy") ~= nil else kept[e.step] = kept[e.step] or e.info end
end
EXPECT("journal: no copy kept by its own mark before GetSlotLevel", not earlier)
EXPECT("journal proves acc-copy-normal (the soulbound green)", kept["acc-copy-normal"] == "1 kept", kept["acc-copy-normal"])
EXPECT("journal proves acc-copy-protected (the Locked copy)", kept["acc-copy-protected"] == "1 kept", kept["acc-copy-protected"])
local r, note = CustodianTest()
EXPECT("self-test: GetSlotLevel reads every bag slot", r.passed, r.message)
EXPECT("self-test notes the copies with a mark of their own", note == "2 bag item(s) go by their own copy's mark", note)
CLOSE_VENDOR()

-- When GetSlotLevel fails, and without it (Custodian 1.1.0): the item's mark, as before.
StandingOrdersCustodian.GetSlotLevel = function() error("no copies here") end
OPEN_VENDOR()
EXPECT("per-copy: GetSlotLevel failing falls back to the item's Junk mark", SOLD(810), SOLD_LIST())
local said
for _, line in ipairs(SA.debugBuffer) do said = said or line:find("GetSlotLevel failed", 1, true) end
EXPECT("per-copy: the failure is in the debug lines", said)
r = CustodianTest()
EXPECT("self-test catches a failing GetSlotLevel", not r.passed, r.message)
CLOSE_VENDOR()
StandingOrdersCustodian.GetSlotLevel = nil
EXPECT("per-copy: without GetSlotLevel, the item's mark counts", SA.internal.SlotLevel(0, 4, 820, 1) == NORMAL)
r, note = CustodianTest()
EXPECT("self-test notes a Custodian without per-copy marks", r.passed and note and note:find("not in this Custodian build", 1, true), note)
