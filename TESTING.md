# Release testing checklist

Run this for each release, as described in [RELEASING.md](RELEASING.md). Open it as a GitHub issue to tick boxes off, and fill in the build under test first. Item protection (disenchant, destroy, trade, mail, buyback, Alt+Click) is tested in Faves' own checklist.

The tag on each row says who ticks it:
- `[Claude]`: Claude runs it.
- `[journal]`: SellAll's test journal proves it, and Claude ticks it after reading the saved files (the step id is in the row).
- `[gate]`: `tools/release-check.js` proves it.
- No tag: it needs your eyes, so you tick it.

A fix restamps the build. It unticks stage 1, the smoke rows and every row the fix touches, and the run starts again from stage 1.

```
Build under test: <commit> (<git describe>), stamped <date>
```

`wow-env` below means `node ~/.claude/skills/wow-mod-dev/scripts/wow-env.js`. The game must be fully closed for every wow-env command.

## Stage 1: automated
- [ ] `pipeline.js prep <version>` passed in a clean checkout: check, test (smoke tests and gate tests), package and verifyPackage `[Claude]`
- [ ] `node tools/check-all.js --release` is GREEN (the CurseForge ID is in the `.toc`) `[Claude]`
- [ ] Mechanic, if set up: `mech addon.validate SellAll` and `mech addon.lint SellAll` are clean `[Claude]`

## Stage 2: `_forever_` smoke
- [ ] `wow-env snapshot pre-smoke --client forever` `[Claude]`
- [ ] Clean install: `wow-env profile clean --addon SellAll`, then install and restart the game fully. Log in with no Lua errors, and autopilot is Sell Junk (`smoke-login`, `smoke-selftest`) `[journal]`
- [ ] Without dev addons: `wow-env profile disable !Mechanic Mechanic`, then `/reload`. No errors, and nothing mentions Mechanic `[gate]`
- [ ] Without Faves (disable it on the AddOns screen): SellAll loads, warns at login that nothing is protected, and `/sellall test` passes with a note `[journal]`
- [ ] Upgrade from the last release (from 1.0.1 on): `wow-env restore`, then `wow-env profile upgrade --addon SellAll --from v<last>`. Your settings are kept `[journal]`
- [ ] An old SellAll test build's levels move to Faves once ("Moved N item levels", `upgrade-migrate`) `[journal]`
- [ ] `wow-env restore --client forever` `[Claude]`

## Stage 2: `_forever_` acceptance
Start with `/sellall debug` on, and keep BugSack (or Mechanic's `/mech errors`) open.

**Buttons**
- [ ] Three buttons under the vendor window: Sell All, Up to <quality> with an arrow, and Junk. They don't overlap the Merchant/Buyback tabs
- [ ] The arrow (or right-clicking Up to) opens a quality menu, Poor to Epic, each name in its color
- [ ] Up to Common sells grays, whites and Junk, keeps greens and better, and keeps white crafting materials (Linen Cloth, Peacebloom, Copper Ore) but sells white gear (`acc-sell-upto`) `[journal]`
- [ ] With "Include white crafting materials" ticked, Up to Common sells them too
- [ ] A white crafting material marked Junk in Faves still sells, and Faves Mail items are never sold or auto-marked
- [ ] The picked quality is remembered after `/reload`, and `/sellall upto uncommon` updates the button
- [ ] **Sell All** sells everything except Confirm/Locked/Always on me items and VendorFlip's held items, and the chat summary shows the right gold (`acc-sell-all`) `[journal]`
- [ ] **Junk** sells only Junk items (`acc-sell-junk`) `[journal]`

**Settings and autopilot**
- [ ] Esc > Options > AddOns > SellAll opens the panel, and so does `/sellall config` (`acc-settings`) `[journal]`
- [ ] Each "when a vendor opens" choice works: do nothing, Sell Junk (`acc-autopilot-junk`), Sell up to (`acc-autopilot-quality`), Sell All (`acc-autopilot-all`) `[journal]`
- [ ] `/sellall auto quality` changes it and the panel shows the change. `/sellall auto off` stops it, and `/sellall auto junk` turns it back on
- [ ] Auto-mark (when Faves doesn't do it): on, Poor. Gray items become Junk and chat lists them once. An item you raise back to Normal isn't re-marked
- [ ] With Faves' own auto-marking, the panel shows "Open Faves settings" instead
- [ ] The Faves section's "all my characters / this character only" switch matches `/faves scope`

**Safety**
- [ ] Closing the vendor mid-run stops selling, and nothing gets used or equipped
- [ ] Items with no vendor price (hearthstone, quest items) are skipped quietly
- [ ] `/vf auto sellall on` runs Sell All at a vendor. VendorFlip still won't disenchant Locked items
- [ ] After selling, opening the bank, the auction house and talents shows no "AddOn has been blocked"
- [ ] `/sellall help` shows `[poor|common|uncommon|rare|epic]` in full

**Mechanic (optional)**
- [ ] `/mech tests` lists SellAll (Filters, Commands, Environment), and **Run All** passes with no error
- [ ] With `/sellall debug` on, opening a vendor shows SellAll lines in `/mech console`

**Gate**
- [ ] `wow-env watch -- node tools/release-check.js` is GREEN after you exit the game: installed copy matches, journal steps ok, no SellAll Lua errors `[Claude]`

## Stage 3: deploy
- [ ] Faves is released first (or at the same time), so the link in SellAll's warning works
- [ ] CurseForge project created, its ID in the `.toc` (`## X-Curse-Project-ID`), and Faves listed as an **Optional Dependency**
- [ ] Screenshots of the main features are in `docs/screenshots/` and the README, with every name blurred or made up `[Claude]` (checks each image)
- [ ] No character, realm, guild or player names in the repo, its history or the addon page `[Claude]`
- [ ] Release tag `v<version>` on the candidate's commit (`pipeline.js released <version>`, a lightweight tag), pushed by name after your go-ahead
- [ ] `package.ps1` builds the zip from the tag, and `tools/verify-zip.ps1` passes `[Claude]`
- [ ] `wow-env profile zip dist\SellAll-<version>.zip`: log in once, and the self-tests pass (`smoke-selftest`) `[journal]`
- [ ] `wow-env restore` `[Claude]`
- [ ] Zip uploaded to CurseForge (Release, WoW Forever) with the release notes from prep
