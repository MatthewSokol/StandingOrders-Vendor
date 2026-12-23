-- LagLens (optional): Vendor reports its bag scans, sales and state through LagLens's API, and the
-- reports are constant words and numbers (no item or player text).
local counts, marks, provider = {}, {}, nil
LagLens = {
  Count = function(addon, key, n) counts[addon .. ":" .. key] = (counts[addon .. ":" .. key] or 0) + (n or 1) end,
  Mark = function(addon, text) marks[#marks + 1] = addon .. ":" .. text end,
  Provide = function(addon, fn) provider = { addon = addon, fn = fn } end,
}
-- A clock the test drives: each read moves it on by STEP seconds, so a bag scan takes STEP.
NOW, STEP = 0, 0
GetTimePreciseSec = function() local v = NOW; NOW = NOW + STEP; return v end
STUB_BAGS[0] = {
  [1] = { itemID = 100, quality = 0, price = 5 },
  [2] = { itemID = 101, quality = 0, price = 3 },
  [3] = { itemID = 300, quality = 3, price = 90 },
}

LOGIN()
EXPECT("LagLens: Vendor registers a provider at load", provider and provider.addon == "StandingOrders_Vendor", provider and provider.addon)
OPEN_VENDOR() -- the autopilot sells Junk
EXPECT("LagLens: the autopilot is marked", marks[1] == "StandingOrders_Vendor:autopilot", marks[1])
EXPECT("LagLens: each sale counts", counts["StandingOrders_Vendor:sell"] == 2, counts["StandingOrders_Vendor:sell"])
EXPECT("LagLens: bag slots scanned count", (counts["StandingOrders_Vendor:bagSlots"] or 0) >= 3, counts["StandingOrders_Vendor:bagSlots"])
local sawStart, sawDone = false, false
for _, m in ipairs(marks) do
  if m == "StandingOrders_Vendor:sell started" then sawStart = true end
  if m == "StandingOrders_Vendor:sell done" then sawDone = true end
end
EXPECT("LagLens: a sale is marked started and done", sawStart and sawDone)

local state = provider.fn("snapshot")
EXPECT("LagLens: state says the sale finished", state.selling == false and state.lastSold == 2, state.lastSold)
EXPECT("LagLens: state has the scan times", type(state.scanMs) == "number" and type(state.worstScanMs) == "number")
EXPECT("LagLens: state has the settings", state.autopilot == "junk" and state.custodian == false)
local n, plain = 0, true
for k, v in pairs(state) do
  n = n + 1
  if type(k) ~= "string" or k:find("[ ,:=]") or not (type(v) == "number" or type(v) == "boolean" or type(v) == "string") then plain = false end
end
EXPECT("LagLens: state is a small plain table with constant keys", plain and n <= 20, n)
EXPECT("LagLens: reading state twice changes nothing", provider.fn("api").worstScanMs == state.worstScanMs)
CLOSE_VENDOR()

-- The worst scan covers the last 30 to 60 seconds and ages out with no new scan (LagLens review of #68):
-- scans of 40 ms at t=0, 35 ms at t=30, 3 ms at t=61, then nothing until t=600.
local function Visit(at, ms) NOW, STEP = at, ms / 1000; OPEN_VENDOR(); CLOSE_VENDOR(); STEP = 0 end
Visit(1000 * 30, 40)
Visit(1000 * 30 + 30, 35)
Visit(1000 * 30 + 61, 3)
local w = provider.fn("snapshot")
EXPECT("LagLens: a 35 ms scan 31 s ago is still the worst", math.abs(w.worstScanMs - 35) < 0.5, w.worstScanMs)
EXPECT("LagLens: its age is about 31 s", w.worstScanAge >= 30 and w.worstScanAge <= 32, w.worstScanAge)
NOW = 1000 * 30 + 600
w = provider.fn("snapshot")
EXPECT("LagLens: with no scan for minutes, the worst is gone", w.worstScanMs == 0 and w.worstScanAge == -1, tostring(w.worstScanMs) .. " " .. tostring(w.worstScanAge))
