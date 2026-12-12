-- The demo tour (/sov demo): one step per feature, in the README's order, with a tour panel beside the
-- window each step shows (its lines, Back, Next, End tour). Started only by the player. While it runs:
--   * the saved settings are swapped for an in-memory copy (I.UseDB), so nothing is saved;
--   * SA.DemoBlocked (Vendor.lua) refuses every sale and mark, and the autopilot pauses;
--   * the real vendor buttons sit in a stand-in "Demo Merchant" window marked DEMO, and the settings
--     page says DEMO too;
--   * opening a vendor ends it, so the buttons you can sell with are always real.
-- Selling itself is explained, never performed. /reload and logging out end it too.

local SA = _G.StandingOrdersVendor
local I = SA.internal
local Demo = {}
SA.Demo = Demo

local real, panel, holder = nil, nil, nil
local step = 0

local function Copy(t)
  if type(t) ~= "table" then return t end
  local out = {}
  for k, v in pairs(t) do out[k] = Copy(v) end
  return out
end

-- The demo's settings: yours, copied, with Up to on Uncommon so the button shows a quality's color.
local function Build()
  local db = Copy(real)
  db.journal, db.quality = {}, 2
  return db
end

local function Marker() return SA.demoShots and "" or "  |cffff4040DEMO|r" end

---------------------------------------------------------------------------------------------------
-- The stand-in window: the real buttons, moved out from under the vendor window while the tour runs.

local function MakeHolder()
  holder = CreateFrame("Frame", "StandingOrdersVendorDemoMerchant", UIParent, "BasicFrameTemplateWithInset")
  holder:SetSize(330, 104)
  holder:SetPoint("CENTER", UIParent, "CENTER", -190, 140)
  holder:SetFrameStrata("HIGH")
  holder:SetClampedToScreen(true)
  holder:SetMovable(true)
  holder:EnableMouse(true)
  holder:RegisterForDrag("LeftButton")
  holder:SetScript("OnDragStart", holder.StartMoving)
  holder:SetScript("OnDragStop", holder.StopMovingOrSizing)
  local close = rawget(holder, "CloseButton") -- the template's X ends the tour
  if type(close) == "table" then close:SetScript("OnClick", function() Demo.Stop() end) end
  holder.note = holder:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  holder.note:SetPoint("TOPLEFT", 14, -32)
  holder.note:SetWidth(302)
  holder.note:SetJustifyH("LEFT")
  holder.note:SetText("Under every vendor window, these buttons sell for you. Here they only show what they do.")
  holder:Hide()
end

local function Row() return SA.merchantRow or {} end

local function HideSettings()
  if SettingsPanel and SettingsPanel:IsShown() and HideUIPanel then HideUIPanel(SettingsPanel) end
end

local function ShowRow()
  HideSettings()
  if not holder then MakeHolder() end
  holder.TitleText:SetText("Demo Merchant" .. Marker())
  local r = Row()
  for _, b in pairs(r) do
    b:SetParent(holder)
    b:SetFrameStrata(holder:GetFrameStrata())
    b:SetFrameLevel((holder:GetFrameLevel() or 1) + 5)
  end
  if r.junk then
    r.junk:ClearAllPoints()
    r.junk:SetPoint("BOTTOMRIGHT", holder, "BOTTOMRIGHT", -14, 14)
  end
  holder:Show()
end

local function PutRowBack()
  local r = Row()
  for _, b in pairs(r) do
    b:SetParent(MerchantFrame)
    b:SetFrameStrata(MerchantFrame:GetFrameStrata())
    b:SetFrameLevel((MerchantFrame:GetFrameLevel() or 1) + 1)
  end
  if SA.LayoutMerchantButtons then SA.LayoutMerchantButtons() end
  if holder then holder:Hide() end
end

-- A button's own tooltip, as hovering shows it, under the stand-in window (clear of the tour panel).
local function ShowTip(b)
  local fn = b and b:GetScript("OnEnter")
  if not fn then return end
  fn(b)
  GameTooltip:ClearAllPoints()
  GameTooltip:SetPoint("TOPLEFT", holder, "BOTTOMLEFT", 0, -4)
end

local function OpenSettings()
  if holder then holder:Hide() end
  SA:OpenSettings()
end

local function Refresh()
  I.RefreshPickers()
  I.RefreshPanel()
end

---------------------------------------------------------------------------------------------------
-- Start and stop

function Demo.Start()
  if SA.demo then return true end
  if MerchantFrame and MerchantFrame:IsShown() then
    I.Err("Close the vendor first: the demo never runs where you could sell.")
    return false
  end
  real = I.DB()
  if not real then return false end
  SA.demo = true
  I.UseDB(Build())
  Refresh()
  return true
end

function Demo.Stop(quiet)
  if not SA.demo then return end
  if real then I.UseDB(real) end
  SA.demo, SA.demoShots, real, step = nil, nil, nil, 0
  PutRowBack()
  if panel then panel:Hide() end
  GameTooltip:Hide()
  Refresh()
  if not quiet then I.Print("Demo ended: your own settings are back. /sov demo replays the tour.") end
end

function Demo.On() return SA.demo == true end

---------------------------------------------------------------------------------------------------
-- The tour: one step per feature, in the README's order. lines: a table, or a function returning one.

local function Custodian() return I.Custodian() ~= nil end

local STEPS = {
  { key = "buttons", title = "Three buttons on every vendor", frame = "row", run = function() ShowRow() end, lines = {
    "Under every vendor window sit three buttons: Sell All, Up to a quality, and Junk. One click sells, with no confirmation popup.",
    "Here they're on a stand-in window, so clicking them sells nothing.",
    "After each sale, chat says what it made, such as \"Junk: sold 6 of 6 stacks for 1g 20s.\"" } },
  { key = "quality", title = "Pick the quality", frame = "row", run = function() ShowRow(); ShowTip(Row().upTo) end, lines = {
    "Up to sells everything of the quality it shows, or lower, plus Junk. Here it's set to Uncommon.",
    "Click the small arrow beside it (or right-click Up to) to pick Poor, Common, Uncommon, Rare or Epic, each in its color. Try it: the demo doesn't keep your pick." } },
  { key = "mats", title = "Keeps crafting materials", frame = "settings", run = OpenSettings, lines = {
    "Selling up to Common or higher keeps white cloth, herbs, ore and leather for crafting. White gear and weapons still sell.",
    "Include white crafting materials, on this settings page, changes that. Items marked Junk always sell." } },
  { key = "autopilot", title = "Sells Junk when a vendor opens", frame = "settings", run = OpenSettings, lines = {
    "When a vendor opens: Sell Junk by default. Pick Do nothing, Sell up to a quality or Sell All instead.",
    "It runs only at a vendor you opened, and stops when you close it. The demo never runs it." } },
  { key = "protect", title = "Never sells what you protect", frame = "row", run = function() ShowRow(); ShowTip(Row().all) end,
    lines = function()
      return {
        Custodian() and "Items you mark Disenchant, Confirm, Locked or Always on me in Standing Orders: Custodian are always skipped, as each button's tooltip says."
          or "Standing Orders: Custodian isn't installed, so nothing is protected yet. With it, items you mark Confirm, Locked or Always on me are always skipped.",
        "Each copy counts on its own: a BoE item you've equipped isn't sold for its item's Junk mark.",
        "Sell All and Up to also leave alone what VendorFlip holds to post on the auction house or to disenchant." }
    end },
  { key = "ways", title = "Sell however you like", frame = "row", run = function() GameTooltip:Hide(); ShowRow() end, lines = {
    "Besides the buttons: keybindings (Esc > Key Bindings > AddOns > Standing Orders: Vendor), /sov (Sell All), /sov upto <quality> and /sov junk.",
    "All of them work only while a vendor you opened is open." } },
  { key = "automark", title = "Auto-mark Junk", frame = "settings", run = OpenSettings, lines = function()
    return {
      Custodian() and "Auto-mark Junk (off by default): new unmarked items at a quality you pick become Junk when they land in your bags. Mark Junk now (or /sov mark) does it once."
        or "Auto-mark Junk needs Standing Orders: Custodian: it keeps the Junk marks.",
      "Chat logging, at the bottom of this page, sets how much the addon says in chat." }
  end },
  { key = "start", title = "Start for real", frame = "none", run = function() HideSettings(); if holder then holder:Hide() end end, lines = {
    "To start: talk to any vendor and click Junk, or let it sell your Junk by itself when the window opens.",
    "Click End tour (or /sov demo off) to get your own settings back; /sov demo replays this tour." } },
}
Demo.STEPS = STEPS

local function LinesOf(s) return type(s.lines) == "function" and s.lines() or s.lines end

-- The window a step shows: the tour panel sits beside its right edge and moves with it.
local function StepFrame(s)
  if s.frame == "row" then return holder and holder:IsShown() and holder or nil end
  if s.frame == "settings" then
    for _, f in ipairs({ SettingsPanel, InterfaceOptionsFrame }) do if f and f:IsShown() then return f end end
  end
end

local function Place(s)
  local f = StepFrame(s)
  panel:ClearAllPoints()
  if f then panel:SetPoint("TOPLEFT", f, "TOPRIGHT", 8, 0) else panel:SetPoint("TOP", UIParent, "TOP", 0, -120) end
end

local function Show(i)
  step = i
  local s = STEPS[i]
  GameTooltip:Hide()
  s.run()
  local lines = LinesOf(s)
  if panel then
    panel.TitleText:SetText("Vendor tour" .. Marker())
    panel.count:SetText(("%d/%d"):format(i, #STEPS))
    panel.step:SetText(s.title)
    panel.body:SetText(table.concat(lines, "\n\n"))
    panel:SetHeight(math.max(140, (panel.body:GetStringHeight() or 0) + 104))
    panel.back:SetEnabled(i > 1)
    panel.next:SetText(i == #STEPS and "Finish" or "Next")
    Place(s)
    if SA.demoShots then panel:Hide() else panel:Show() end
  end
  I.Print("|cffffd200Tour %d/%d: %s|r", i, #STEPS, s.title)
  for _, line in ipairs(lines) do print("  " .. line) end
end
Demo.Show = Show

local function MakePanel()
  panel = CreateFrame("Frame", "StandingOrdersVendorTour", UIParent, "BasicFrameTemplateWithInset")
  panel:SetSize(330, 160)
  panel:SetPoint("TOP", UIParent, "TOP", 0, -120)
  panel:SetFrameStrata("DIALOG")
  panel:SetClampedToScreen(true)
  panel:SetMovable(true)
  panel:EnableMouse(true)
  panel:RegisterForDrag("LeftButton") -- drag it anywhere; the next step puts it beside its window again
  panel:SetScript("OnDragStart", panel.StartMoving)
  panel:SetScript("OnDragStop", panel.StopMovingOrSizing)
  local close = rawget(panel, "CloseButton") -- the template's X ends the tour too
  if type(close) == "table" then close:SetScript("OnClick", function() Demo.Stop() end) end
  panel.step = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
  panel.step:SetPoint("TOPLEFT", 14, -32)
  panel.count = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  panel.count:SetPoint("TOPRIGHT", -14, -33)
  panel.body = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
  panel.body:SetPoint("TOPLEFT", 14, -52)
  panel.body:SetWidth(302)
  panel.body:SetJustifyH("LEFT")
  local function B(label, x, fn)
    local b = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    b:SetSize(96, 22)
    b:SetPoint("BOTTOM", x, 12)
    b:SetText(label)
    b:SetScript("OnClick", fn)
    return b
  end
  panel.back = B("Back", -102, function() Demo.Back() end)
  panel.next = B("Next", 0, function() Demo.Next() end)
  panel["end"] = B("End tour", 102, function() Demo.Stop() end)
end

function Demo.Tour(key)
  local at = 1
  for i, s in ipairs(STEPS) do if s.key == key then at = i end end
  if not Demo.Start() then return end
  if not panel then MakePanel() end
  Show(at)
end
function Demo.Next()
  if not SA.demo then return I.Print("No tour running: /sov demo starts it.") end
  if step >= #STEPS then return Demo.Stop() end
  Show(step + 1)
end
function Demo.Back()
  if not SA.demo then return I.Print("No tour running: /sov demo starts it.") end
  Show(math.max(1, step - 1))
end
function Demo.Step() return step end

function Demo.Command(rest)
  local word = (rest or ""):lower():match("^(%S*)")
  if word == "" then return Demo.Tour(STEPS[step] and STEPS[step].key or nil) end
  if word == "next" then return Demo.Next() end
  if word == "back" then return Demo.Back() end
  if word == "off" or word == "end" or word == "stop" then
    if not SA.demo then return I.Print("The demo isn't running.") end
    return Demo.Stop()
  end
  if word == "shots" then
    if SA.DemoShots then return SA.DemoShots() end
    return I.Print("Screenshot mode is only in development builds.")
  end
  if word == "list" then
    local keys = {}
    for _, s in ipairs(STEPS) do keys[#keys + 1] = s.key end
    return I.Print("Tour steps: %s. /sov demo <name> jumps to one.", table.concat(keys, ", "))
  end
  for _, s in ipairs(STEPS) do if s.key == word then return Demo.Tour(word) end end
  I.Print("No demo step '%s': /sov demo list names them.", word)
end
