-- Welcome and What's new popups (WhatsNew.lua): welcome on a fresh install, highlights after an upgrade,
-- nothing once seen, and lastSeenVersion saved to the real settings even when Take the tour starts the demo.
LOGIN()
local SA = StandingOrdersVendor
local function Popup() return rawget(_G, "StandingOrdersVendorWhatsNew") end
local function Close() local p = Popup(); p:Hide(); local fn = p:GetScript("OnHide"); if fn then fn(p) end end

EXPECT("a fresh install is seen as one", SA.freshInstall == true)
FIRE("PLAYER_ENTERING_WORLD")
RUN_TIMERS()
EXPECT("fresh install: the popup shows", Popup() and Popup():IsShown())
EXPECT("fresh install: it's the welcome", Popup().heading:GetText():find("Welcome", 1, true), Popup().heading:GetText())
EXPECT("Esc closes it", UISpecialFrames[1] == "StandingOrdersVendorWhatsNew", UISpecialFrames[1])
Close()
local running = SA.RunningVersion()
EXPECT("closing saves the version seen", StandingOrdersVendorDB.lastSeenVersion == running, StandingOrdersVendorDB.lastSeenVersion)

-- An upgrade from 1.0.0: What's new, then Take the tour starts the demo and the version still saves.
SA.freshInstall = false
StandingOrdersVendorDB.lastSeenVersion = "1.0.0"
SA.MaybeWhatsNew()
EXPECT("upgrade: What's new shows", Popup():IsShown() and Popup().heading:GetText() == "What's new", Popup().heading:GetText())
EXPECT("upgrade: it lists the newest highlights", Popup().body:GetText():find(SA.WhatsNew[1][1], 1, true), Popup().body:GetText())
CALL("Take the tour", Popup().tour.Click, Popup().tour, "LeftButton")
local fn = Popup():GetScript("OnHide"); fn(Popup())
EXPECT("Take the tour starts the full tour", SA.demo == true and SA.Demo.Step() == 1)
EXPECT("the version seen is saved to the real settings", StandingOrdersVendorDB.lastSeenVersion == running, StandingOrdersVendorDB.lastSeenVersion)
SA.Demo.Stop(true)

-- Seen already: nothing. A version with no highlights is just marked seen.
Popup():Hide()
SA.MaybeWhatsNew()
EXPECT("seen already: no popup", not Popup():IsShown())
EXPECT("no highlights since: nothing to show", #SA.WhatsNewSince(running, running) == 0)
SLASH("whatsnew")
EXPECT("/sov whatsnew shows it again", Popup():IsShown())
Close()
EXPECT("newer: 1.10.0 > 1.9.2", SA.VersionNewer("1.10.0", "1.9.2") and not SA.VersionNewer("1.0.0", "1.0.0"))
local ok = SA.RunTests()
EXPECT("self-tests pass (whatsnew.table, demo.guard)", ok)
