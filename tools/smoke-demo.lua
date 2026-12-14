-- The demo tour (/sov demo): every step runs, nothing sells, the saved settings never change, and a
-- vendor opening ends it. Without Custodian (the protect and automark steps say so).
STUB_BAGS[0] = {
  [1] = { itemID = 100, quality = 0, price = 5 },
  [2] = { itemID = 200, quality = 2, price = 50 },
}

LOGIN()
local SA = StandingOrdersVendor
-- Demo tooltips never hold a real item (wow-mod-dev 1.24.0): other addons add the player's own data to
-- SetItemByID, SetHyperlink and SetBagItem tooltips. Count those calls for the whole run.
local realItemTips = 0
for _, m in ipairs({ "SetItemByID", "SetHyperlink", "SetBagItem", "SetInventoryItem" }) do
  rawset(GameTooltip, m, function() realItemTips = realItemTips + 1 end)
end
local saved = StandingOrdersVendorDB
local journalBefore = #(saved.journal or {})
EXPECT("the demo is loaded", SA.Demo and #SA.Demo.STEPS >= 6, SA.Demo and #SA.Demo.STEPS)
for i, s in ipairs(SA.Demo.STEPS) do
  local n = #(type(s.lines) == "function" and s.lines() or s.lines)
  EXPECT("step " .. i .. " (" .. s.key .. ") has 1 to 3 lines", n >= 1 and n <= 3, n)
end

SLASH("demo")
EXPECT("/sov demo starts the tour", SA.demo == true)
EXPECT("the tour starts at step 1", SA.Demo.Step() == 1, SA.Demo.Step())
EXPECT("the step goes to chat", LAST_CHAT and LAST_CHAT:find("Tour 1/", 1, true), LAST_CHAT)
EXPECT("the tour panel shows", StandingOrdersVendorTour and StandingOrdersVendorTour:IsShown())
EXPECT("the tour panel says DEMO", StandingOrdersVendorTour.TitleText:GetText():find("DEMO", 1, true))
EXPECT("the stand-in vendor window shows", StandingOrdersVendorDemoMerchant and StandingOrdersVendorDemoMerchant:IsShown())
EXPECT("the stand-in window says DEMO", StandingOrdersVendorDemoMerchant.TitleText:GetText():find("DEMO", 1, true))
EXPECT("the real buttons sit in it", StandingOrdersVendorJunkButton.__point[2] == StandingOrdersVendorDemoMerchant)
EXPECT("the tour panel sits beside it", StandingOrdersVendorTour.__point[2] == StandingOrdersVendorDemoMerchant)

-- Try everything that would sell, mark or save.
STUB_MERCHANT = true -- even if the game would let a sale through, the guard stops it first
for _, b in ipairs({ StandingOrdersVendorJunkButton, StandingOrdersVendorUpToButton, StandingOrdersVendorSellAllButton }) do
  CALL("demo: click " .. tostring(b.__name), b.Click, b, "LeftButton")
end
SLASH("upto epic")
SLASH("auto all")
SLASH("log verbose")
SLASH("mark")
SLASH("lock")
EXPECT("demo: a Custodian word is refused", LAST_CHAT and LAST_CHAT:find("Not in demo mode", 1, true), LAST_CHAT)
STUB_MERCHANT = false
EXPECT("demo: nothing sold", #STUB_SOLD == 0, SOLD_LIST())
EXPECT("demo: saved quality unchanged", saved.quality == 1, saved.quality)
EXPECT("demo: saved autopilot unchanged", saved.autopilot == "junk", saved.autopilot)
EXPECT("demo: saved chat logging unchanged", saved.chatLog == nil, saved.chatLog)

-- Step through every step to the end.
for i = 2, #SA.Demo.STEPS do
  SLASH("demo next")
  EXPECT("step " .. i .. " shows", SA.Demo.Step() == i, SA.Demo.Step())
  local s = SA.Demo.STEPS[i]
  if s.frame == "settings" then
    EXPECT("step " .. i .. ": the settings page opens", SettingsPanel:IsShown())
    EXPECT("step " .. i .. ": the tour panel sits beside it", StandingOrdersVendorTour.__point[2] == SettingsPanel)
  elseif s.frame == "row" then
    EXPECT("step " .. i .. ": the settings page is closed", not SettingsPanel:IsShown())
  end
end
SLASH("demo back")
EXPECT("/sov demo back goes back a step", SA.Demo.Step() == #SA.Demo.STEPS - 1, SA.Demo.Step())
SLASH("demo list")
EXPECT("/sov demo list names the steps", LAST_CHAT and LAST_CHAT:find("buttons, quality", 1, true), LAST_CHAT)
SLASH("demo banana")
EXPECT("an unknown step points to the list", LAST_CHAT and LAST_CHAT:find("/sov demo list", 1, true), LAST_CHAT)
SLASH("demo quality")
EXPECT("/sov demo <step> jumps to it", SA.Demo.Step() == 2, SA.Demo.Step())
SLASH("demo shots")
EXPECT("screenshot mode answers (dev build only)", LAST_CHAT and (LAST_CHAT:find("Screenshot mode", 1, true)), LAST_CHAT)
EXPECT("screenshot mode is on (the harness loads DemoShots.lua, like a dev build)", SA.demoShots == true)
EXPECT("screenshot mode hides the tour panel", not StandingOrdersVendorTour:IsShown())
EXPECT("screenshot mode hides the DEMO marker", not StandingOrdersVendorDemoMerchant.TitleText:GetText():find("DEMO", 1, true))
SLASH("demo shots")
EXPECT("screenshot mode off: the marker is back", StandingOrdersVendorDemoMerchant.TitleText:GetText():find("DEMO", 1, true))
SLASH("demo next")
for _ = 1, #SA.Demo.STEPS do SLASH("demo next") end
EXPECT("Next on the last step ends the tour", SA.demo == nil)
EXPECT("the buttons are back under the vendor window", StandingOrdersVendorJunkButton.__point[2] == MerchantFrame)
EXPECT("the stand-in window is gone", not StandingOrdersVendorDemoMerchant:IsShown())
EXPECT("the tour panel is gone", not StandingOrdersVendorTour:IsShown())
EXPECT("the real settings are back", SA.internal.DB() == saved)
EXPECT("no journal lines from the demo were saved", #(saved.journal or {}) == journalBefore, #(saved.journal or {}))
SLASH("demo off")
EXPECT("/sov demo off with no demo says so", LAST_CHAT and LAST_CHAT:find("isn't running", 1, true), LAST_CHAT)

-- A vendor opening ends the demo; the autopilot then runs on the real settings.
SLASH("demo")
OPEN_VENDOR()
EXPECT("a vendor ends the demo", SA.demo == nil)
EXPECT("then the real autopilot sells the Junk", SOLD(100) and not SOLD(200), SOLD_LIST())
MerchantFrame:Show()
SLASH("demo")
EXPECT("the demo won't start at an open vendor", SA.demo == nil)
MerchantFrame:Hide()
CLOSE_VENDOR()

-- A sell button clicked in the demo prints the summary a real sale would (made-up numbers, DEMO marker),
-- for players to see, and for the screenshot GIF; still nothing is sold.
local soldBefore = #STUB_SOLD
SA.demo = true
LAST_CHAT = nil
CALL("demo: click Junk again", StandingOrdersVendorJunkButton.Click, StandingOrdersVendorJunkButton, "LeftButton")
EXPECT("demo: Junk shows a simulated sale summary", LAST_CHAT and LAST_CHAT:find("Junk: sold 6 of 6 stacks for", 1, true) and LAST_CHAT:find("DEMO", 1, true), LAST_CHAT)
SA.demoShots = true
CALL("demo: click Sell All in screenshot mode", StandingOrdersVendorSellAllButton.Click, StandingOrdersVendorSellAllButton, "LeftButton")
EXPECT("demo: screenshot mode hides the DEMO marker on the summary", LAST_CHAT and LAST_CHAT:find("Sell All: sold 14 of 14", 1, true) and not LAST_CHAT:find("DEMO", 1, true), LAST_CHAT)
SA.demoShots, SA.demo = nil, nil
EXPECT("demo: the simulated sales sold nothing", #STUB_SOLD == soldBefore, SOLD_LIST())
EXPECT("no demo tooltip held a real item (SetItemByID, SetHyperlink, SetBagItem)", realItemTips == 0, realItemTips)
