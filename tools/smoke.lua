-- Without Faves or Mechanic (what most players have): Junk means gray, nothing is protected.
-- Bags: gray junk, white cloth, white sword, green, blue, and an item with no vendor price.
STUB_BAGS[0] = {
  [1] = { itemID = 100, quality = 0, price = 5 },
  [2] = { itemID = 2589, quality = 1, price = 10, classID = 7 },
  [3] = { itemID = 25, quality = 1, price = 7, classID = 2 },
  [4] = { itemID = 200, quality = 2, price = 50 },
  [5] = { itemID = 300, quality = 3, price = 90 },
  [6] = { itemID = 400, quality = 1, hasNoValue = true },
}

LOGIN()
local SA = SellAll
EXPECT("SellAll global exists", SA ~= nil)
EXPECT("defaults: autopilot sells Junk", SellAllDB.autopilot == "junk", SellAllDB.autopilot)
EXPECT("defaults: up to Common", SellAllDB.quality == 1, SellAllDB.quality)
EXPECT("defaults: no auto-marking", SellAllDB.autoMark == false)
EXPECT("vendor buttons created", SellAllMerchantButton and SellAllUpToButton and SellAllJunkButton)
EXPECT("settings panel registered", STUB_CATEGORY and STUB_CATEGORY.name == "Standing Orders: Vendor")
EXPECT("/sov is the command, /sellall its alias", SLASH_SELLALL1 == "/sov" and SLASH_SELLALL2 == "/sellall")

-- self-tests (the same ones /sellall test and Mechanic run)
local ok, passed, failed = SA.RunTests()
EXPECT("self-tests pass without Faves", ok, failed .. " failed")
EXPECT("self-tests ran", passed == #SA.tests.getAll(), passed)

SLASH("help")
SLASH("status")
SLASH("")
EXPECT("vendor closed: nothing sold", #STUB_SOLD == 0, SOLD_LIST())

-- Autopilot (Junk) sells only the gray item.
OPEN_VENDOR()
EXPECT("autopilot sold the gray item", SOLD(100))
EXPECT("autopilot sold only that", #STUB_SOLD == 1, SOLD_LIST())

-- Up to Uncommon: white sword and green go; white cloth (crafting material) and blue stay.
SLASH("upto uncommon")
EXPECT("up to Uncommon sold the white sword", SOLD(25))
EXPECT("up to Uncommon sold the green", SOLD(200))
EXPECT("up to Uncommon kept white cloth", not SOLD(2589))
EXPECT("up to Uncommon kept the blue", not SOLD(300))
EXPECT("upto remembers the quality", SellAllDB.quality == 2, SellAllDB.quality)

SLASH("upto banana")
EXPECT("bad quality name changes nothing", SellAllDB.quality == 2, SellAllDB.quality)

-- Sell All: the rest, except the item with no vendor price.
SLASH("")
EXPECT("Sell All sold the cloth and the blue", SOLD(2589) and SOLD(300), SOLD_LIST())
EXPECT("Sell All left the no-value item", not SOLD(400))
CLOSE_VENDOR()

-- Settings
SLASH("auto quality")
EXPECT("/sellall auto quality", SellAllDB.autopilot == "quality", SellAllDB.autopilot)
SLASH("auto nonsense")
EXPECT("bad autopilot mode changes nothing", SellAllDB.autopilot == "quality", SellAllDB.autopilot)
SLASH("config")
EXPECT("/sov config opens the panel", STUB_OPENED == 42)
CALL("panel OnShow", STUB_CATEGORY.panel:GetScript("OnShow"))
-- Without MenuUtil the picker cycles: left-click goes up a quality.
SellAllDB.quality = 1
CALL("quality picker click", SellAllUpToButton:GetScript("OnClick"), SellAllUpToButton, "RightButton")
EXPECT("picker moved up to Uncommon", SellAllDB.quality == 2, SellAllDB.quality)
CALL("Sell All tooltip", SellAllMerchantButton:GetScript("OnEnter"), SellAllMerchantButton)

SLASH("debug")
EXPECT("debug toggles on", SellAllDB.debug == true)
SLASH("test")
EXPECT("debug lines are kept for Mechanic", #SA.debugBuffer > 0, #SA.debugBuffer)
EXPECT("not registered with Mechanic (not installed)", SA.OnDebug == nil)

-- Test journal: what the release gate reads (step ids match TESTING.md)
local seen = {}
for _, e in ipairs(SellAllDB.journal or {}) do
  EXPECT("journal entry " .. tostring(e.step) .. " is stamped with the build", e.v == "test" and type(e.t) == "number", e.v)
  seen[e.step] = seen[e.step] or e.ok
end
for _, step in ipairs({ "smoke-login", "smoke-selftest", "acc-autopilot-junk", "acc-sell-upto", "acc-sell-all", "acc-settings" }) do
  EXPECT("journal proves " .. step, seen[step] == true)
end
EXPECT("autopilot sales aren't journaled as button presses", seen["acc-sell-junk"] == nil)
