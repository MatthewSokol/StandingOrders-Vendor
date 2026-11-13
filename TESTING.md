# Release testing checklist

Run this for each release, as described in [RELEASING.md](RELEASING.md). Open it as a GitHub issue (or a checklist page), and fill in the build under test first. Item protection (disenchant, destroy, trade, mail, buyback, Alt+Click) is tested in Faves' own checklist.

Each row says who does it (dev-routine's checklist rows):
- **`auto executed · <trigger>`**: Claude runs the row unasked as soon as the trigger is met, and ticks it when it succeeds.
- **`auto validated`**: a check proves the row: the test journal (the step id is in the row), the gate, or a script. Your checkbox is disabled; Claude ticks it when the proof passes. If the proof fails or can't run, you can **Override** it with a note. The row then ships as a known issue in the release notes. Only you override, never Claude.
- **Both tags**: Claude runs it and it proves itself, like the gate.
- **No tag**: you do it and tick it, because it needs your eyes in game.

**Problems:** note a problem on any row (a Problem note on a checklist page, or a comment on the issue). Each one is a failed test, and Claude triages it as soon as you end a pass or ask:
- **Blocks the release (the default):** Claude adds a **Fix** row under the step (find the cause with wow-mod-debug, fix it on a branch, merge it as a new candidate, restamp the build) and **Re-test** rows for you: that step, the smoke rows, and every row the fix touches, unticked. The problem clears only when the re-test passes.
- **Deferred (only on your word):** it goes into `BACKLOG.md` or a GitHub issue with your note, and into the release notes as a known issue.
- **The row was wrong:** Claude fixes the row's text, and you re-check that row only.

The gate needs zero open problems.

```
Build under test: <commit> (<git describe>), stamped <date>        Open problems: 0
```

`wow-env` below means `node ~/.claude/skills/wow-mod-dev/scripts/wow-env.js`. The game must be fully closed for every wow-env command.

## Stage 1: automated
- [ ] `pipeline.js prep <version>` passed in a clean checkout: check, test (smoke tests and gate tests), package and verifyPackage `auto executed · when you say you're ready` `auto validated`
- [ ] `node tools/check-all.js --release` is GREEN (the CurseForge ID is in the `.toc`) `auto executed · after prep` `auto validated`
- [ ] Mechanic, if set up: `mech addon.validate SellAll` and `mech addon.lint SellAll` are clean `auto executed · after prep` `auto validated`

## Stage 2: `_forever_` smoke
- [ ] `wow-env snapshot pre-smoke --client forever` `auto executed · game closed`
- [ ] Clean install: `wow-env profile clean --addon SellAll`, then install and restart the game fully. Log in with no Lua errors, and autopilot is Sell Junk (`smoke-login`, `smoke-selftest`) `auto validated`
- [ ] Without dev addons: `wow-env profile disable !Mechanic Mechanic`, then `/reload`. No errors, and nothing mentions Mechanic `auto validated`
- [ ] With no other addons: `wow-env profile only SellAll !BugGrabber BugSack`, then `/reload`. SellAll works alone, warns that nothing is protected, and `/sellall test` passes with a note (`smoke-selftest`) `auto validated`
- [ ] Upgrade from the last release (from 1.0.1 on): `wow-env restore`, then `wow-env profile upgrade --addon SellAll --from v<last>`. Your settings are kept `auto validated`
- [ ] An old SellAll test build's levels move to Faves once ("Moved N item levels", `upgrade-migrate`) `auto validated`
- [ ] `wow-env restore --client forever` `auto executed · after you say the pass is done`

## Stage 2: `_forever_` acceptance
Start with `/sellall debug` on, and keep BugSack (or Mechanic's `/mech errors`) open.

**Buttons**
- [ ] Three buttons under the vendor window: Sell All, Up to <quality> with an arrow, and Junk. They don't overlap the Merchant/Buyback tabs
- [ ] The arrow (or right-clicking Up to) opens a quality menu, Poor to Epic, each name in its color
- [ ] Up to Common sells grays, whites and Junk, keeps greens and better, and keeps white crafting materials (Linen Cloth, Peacebloom, Copper Ore) but sells white gear (`acc-sell-upto`) `auto validated`
- [ ] With "Include white crafting materials" ticked, Up to Common sells them too
- [ ] A white crafting material marked Junk in Faves still sells, and Faves Mail items are never sold or auto-marked
- [ ] The picked quality is remembered after `/reload`, and `/sellall upto uncommon` updates the button
- [ ] **Sell All** sells everything except Confirm/Locked/Always on me items and VendorFlip's held items, and the chat summary shows the right gold (`acc-sell-all`) `auto validated`
- [ ] **Junk** sells only Junk items (`acc-sell-junk`) `auto validated`

**Settings and autopilot**
- [ ] Esc > Options > AddOns > SellAll opens the panel, and so does `/sellall config` (`acc-settings`) `auto validated`
- [ ] Each "when a vendor opens" choice works: Sell Junk (`acc-autopilot-junk`), Sell up to (`acc-autopilot-quality`), Sell All (`acc-autopilot-all`) `auto validated`
- [ ] "Do nothing" leaves your bags alone at a vendor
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
- [ ] `wow-env watch -- node tools/release-check.js` is GREEN: installed copy matches, journal steps ok, no SellAll Lua errors `auto executed · when the game exits` `auto validated`
- [ ] No step is still flagged as a Problem `auto validated`

## Stage 3: deploy
- [ ] Faves is released first (or at the same time), so the link in SellAll's warning works
- [ ] CurseForge project created, its ID in the `.toc` (`## X-Curse-Project-ID`), and Faves listed as an **Optional Dependency**
- [ ] Screenshots of the main features are in `docs/screenshots/` and the README, with every name blurred or made up. Claude checks each image `auto executed · before the tag`
- [ ] No character, realm, guild or player names in the repo, its history or PR text (masked name scan against the WTF folders) `auto executed · before the tag` `auto validated`
- [ ] Release tag `v<version>` on the candidate's commit (`pipeline.js released <version>`, a lightweight tag), pushed by name `auto executed · after your go-ahead`
- [ ] `package.ps1` builds the zip from the tag, and `tools/verify-zip.ps1` passes `auto executed · after the tag` `auto validated`
- [ ] `wow-env profile zip dist\SellAll-<version>.zip`: log in once, and the self-tests pass (`smoke-selftest`) `auto validated`
- [ ] `wow-env restore` `auto executed · after the zip test`
- [ ] Zip uploaded to CurseForge (Release, WoW Forever), with the release notes from prep and any known issues
