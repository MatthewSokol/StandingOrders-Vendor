-- Screenshot mode for the demo, development builds only: the TOC loads this file inside a
-- #@do-not-package@ block, package.ps1 and the packager leave it out, and tools/verify-zip.ps1 fails a zip
-- that has it. /sov demo shots hides the DEMO markers and the tour panel for listing screenshots
-- (/sov demo next still steps through). Players never see a demo without its marker.

local SA = _G.StandingOrdersVendor
local I = SA.internal

function SA.DemoShots()
  if not SA.demo then return I.Print("Start the demo first (/sov demo), then /sov demo shots.") end
  SA.demoShots = not SA.demoShots
  SA.Demo.Show(SA.Demo.Step()) -- redraws the step without its markers (or with them back)
  I.RefreshPanel()
  I.Print("Screenshot mode %s: the DEMO markers and tour panel are %s. Hide names before sharing a screenshot.",
    SA.demoShots and "on" or "off", SA.demoShots and "hidden" or "back")
end
