-- Vendor self-tests. One list, three ways to run it:
--   * in game: /sov test (no other addon needed)
--   * Mechanic's Tests tab, when Mechanic is installed (Mechanic.lua registers SA.tests)
--   * offline: node tools/harness.js (tools/smoke.lua runs them in a Lua VM with stubbed WoW API)
-- Tests never sell, mark or move anything, and put back any setting they change.
-- SA.tests follows MechanicLib's tests contract: getAll, getCategories, run, runAll, getResult.

local SA = _G.StandingOrdersVendor
local I = SA.internal

local defs, byId, results = {}, {}, {}

local function Add(id, name, category, fn)
  local def = { id = id, name = name, category = category, fn = fn }
  defs[#defs + 1] = def
  byId[id] = def
end

-- Collects { label, value, status } rows. passed is false if any row failed.
local function Checker()
  local c = { details = {}, failed = 0 }
  function c.eq(label, got, want)
    local ok = got == want
    if not ok then c.failed = c.failed + 1 end
    c.details[#c.details + 1] = {
      label = label,
      value = ok and tostring(got) or ("got " .. tostring(got) .. ", want " .. tostring(want)),
      status = ok and "pass" or "fail",
    }
  end
  function c.warn(label, value)
    c.details[#c.details + 1] = { label = label, value = value, status = "warn" }
  end
  function c.result(summary)
    local passed = c.failed == 0
    return passed, passed and summary or (c.failed .. " check(s) failed"), c.details
  end
  return c
end

-- Custodian's "Disenchant" (1.25), "Mail" (1.5) and "Always on me" (5) levels: no Vendor mode may ever sell them.
local DISENCHANT, MAIL, ONME = 1.25, 1.5, 5

---------------------------------------------------------------------------------------------------
-- Filters

Add("filters.levels", "Each mode sells only the levels it should", "Filters", function()
  local L, c = I.LEVELS, Checker()
  local all, junk, upTo = I.SellAllFilter, I.JunkFilter, I.UpToFilter(2)
  -- quality 1 is left out here: it needs an item ID (white crafting materials, next test)
  c.eq("Sell All: Junk", all(L.JUNK, nil, 0), true)
  c.eq("Sell All: Normal", all(L.NORMAL, nil, 3), true)
  for _, lv in ipairs({ { "Disenchant", DISENCHANT }, { "Mail", MAIL }, { "Confirm", L.CONFIRM }, { "Locked", L.LOCK },
      { "Always on me", ONME } }) do
    c.eq("Sell All: " .. lv[1], all(lv[2], nil, 0), false)
    c.eq("Junk: " .. lv[1], junk(lv[2], nil, 0), false)
    c.eq("Up to Uncommon: " .. lv[1], upTo(lv[2], nil, 0), false)
  end
  c.eq("Junk: Junk", junk(L.JUNK, nil, 4), true)
  c.eq("Junk: Normal", junk(L.NORMAL, nil, 0), false)
  c.eq("Up to Uncommon: Junk of any quality", upTo(L.JUNK, nil, 4), true)
  c.eq("Up to Uncommon: Normal gray", upTo(L.NORMAL, nil, 0), true)
  c.eq("Up to Uncommon: Normal green", upTo(L.NORMAL, nil, 2), true)
  c.eq("Up to Uncommon: Normal blue", upTo(L.NORMAL, nil, 3), false)
  c.eq("Up to Uncommon: unknown quality", upTo(L.NORMAL, nil, nil), false)
  return c.result("Every mode keeps Disenchant, Mail, Confirm, Locked and Always on me")
end)

-- Linen Cloth (Trade Goods) and Worn Shortsword (a weapon): both white, in every client's item cache.
local LINEN, SHORTSWORD = 2589, 25

Add("filters.whitemats", "White crafting materials are kept unless included", "Filters", function()
  local L, c, db = I.LEVELS, Checker(), I.DB()
  c.eq("Linen Cloth is a crafting material", I.IsCraftingMat(LINEN), true)
  c.eq("Worn Shortsword is not", I.IsCraftingMat(SHORTSWORD), false)
  local saved = db.includeWhiteMats
  local ok, err = pcall(function()
    local upTo = I.UpToFilter(1)
    db.includeWhiteMats = false
    c.eq("Setting off: Linen Cloth kept", upTo(L.NORMAL, LINEN, 1), false)
    c.eq("Setting off: Worn Shortsword sold", upTo(L.NORMAL, SHORTSWORD, 1), true)
    c.eq("Setting off: Linen Cloth marked Junk still sold", upTo(L.JUNK, LINEN, 1), true)
    db.includeWhiteMats = true
    c.eq("Setting on: Linen Cloth sold", upTo(L.NORMAL, LINEN, 1), true)
  end)
  db.includeWhiteMats = saved
  if not ok then error(err, 0) end
  return c.result("Kept by default, sold when the setting is on")
end)

---------------------------------------------------------------------------------------------------
-- Commands

Add("commands.quality", "/sov upto understands quality names", "Commands", function()
  local c, P = Checker(), I.ParseQuality
  for word, want in pairs({ grey = 0, gray = 0, poor = 0, white = 1, common = 1, green = 2, uncommon = 2,
      blue = 3, rare = 3, purple = 4, epic = 4, ["3"] = 3, EPIC = 4 }) do
    c.eq("upto " .. word, P(word), want)
  end
  c.eq("upto legendary", P("legendary"), nil)
  c.eq("upto 9", P("9"), nil)
  c.eq("upto (nothing)", P(""), nil)
  return c.result("Names, colors and numbers all work")
end)

Add("commands.log", "Chat logging: off, basic, verbose", "Commands", function()
  local c, dev = Checker(), SA.IsDevVersion
  for v, want in pairs({ ["@project-version@"] = true, ["v1.0.3-2-gabc1234"] = true, ["1.0.3-dirty"] = true,
      ["candidate/v1.0.3"] = true, ["1152a65"] = true, dev = true, [""] = true, ["1.0.3"] = false, ["v1.0.3"] = false }) do
    c.eq("dev build? " .. (v == "" and "(no version)" or v), dev(v), want)
  end
  local level = SA.ChatLevel()
  c.eq("current level is valid", SA.LOG_LEVELS[level] ~= nil, true)
  c.eq("levels are ordered", SA.LOG_LEVELS.off < SA.LOG_LEVELS.basic and SA.LOG_LEVELS.basic < SA.LOG_LEVELS.verbose, true)
  c.eq("no choice saved: off", (StandingOrdersVendorDB and StandingOrdersVendorDB.chatLog) and "off" or level, "off")
  return c.result("Now " .. level .. ", off by default")
end)

-- The one-time upgrade to "off by default", on scratch tables (never the real settings).
Add("commands.logupgrade", "Chat logging: your saved level survives the switch to off", "Commands", function()
  local c, U = Checker(), SA.UpgradeChatLog
  local function run(t, existed, dev) U(t, existed, dev); return t end
  c.eq("fresh install, dev build: off", run({}, false, true).chatLog, nil)
  c.eq("existing dev install, nothing chosen: keeps basic", run({}, true, true).chatLog, "basic")
  c.eq("existing dev install, verbose chosen: stays verbose", run({ chatLog = "verbose" }, true, true).chatLog, "verbose")
  c.eq("existing dev install, off chosen: stays off", run({ chatLog = "off" }, true, true).chatLog, "off")
  c.eq("existing release install, nothing chosen: off", run({}, true, false).chatLog, nil)
  local t = run({}, false, true)
  c.eq("runs once: a later load doesn't add basic", run(t, true, true).chatLog, nil)
  return c.result("Saved Basic or Verbose stays; fresh installs start at Off")
end)

-- The demo guard: with the demo on (switched on quietly here, for this test only), nothing sells or marks.
-- Quiet calls, so nothing prints; the real demo state comes back whatever happens.
Add("demo.guard", "The demo tour never sells or marks", "Commands", function()
  local c, was = Checker(), SA.demo
  SA.demo = true
  local ok, err = pcall(function()
    c.eq("the guard is up", SA.DemoBlocked(true), true)
    c.eq("Sell All is refused", I.StartSelling(I.SellAllFilter, "Sell All", true), "demo")
    c.eq("Junk is refused", I.StartSelling(I.JunkFilter, "Junk", true), "demo")
    c.eq("Up to is refused", I.StartSelling(I.UpToFilter(4), "Up to", true), "demo")
    c.eq("Mark Junk now marks nothing", I.AutoMark(true), 0)
  end)
  SA.demo = was
  if not ok then c.eq("ran without an error", tostring(err), "no error") end
  c.eq("the guard is down without the demo", SA.DemoBlocked(true), was and true or false)
  return c.result("selling and marking refused in the demo")
end)

-- The What's new highlights (WhatsNew.lua): newest first, plain X.Y.Z, short lines, none ahead of a release build.
Add("whatsnew.table", "What's new highlights are well formed", "Commands", function()
  local c, list = Checker(), SA.WhatsNew or {}
  c.eq("there are highlights", #list > 0, true)
  for i, e in ipairs(list) do
    c.eq(tostring(e.v) .. " is X.Y.Z", type(e.v) == "string" and e.v:match("^%d+%.%d+%.%d+$") ~= nil, true)
    if i > 1 then c.eq(tostring(e.v) .. " is older than the one above", SA.VersionNewer(list[i - 1].v, e.v), true) end
    c.eq(tostring(e.v) .. " has 1 to 3 lines", #e >= 1 and #e <= 3, true)
    for n, line in ipairs(e) do c.eq(e.v .. " line " .. n .. " fits (90 characters)", #line <= 90, true) end
  end
  local get = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
  local v = get and get("StandingOrders_Vendor", "Version") or ""
  if list[1] and v:match("^%d+%.%d+%.%d+$") then
    c.eq("the newest isn't ahead of this release (" .. v .. ")", SA.VersionNewer(list[1].v, v), false)
  end
  return c.result(#list .. " versions")
end)

---------------------------------------------------------------------------------------------------
-- Environment: how Vendor is set up on this character

Add("env.settings", "Saved settings are valid", "Environment", function()
  local c, db = Checker(), I.DB()
  local modes = {}
  for _, m in ipairs(I.AUTOPILOT_MODES) do modes[m] = true end
  c.eq("autopilot is a known mode (" .. tostring(db.autopilot) .. ")", modes[db.autopilot] == true, true)
  c.eq("up-to quality is 0-" .. I.MAX_QUALITY, type(db.quality) == "number" and db.quality >= 0 and db.quality <= I.MAX_QUALITY, true)
  c.eq("auto-mark quality is 0-" .. I.MAX_QUALITY, type(db.autoMarkQuality) == "number" and db.autoMarkQuality >= 0 and db.autoMarkQuality <= I.MAX_QUALITY, true)
  c.eq("auto-mark is on or off", type(db.autoMark), "boolean")
  c.eq("include white materials is on or off", type(db.includeWhiteMats), "boolean")
  c.eq("auto-marked list exists", type(db.autoMarked), "table")
  return c.result("Settings look right")
end)

Add("env.ui", "Vendor buttons and settings panel exist", "Environment", function()
  local c = Checker()
  for _, name in ipairs({ "StandingOrdersVendorSellAllButton", "StandingOrdersVendorUpToButton", "StandingOrdersVendorJunkButton" }) do
    c.eq(name, _G[name] ~= nil, true)
  end
  c.eq("Settings panel registered", I.Category() ~= nil, true)
  return c.result("Buttons and panel are there")
end)

Add("env.custodian", "Standing Orders: Custodian (optional) is usable", "Environment", function()
  local c, KS = Checker(), I.Custodian()
  if not KS then
    c.warn("Standing Orders: Custodian", "not installed: nothing is protected, Junk means gray")
    return c.result("Standing Orders: Custodian isn't installed (optional)")
  end
  for _, fn in ipairs({ "GetLevel", "IsLocked", "Guard", "SetLevel" }) do
    c.eq("StandingOrdersCustodian." .. fn, type(KS[fn]), "function")
  end
  c.eq("StandingOrdersCustodian.LEVELS.JUNK", KS.LEVELS and KS.LEVELS.JUNK, I.LEVELS.JUNK)
  c.eq("StandingOrdersCustodian.LEVELS.NORMAL", KS.LEVELS and KS.LEVELS.NORMAL, I.LEVELS.NORMAL)
  c.eq("StandingOrdersCustodian.LEVELS.CONFIRM", KS.LEVELS and KS.LEVELS.CONFIRM, I.LEVELS.CONFIRM)
  if KS.AUTO_MARKS then c.warn("Auto-mark Junk", "done by Standing Orders") end
  -- Per-copy marks (Custodian 1.2.0): Vendor sells by the mark of the copy in each slot. Read them all once.
  if KS.GetSlotLevel then
    local C, failed, own = C_Container, 0, 0
    for bag = 0, NUM_BAG_SLOTS or 4 do
      for slot = 1, C.GetContainerNumSlots(bag) do
        local info = C.GetContainerItemInfo(bag, slot)
        if info and info.itemID then
          local ok, level = pcall(KS.GetSlotLevel, bag, slot)
          if not (ok and type(level) == "number") then failed = failed + 1
          elseif level ~= KS.GetLevel(info.itemID) then own = own + 1 end
        end
      end
    end
    c.eq("StandingOrdersCustodian.GetSlotLevel reads every bag slot (failures)", failed, 0)
    if own > 0 then c.warn("Per-copy marks", own .. " bag item(s) go by their own copy's mark") end
  else
    c.warn("Per-copy marks", "not in this Custodian build: each item's mark counts")
  end
  return c.result("Standing Orders: Custodian is installed and its API matches")
end)

---------------------------------------------------------------------------------------------------
-- Runner

local clock = debugprofilestop or function() return 0 end

local function Run(id)
  local def = byId[id]
  if not def then return nil end
  local start = clock()
  local ok, passed, message, details = pcall(def.fn)
  if not ok then passed, message, details = false, "Error: " .. tostring(passed), nil end
  local r = { passed = passed, message = message, details = details, duration = (clock() - start) / 1000 }
  results[id] = r
  return r
end

SA.tests = {
  getAll = function()
    local list = {}
    for i, d in ipairs(defs) do list[i] = { id = d.id, name = d.name, category = d.category } end
    return list
  end,
  getCategories = function() return { "Filters", "Commands", "Environment" } end,
  run = Run,
  -- Mechanic's Run All does `local passed, total = tests.runAll()`, so return counts, not results.
  runAll = function()
    local passed = 0
    for _, d in ipairs(defs) do
      if Run(d.id).passed then passed = passed + 1 end
    end
    return passed, #defs
  end,
  getResult = function(id) return results[id] end,
}

-- /sov test: run everything and print the failures.
function SA.RunTests()
  local passed, failed = 0, 0
  for _, d in ipairs(defs) do
    local r = Run(d.id)
    if r.passed then
      passed = passed + 1
    else
      failed = failed + 1
      I.Print("|cffff4040FAIL|r %s: %s", d.name, tostring(r.message))
      for _, row in ipairs(r.details or {}) do
        if row.status == "fail" then print("    " .. row.label .. ": " .. tostring(row.value)) end
      end
    end
    for _, row in ipairs(r.details or {}) do
      if row.status == "warn" then I.Print("|cffffcc00note|r %s: %s", row.label, tostring(row.value)) end
    end
  end
  I.Print("Self-test: %d passed, %d failed.%s", passed, failed,
    failed == 0 and " |cff33ff99All good.|r" or "")
  I.Journal("smoke-selftest", failed == 0, passed .. "/" .. #defs)
  return failed == 0, passed, failed
end

-- Also run them quietly a few seconds after login, for the test journal: a clean-install or upgrade
-- pass then proves the self-tests without anyone typing /sov test. Nothing is printed.
local login = CreateFrame("Frame")
login:RegisterEvent("PLAYER_LOGIN")
login:SetScript("OnEvent", function(self)
  self:UnregisterEvent("PLAYER_LOGIN")
  C_Timer.After(3, function()
    local passed, total = SA.tests.runAll()
    I.Journal("smoke-selftest", passed == total, passed .. "/" .. total)
  end)
end)
