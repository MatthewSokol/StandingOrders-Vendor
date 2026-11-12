# Release testing checklist

Run through this before each CurseForge release. To check items off, open a GitHub issue with this list as its body: GitHub makes the boxes clickable and remembers them.

Item protection (Disenchant, destroy, trade, mail, buyback, Alt+Click) is tested in Faves' own checklist.

Before you start: `/reload`, `/sellall debug`, and keep BugSack open.

## 1. Install
- [ ] With Faves disabled, SellAll still loads with no Lua errors, and warns in chat at login that nothing is protected
- [ ] Without Faves: the Sell All button tooltip says nothing is protected, `/sellall status` shows "none", Junk auto-sell sells only gray items, and `/sellall lock <item>` suggests getting Faves
- [ ] Without Faves: items marked in an older SellAll build are still skipped by Sell All
- [ ] With both enabled, `/reload` a few times: no errors at login or at a vendor
- [ ] Delete `WTF\Account\<account>\SavedVariables\SellAll.lua`, log in: no Lua errors, auto-sell Junk is on
- [ ] Items marked in an older SellAll build show the same levels in Faves, and the "Moved N item levels" message shows once only
- [ ] `/sellall lock <item>`, `/sellall list` and `/sellall intro` are passed on to Faves

## 2. Buttons
- [ ] Three buttons under the vendor window: Sell All, Up to <quality> with an arrow, Junk; they don't overlap the Merchant/Buyback tabs
- [ ] The arrow (and right-clicking Up to) opens a quality menu, Poor to Epic, each name in its color
- [ ] Up to Common sells grays and whites plus Junk, and keeps greens and better
- [ ] Up to Common keeps white crafting materials (Linen Cloth, Peacebloom, Copper Ore) but sells white gear and weapons
- [ ] With "Include white crafting materials" ticked, Up to Common sells them too
- [ ] A white crafting material marked Junk in Faves still sells
- [ ] Faves Mail items are never sold by Sell All, Up to or Junk, and never auto-marked Junk
- [ ] The picked quality is remembered after /reload
- [ ] `/sellall upto uncommon` sells up to green and updates the button

## 3. Settings and autopilot
- [ ] Esc > Options > AddOns > SellAll opens the panel; `/sellall config` too
- [ ] Default on a fresh install: Sell Junk when a vendor opens, auto-mark off
- [ ] Each "when a vendor opens" choice works: do nothing, Sell Junk, Sell up to (uses the panel's quality), Sell All
- [ ] `/sellall auto quality` changes it and the panel shows the change
- [ ] Auto-mark on, Poor: gray items in your bags become Junk, chat lists them once
- [ ] Raise an auto-marked item back to Normal: it isn't re-marked when you loot another
- [ ] Auto-mark skips items with no vendor price, already-marked items, and VendorFlip's held items
- [ ] Without Faves the auto-mark box is disabled with a note, and the Faves section suggests installing it
- [ ] The Faves section's "all my characters / this character only" switch matches `/faves scope`

## 4. Selling
- [ ] **Sell All** with full bags sells everything except Confirm/Locked items
- [ ] The chat summary shows the right gold amount
- [ ] Closing the vendor mid-run stops selling, and nothing gets used or equipped
- [ ] Junk items auto-sell when a vendor opens
- [ ] `/sellall auto` turns Junk auto-sell off, and on again
- [ ] `/sellall junk` sells only Junk items
- [ ] Items with no vendor price (hearthstone, quest items) are skipped quietly
- [ ] Sell All skips items VendorFlip is holding
- [ ] `/vf auto sellall on` runs Sell All at a vendor
- [ ] VendorFlip still refuses to disenchant Locked items (it asks SellAll, which asks Faves)
- [ ] After a selling session, opening the bank, the auction house and talents shows no "AddOn has been blocked" messages

## 5. Release
- [ ] Faves is released on CurseForge first (or at the same time), so the warning's link works
- [ ] CurseForge project created; its ID added to the `.toc` as `## X-Curse-Project-ID:`
- [ ] Faves added as an **Optional Dependency** on the SellAll CurseForge project
- [ ] Candidate picked (dev-routine `pipeline.js candidates`; default the newest) and release prep passed. Its `## [<version>]` entry is already in `CHANGELOG.md`.
- [ ] Release tag `v<version>` made on the candidate's commit on `main` (`pipeline.js released <version>`, a lightweight tag) and pushed by name (`git push origin v<version>`), after your go-ahead
- [ ] `powershell -File ./package.ps1` builds `dist\SellAll-<version>.zip` from the tag
- [ ] The zip unpacks to a single `SellAll\` folder, its .toc shows the version, and that install loads in game
- [ ] Zip uploaded to CurseForge with the entries of every candidate since the last release as the release notes
