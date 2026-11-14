-- Optional Mechanic integration. Mechanic (github.com/Falkicon/Mechanic) is an addon developer's tool
-- that most players won't have. When it's installed, SellAll shows up in its Tests tab (the same
-- self-tests as /sov test) and its debug lines go to Mechanic's console. Without it this file
-- does nothing.

local ADDON = ...
local SA = _G.StandingOrdersVendor

local function MechanicLib()
  local LibStub = _G.LibStub
  return LibStub and LibStub("MechanicLib-1.0", true)
end

local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN")
f:SetScript("OnEvent", function(self)
  self:UnregisterEvent("PLAYER_LOGIN")
  local ML = MechanicLib()
  if not ML then return end

  local GetMetadata = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
  ML:Register(ADDON, {
    version = GetMetadata and GetMetadata(ADDON, "Version") or "?",
    getDebugBuffer = function() return SA.debugBuffer end,
    clearDebugBuffer = function()
      for i = #SA.debugBuffer, 1, -1 do SA.debugBuffer[i] = nil end
    end,
    tests = SA.tests,
  })

  local category = ML.Categories and ML.Categories.CORE
  SA.OnDebug = function(msg) ML:Log(ADDON, msg, category) end
  SA.OnDebug("Registered with Mechanic")
end)
