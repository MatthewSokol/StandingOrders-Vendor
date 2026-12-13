-- Without Custodian or Mechanic (what most players have): Junk means gray, nothing is protected.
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
local SA = StandingOrdersVendor
EXPECT("StandingOrdersVendor global exists", SA ~= nil)
EXPECT("defaults: autopilot sells Junk", StandingOrdersVendorDB.autopilot == "junk", StandingOrdersVendorDB.autopilot)
EXPECT("defaults: up to Common", StandingOrdersVendorDB.quality == 1, StandingOrdersVendorDB.quality)
EXPECT("defaults: no auto-marking", StandingOrdersVendorDB.autoMark == false)
EXPECT("vendor buttons created", StandingOrdersVendorSellAllButton and StandingOrdersVendorUpToButton and StandingOrdersVendorJunkButton)
-- The row moves below the Merchant/Buyback tabs when the vendor window is too narrow for both.
MerchantFrameTab2:Show()
rawset(MerchantFrameTab2, "__right", 160)
rawset(StandingOrdersVendorSellAllButton, "__left", 120)
SA.LayoutMerchantButtons()
EXPECT("vendor buttons move below the tabs when they would overlap", StandingOrdersVendorJunkButton.__point[5] == -32, StandingOrdersVendorJunkButton.__point[5])
rawset(StandingOrdersVendorSellAllButton, "__left", 200)
SA.LayoutMerchantButtons()
EXPECT("vendor buttons stay beside the tabs when they fit", StandingOrdersVendorJunkButton.__point[5] == -2, StandingOrdersVendorJunkButton.__point[5])
EXPECT("settings panel registered", STUB_CATEGORY and STUB_CATEGORY.name == "Standing Orders: Vendor")
EXPECT("/sov is the only command", SLASH_SOV1 == "/sov" and rawget(_G, "SLASH_SOV2") == nil)

-- self-tests (the same ones /sellall test and Mechanic run)
local ok, passed, failed = SA.RunTests()
EXPECT("self-tests pass without Custodian", ok, failed .. " failed")
EXPECT("self-tests ran", passed == #SA.tests.getAll(), passed)

SLASH("help")
SLASH("debug") -- prints one line through Print; toggled back below

EXPECT("chat prefix shows the icon", LAST_CHAT and LAST_CHAT:find("|TInterface\\AddOns\\StandingOrders_Vendor\\Icon:0|t", 1, true) == 1, LAST_CHAT)
SLASH("debug")
-- Help and unknown words (wow-mod-dev ui.md §6). /sov alone sells, so it stays the main action.
SLASH("?")
EXPECT("/sov ? lists the commands", LAST_CHAT and LAST_CHAT:find("Commands (/sov settings opens the settings)", 1, true), LAST_CHAT)
SLASH("banana")
EXPECT("an unknown word points to /sov help", LAST_CHAT and LAST_CHAT:find("Unknown command 'banana': /sov help lists them.", 1, true), LAST_CHAT)
SLASH("lock")
EXPECT("a Custodian command without Custodian says it needs it", LAST_CHAT and LAST_CHAT:find("'lock' needs Standing Orders: Custodian", 1, true), LAST_CHAT)
local helped
for _, e in ipairs(StandingOrdersVendorDB.journal or {}) do if e.step == "sm-help" then helped = e end end
EXPECT("journal proves sm-help", helped and helped.ok)
SLASH("status")
SLASH("mark")
EXPECT("/sov mark without Custodian says it needs it", LAST_CHAT and LAST_CHAT:find("needs Standing Orders: Custodian", 1, true), LAST_CHAT)
for _, b in ipairs({ "StandingOrdersVendorJunkButton", "StandingOrdersVendorUpToButton", "StandingOrdersVendorSellAllButton" }) do
  EXPECT("keybinding named: " .. b, type(_G["BINDING_NAME_CLICK " .. b .. ":LeftButton"]) == "string")
end
SLASH("")
EXPECT("vendor closed: nothing sold", #STUB_SOLD == 0, SOLD_LIST())

-- The demo guard: with the demo on, an open vendor sells nothing, whatever is clicked or typed. (A vendor
-- opening ends the real demo, so the guard is switched on by hand once the vendor is open.)
StandingOrdersVendorDB.autopilot = "off"
OPEN_VENDOR()
SA.demo = true
for _, b in ipairs({ StandingOrdersVendorJunkButton, StandingOrdersVendorUpToButton, StandingOrdersVendorSellAllButton }) do
  CALL("demo: click " .. tostring(b.__name), b.Click, b, "LeftButton")
  RUN_TIMERS()
end
SLASH("")
SLASH("junk")
SLASH("upto epic")
EXPECT("demo: nothing sold (buttons, commands)", #STUB_SOLD == 0, SOLD_LIST())
EXPECT("demo: a sale shows a simulated summary marked DEMO", LAST_CHAT and LAST_CHAT:find("Up to Epic: sold", 1, true) and LAST_CHAT:find("nothing was sold", 1, true), LAST_CHAT)
SA.demo = nil
CLOSE_VENDOR()
StandingOrdersVendorDB.quality, StandingOrdersVendorDB.autopilot = 1, "junk" -- put back what this changed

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
EXPECT("upto remembers the quality", StandingOrdersVendorDB.quality == 2, StandingOrdersVendorDB.quality)

SLASH("upto banana")
EXPECT("bad quality name changes nothing", StandingOrdersVendorDB.quality == 2, StandingOrdersVendorDB.quality)

-- Sell All: the rest, except the item with no vendor price.
SLASH("")
EXPECT("Sell All sold the cloth and the blue", SOLD(2589) and SOLD(300), SOLD_LIST())
EXPECT("Sell All left the no-value item", not SOLD(400))
CLOSE_VENDOR()

-- Settings
SLASH("auto quality")
EXPECT("/sellall auto quality", StandingOrdersVendorDB.autopilot == "quality", StandingOrdersVendorDB.autopilot)
SLASH("auto nonsense")
EXPECT("bad autopilot mode changes nothing", StandingOrdersVendorDB.autopilot == "quality", StandingOrdersVendorDB.autopilot)
SLASH("config")
EXPECT("/sov config opens the panel", STUB_OPENED == 42)
CALL("panel OnShow", STUB_CATEGORY.panel:GetScript("OnShow"))
-- Without MenuUtil the picker cycles: left-click goes up a quality.
StandingOrdersVendorDB.quality = 1
CALL("quality picker click", StandingOrdersVendorUpToButton:GetScript("OnClick"), StandingOrdersVendorUpToButton, "RightButton")
EXPECT("picker moved up to Uncommon", StandingOrdersVendorDB.quality == 2, StandingOrdersVendorDB.quality)
CALL("Sell All tooltip", StandingOrdersVendorSellAllButton:GetScript("OnEnter"), StandingOrdersVendorSellAllButton)

-- Chat logging (wow-mod-dev ui.md §5). The stub's version is "test": a release build, so off.
EXPECT("chat logging: release builds default to off", SA.ChatLevel() == "off" and StandingOrdersVendorDB.chatLog == nil, SA.ChatLevel())
LAST_CHAT = nil
SA.Log("basic", "routine line")
EXPECT("off: routine lines stay out of chat", LAST_CHAT == nil, LAST_CHAT)
SLASH("log basic")
EXPECT("/sov log basic is saved", StandingOrdersVendorDB.chatLog == "basic")
local logged
for _, e in ipairs(StandingOrdersVendorDB.journal or {}) do if e.step == "sm-chatlog" then logged = e end end
EXPECT("journal proves sm-chatlog", logged and logged.ok and logged.info == "basic", logged and logged.info)
SA.Log("basic", "routine line")
EXPECT("basic: routine lines show", LAST_CHAT and LAST_CHAT:find("routine line", 1, true), LAST_CHAT)
LAST_CHAT = nil
SA.Log("verbose", "detail line")
EXPECT("basic: debugging detail stays out", LAST_CHAT == nil, LAST_CHAT)
SLASH("log loud")
EXPECT("/sov log with a bad level keeps the old one", StandingOrdersVendorDB.chatLog == "basic")
SLASH("log")
EXPECT("/sov log alone prints the level", LAST_CHAT and LAST_CHAT:find("Chat logging: basic", 1, true), LAST_CHAT)
SLASH("debug")
EXPECT("/sov debug switches verbose on", SA.ChatLevel() == "verbose")
SA.Log("verbose", "detail line")
EXPECT("verbose: debugging detail shows", LAST_CHAT and LAST_CHAT:find("detail line", 1, true), LAST_CHAT)
SLASH("debug")
EXPECT("/sov debug again returns to the saved Basic", StandingOrdersVendorDB.chatLog == "basic", StandingOrdersVendorDB.chatLog)
SLASH("log verbose")
SLASH("debug")
EXPECT("/sov debug from a chosen Verbose goes to Basic, not a reset", StandingOrdersVendorDB.chatLog == "basic", StandingOrdersVendorDB.chatLog)
SLASH("log off")
SLASH("debug")
SLASH("debug")
EXPECT("/sov debug twice from Off returns to Off", StandingOrdersVendorDB.chatLog == "off", StandingOrdersVendorDB.chatLog)
SLASH("debug") -- verbose again for the rest of the run
SLASH("test")
EXPECT("debug lines are kept for Mechanic", #SA.debugBuffer > 0, #SA.debugBuffer)
EXPECT("not registered with Mechanic (not installed)", SA.OnDebug == nil)

-- Test journal: what the release gate reads (step ids match TESTING.md)
local seen = {}
for _, e in ipairs(StandingOrdersVendorDB.journal or {}) do
  EXPECT("journal entry " .. tostring(e.step) .. " is stamped with the build", e.v == "test" and type(e.t) == "number", e.v)
  seen[e.step] = seen[e.step] or e.ok
end
for _, step in ipairs({ "smoke-login", "smoke-selftest", "acc-autopilot-junk", "acc-sell-upto", "acc-sell-all", "acc-settings" }) do
  EXPECT("journal proves " .. step, seen[step] == true)
end
EXPECT("autopilot sales aren't journaled as button presses", seen["acc-sell-junk"] == nil)
