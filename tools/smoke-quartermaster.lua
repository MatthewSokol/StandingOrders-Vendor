-- With Quartermaster and Mechanic installed. Quartermaster is faked with just the API Vendor uses; Mechanic with
-- LibStub and the parts of MechanicLib-1.0 Vendor calls.
local JUNK, MAIL, NORMAL, CONFIRM, LOCK = 1, 1.5, 2, 3, 4
local levels = { [100] = JUNK, [2589] = JUNK, [200] = MAIL, [300] = CONFIRM, [500] = LOCK }
local imported = 0
StandingOrdersQuartermaster = {
  LEVELS = { JUNK = JUNK, MAIL = MAIL, NORMAL = NORMAL, CONFIRM = CONFIRM, LOCK = LOCK },
  AUTO_MARKS = true,
  GetLevel = function(id) return levels[id] or NORMAL end,
  IsLocked = function(id) return (levels[id] or NORMAL) >= CONFIRM end,
  Guard = function() return false end,
  SetLevel = function(id, level) levels[id] = level end,
  ImportLevels = function(t) for id, lv in pairs(t) do levels[id] = lv; imported = imported + 1 end return imported end,
  GetScope = function() return "account" end,
  SetScope = function() end,
  OpenSettings = function() QM_SETTINGS_OPENED = true end,
}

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

-- A Vendor test build kept item levels itself: they move to Quartermaster at login.
StandingOrdersVendorDB = { items = { [600] = LOCK } }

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
EXPECT("old levels moved to Quartermaster", imported == 1 and levels[600] == LOCK, imported)
EXPECT("old levels removed from StandingOrdersVendorDB", StandingOrdersVendorDB.items == nil)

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

-- Autopilot (Junk) sells Quartermaster Junk: the gray item and the cloth marked Junk.
OPEN_VENDOR()
EXPECT("autopilot sold Quartermaster Junk", SOLD(100) and SOLD(2589), SOLD_LIST())
EXPECT("autopilot sold only Junk", #STUB_SOLD == 2, SOLD_LIST())

-- Sell All: the Normal sword only. Mail, Confirm and both Locked items stay.
SLASH("")
EXPECT("Sell All sold the Normal item", SOLD(25))
EXPECT("Sell All kept Mail", not SOLD(200))
EXPECT("Sell All kept Confirm", not SOLD(300))
EXPECT("Sell All kept the Locked gray", not SOLD(500))
EXPECT("Sell All kept the migrated Locked item", not SOLD(600))
CLOSE_VENDOR()

-- Quartermaster does the auto-marking, so Vendor's panel points there.
SLASH("status")
CALL("panel OnShow", STUB_CATEGORY.panel:GetScript("OnShow"))

-- Commands Vendor doesn't know go to Quartermaster.
local passed
SlashCmdList.SOQ = function(msg) passed = msg end
SLASH("list")
EXPECT("unknown commands pass to /soq", passed == "list", passed)

local migrated
for _, e in ipairs(StandingOrdersVendorDB.journal or {}) do if e.step == "upgrade-migrate" then migrated = e end end
EXPECT("journal proves upgrade-migrate", migrated and migrated.ok and migrated.info == "1 levels", migrated and migrated.info)
