# Release testing checklist

Run through this before each CurseForge release. To check items off, open a GitHub issue with this list as its body: GitHub makes the boxes clickable and remembers them.

Item protection (Disenchant, destroy, trade, mail, buyback, Alt+Click) is tested in Keepsake's own checklist.

Before you start: `/reload`, `/sellall debug`, and keep BugSack open.

## 1. Install
- [ ] With Keepsake disabled, SellAll doesn't load (the AddOns list says it's missing a dependency) and there are no Lua errors
- [ ] With both enabled, `/reload` a few times: no errors at login or at a vendor
- [ ] Delete `WTF\Account\<account>\SavedVariables\SellAll.lua`, log in: no Lua errors, auto-sell Junk is on
- [ ] Items marked in an older SellAll build show the same levels in Keepsake, and the "Moved N item levels" message shows once only
- [ ] `/sellall lock <item>`, `/sellall list` and `/sellall intro` are passed on to Keepsake

## 2. Selling
- [ ] **Sell All** with full bags sells everything except Confirm/Locked items
- [ ] The chat summary shows the right gold amount
- [ ] Closing the vendor mid-run stops selling, and nothing gets used or equipped
- [ ] Junk items auto-sell when a vendor opens
- [ ] `/sellall auto` turns Junk auto-sell off, and on again
- [ ] `/sellall junk` sells only Junk items
- [ ] Items with no vendor price (hearthstone, quest items) are skipped quietly
- [ ] Sell All skips items VendorFlip is holding
- [ ] `/vf auto sellall on` runs Sell All at a vendor
- [ ] VendorFlip still refuses to disenchant Locked items (it asks SellAll, which asks Keepsake)
- [ ] After a selling session, opening the bank, the auction house and talents shows no "AddOn has been blocked" messages

## 3. Release
- [ ] Keepsake is released on CurseForge first (or at the same time)
- [ ] `powershell -File ./package.ps1` builds `dist\SellAll-<version>.zip`
- [ ] The zip unpacks to a single `SellAll\` folder, and that install loads in game
- [ ] CurseForge project created; its ID added to the `.toc` as `## X-Curse-Project-ID:`
- [ ] Keepsake added as a **Required Dependency** on the SellAll CurseForge project, so the app installs it too
- [ ] Release tagged on `main` (for example `v1.0.0`) and pushed
- [ ] Zip uploaded to CurseForge with the `CHANGELOG.md` entry as the release notes
