# Release testing checklist

Run through this before each CurseForge release. To check items off, open a GitHub issue with this list as its body: GitHub makes the boxes clickable and remembers them.

Before you start: `/reload`, `/sellall debug`, and keep BugSack open.

## 1. Fresh install
- [ ] The intro window appears a few seconds after the first login; "Got it" closes it and it doesn't come back
- [ ] Esc closes the intro without acknowledging it, so it shows again next login
- [ ] `/sellall intro` reopens it
- [ ] Delete `WTF\Account\<account>\SavedVariables\SellAll.lua`, log in: no Lua errors
- [ ] `/sellall list` says nothing is marked
- [ ] `/sellall status` shows every guard on
- [ ] Mark an item, log in a second character: the mark is there too (levels are account wide)
- [ ] `/reload` a few times: no errors at login or when the bags first open

## 2. Disenchant guard
- [ ] With Disenchant targeting up, Confirm/Locked bag slots turn red; hovering one shows the tooltip plus a "blocked" line
- [ ] `/sellall log` shows "targeting started: destructive" and "blocker caught click" lines
- [ ] Disenchant from an action bar button, then click a Locked item: targeting cancels, error shown, item kept
- [ ] Same with a `/cast Disenchant` macro
- [ ] Same with Disenchant cast from the spellbook
- [ ] Disenchanting a Normal item still works
- [ ] An enchant from the profession window can still go on a Locked item
- [ ] An oil or scroll can still be applied to a Locked item

## 3. Selling
- [ ] **Sell All** with full bags sells everything except Confirm/Locked items
- [ ] The chat summary shows the right gold amount
- [ ] Closing the vendor mid-run stops selling, and nothing gets used or equipped
- [ ] Junk items auto-sell when a vendor opens
- [ ] `/sellall auto` turns Junk auto-sell off, and on again
- [ ] `/sellall junk` sells only Junk items
- [ ] Items with no vendor price (hearthstone, quest items) are skipped quietly
- [ ] A Locked item sold by right-click is bought straight back
- [ ] A Locked item dragged onto the vendor is bought straight back
- [ ] Buyback only ever buys back the Locked item, never a neighbouring buyback slot
- [ ] With ForeverPlus / Leatrix junk-selling on, a Locked gray item is bought back
- [ ] Sell All skips items VendorFlip is holding
- [ ] `/vf auto sellall on` runs Sell All at a vendor

## 4. Other guards
- [ ] Destroy: dragging a Locked item out of the bags closes the delete popup, item kept
- [ ] Trade: a Locked item put into a trade pops back out, Normal items stay
- [ ] Mail: a Locked attachment is removed, Normal attachments stay
- [ ] Alt+Left-click steps an item through Junk, Normal, Confirm, Locked
- [ ] Alt+Right-click steps it back down
- [ ] At a vendor, Alt+Right-click changes the level without selling the item
- [ ] Icons and tooltip lines show in the combined bag
- [ ] Icons and tooltip lines show in separate bags
- [ ] Icons and tooltip lines show in bank bags

## 5. Edge cases
- [ ] In combat: opening bags and Alt+Click give no "action blocked" errors
- [ ] In combat: potions can still be used from the bags
- [ ] With ArkInventory: `/sellall status` shows the warning
- [ ] With ArkInventory: vendor, destroy, trade and mail guards still work
- [ ] After a selling session, opening the bank, the auction house and talents shows no "AddOn has been blocked" messages

## 6. Release
- [ ] PR #3 (disenchant guard) merged
- [ ] `powershell -File ./package.ps1` builds `dist\SellAll-<version>.zip`
- [ ] The zip unpacks to a single `SellAll\` folder, and that install loads in game
- [ ] CurseForge project created; its ID added to the `.toc` as `## X-Curse-Project-ID:`
- [ ] Release tagged on `main` (for example `v1.0.0`) and pushed
- [ ] Zip uploaded to CurseForge with the `CHANGELOG.md` entry as the release notes
