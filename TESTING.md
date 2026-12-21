# Release testing checklist

This is the standing checklist for the next release, as described in [RELEASING.md](RELEASING.md). It fills as work happens: when a unit of work starts, its rows go in as their own group under acceptance (`2.2.n <title> (#issue)`), and the group header gets the candidate version once it merges. Setup, smoke, the gate and deploy are standing rows. After a release ships, the released groups go and the standing rows are unticked. Open it as a GitHub issue (or a checklist page), and fill in the build under test first. Item protection (disenchant, destroy, trade, mail, buyback, Alt+Click) is tested in Custodian's own checklist.

**Tiers** (wow-mod-dev "Beta, then promote"; Mod Todo reads the tag at the end of each row):
- **[beta]:** about five rows, the bar for shipping a candidate as a CurseForge Beta: clean install, upgrade from the last release, one quick test of the core feature (selling), one of the new feature, and screenshots when the change shows in them. No beta row needs another player.
- **[release]:** three to eight rows, the bar for promoting that Beta to Release (your go-ahead): the new features' main rows, plus upgrade rows when a major version changes saved data. With no open problem and a few days in Beta without a new bug, that's the bar.
- **[backlog]:** everything else, including the steps Claude runs itself (prep, the gate, the zip) and rows that can't be tested yet. It never blocks: a failure becomes a fix and the next Beta.
- Feature ideas aren't test rows: they live in [BACKLOG.md](BACKLOG.md).

Every row starts with an outline id (`1.2`, `2.1.3`), so you can say "2.1.3 is in trouble". Ids only need to hold for the pass under way. If another client gets a pass, its rows get a letter in front (`A.2.1.3`, `B.2.1.3`). The journal step ids in backticks (`acc-sell-all`) are separate: they name what the game recorded.

Every section collapses: click its header. A closed header still shows its id, title, done count (`7 / 12`) and any open problems. Finished sections start closed and the rest start open. A section with an open problem, or with the row Claude is waiting on, stays open. When Claude updates the checklist, it refreshes the counts and which sections are open.

Each row also says who does it (dev-routine's checklist rows):
- **`auto executed · <trigger>`**: Claude runs the row unasked as soon as the trigger is met, and ticks it when it succeeds.
- **`auto validated`**: a check proves the row: the test journal (the step id is in the row), the gate, or a script. Your checkbox is disabled; Claude ticks it when the proof passes. If the proof fails or can't run, you can **Override** it with a note. The row then ships as a known issue in the release notes. Only you override, never Claude.
- **Both tags**: Claude runs it and it proves itself, like the gate.
- **No tag**: you do it and tick it, because it needs your eyes in game.

**Problems:** note a problem on any row (a Problem note on a checklist page, or a comment on the issue). Each one is a failed test, and Claude triages it as soon as you end a pass or ask:
- **Blocks the release (the default):** Claude adds a **Fix** row under the step (`2.1.3.fix`: find the cause with wow-mod-debug, fix it on a branch, merge it as a new candidate, restamp the build) and **Re-test** rows for you (`2.1.3.retest`: that step, the smoke rows, and every row the fix touches, unticked). The problem clears only when the re-test passes.
- **Deferred (only on your word):** it goes into `BACKLOG.md` or a GitHub issue with your note, and into the release notes as a known issue.
- **The row was wrong:** Claude fixes the row's text, and you re-check that row only.

The gate needs zero open problems.

```
Build under test: d913737 (candidate 0.1.1), stamped 2026-11-30        Open problems: 0
Waiting since the last release (none yet): 19 changes, 70 rows
```

`wow-env` below means `node ~/.claude/skills/wow-mod-dev/scripts/wow-env.js`. The game must be fully closed for every wow-env command.

<details open><summary><strong>1 Stage 1: automated</strong> · 0 / 3</summary>

- [ ] 1.1 `pipeline.js prep <version>` passed in a clean checkout: check, test (smoke tests and gate tests), package and verifyPackage `auto executed · when you say you're ready` `auto validated` [backlog] [P3]
- [ ] 1.2 `node tools/check-all.js --release` is GREEN (the CurseForge ID is in the `.toc`) `auto executed · after prep` `auto validated` [backlog] [P3]
- [ ] 1.3 Mechanic, if set up: `mech addon.validate StandingOrders_Vendor` and `mech addon.lint StandingOrders_Vendor` are clean `auto executed · after prep` `auto validated` [backlog] [P3]

</details>

<details open><summary><strong>2.1 Stage 2: <code>_forever_</code> smoke</strong> · 0 / 9</summary>

- [ ] 2.1.1 `wow-env snapshot pre-smoke --client forever` `auto executed · game closed` [backlog] [P3]
- [ ] 2.1.2 Clean install: `wow-env profile clean --addon StandingOrders_Vendor`, then install and restart the game fully. Log in with no Lua errors, and autopilot is Sell Junk (`smoke-login`, `smoke-selftest`) `auto validated` [beta] [P3]
- [ ] 2.1.3 Without dev addons: `wow-env profile disable !Mechanic Mechanic`, then `/reload`. No errors, and nothing mentions Mechanic `auto validated` [backlog] [P3]
- [ ] 2.1.4 With no other addons: `wow-env profile only StandingOrders_Vendor !BugGrabber BugSack`, then `/reload`. Vendor works alone, warns that nothing is protected, and `/sov test` passes with a note (`smoke-selftest`) `auto validated` [backlog] [P3]
- [ ] 2.1.5 Upgrade from the last release (now v0.1.0): `wow-env restore`, then `wow-env profile upgrade --addon StandingOrders_Vendor --from v<last>`. Your settings are kept `auto validated` [beta] [P3]
- [ ] 2.1.6 An old Vendor test build's levels move to Standing Orders: Custodian once ("Moved N item levels", `upgrade-migrate`) `auto validated` [backlog] [P3]
- [ ] 2.1.7 Chat logging: a fresh install starts at Off; your saved Basic or Verbose stays after updates (`/sov log` shows it); `/sov log basic` shows the automatic "Marked as Junk" lines, `/sov log off` hides the automatic "Marked as Junk" lines while sale summaries still show, and the setting sticks after `/reload` (`sm-chatlog`) `auto validated` [backlog] [P3]
- [ ] 2.1.8 Bare command and help: `/sov` alone sells (the main action, vendor open), `/sov help` and `/sov ?` list every command, and `/sov banana` prints one line pointing to `/sov help` (`sm-help`) `auto validated` [backlog] [P3]
- [ ] 2.1.9 `wow-env restore --client forever` `auto executed · after you say the pass is done` [backlog] [P3]

</details>

<details open><summary><strong>2.2 Stage 2: <code>_forever_</code> acceptance</strong> · 0 / 66</summary>

Start with `/sov log verbose`, and keep BugSack (or Mechanic's `/mech errors`) open. One group per unit of work since the last release; the gate (2.3) is standing.

<details open><summary><strong>2.2.1 Sell All and Junk at vendors (#1, #2) · 0.1.0</strong> · 0 / 6</summary>

- [ ] 2.2.1.1 **Sell All** sells everything except Confirm/Locked/Always on me items and VendorFlip's held items, and the chat summary shows the right gold (`acc-sell-all`) `auto validated` [beta] [P3]
- [ ] 2.2.1.2 **Junk** sells only Junk items (`acc-sell-junk`) `auto validated` [backlog] [P3]
- [ ] 2.2.1.3 Closing the vendor mid-run stops selling, and nothing gets used or equipped [backlog] [P3]
- [ ] 2.2.1.4 Items with no vendor price (hearthstone, quest items) are skipped quietly [backlog] [P3]
- [ ] 2.2.1.5 `/vf auto sellall on` runs Sell All at a vendor. VendorFlip still won't disenchant Locked items [backlog] [P3]
- [ ] 2.2.1.6 After selling, opening the bank, the auction house and talents shows no "AddOn has been blocked" [backlog] [P3]

</details>

<details open><summary><strong>2.2.2 Custodian split: Up to and Junk buttons, settings panel (#6) · 0.1.0</strong> · 0 / 13</summary>

- [ ] 2.2.2.1 Three buttons under the vendor window: Sell All, Up to <quality> with an arrow, and Junk. They don't overlap the Merchant/Buyback tabs [backlog] [P3]
- [ ] 2.2.2.2 The arrow (or right-clicking Up to) opens a quality menu, Poor to Epic, each name in its color [backlog] [P3]
- [ ] 2.2.2.3 Up to Common sells grays, whites and Junk, keeps greens and better, and keeps white crafting materials (Linen Cloth, Peacebloom, Copper Ore) but sells white gear (`acc-sell-upto`) `auto validated` [backlog] [P3]
- [ ] 2.2.2.4 With "Include white crafting materials" ticked, Up to Common sells them too [backlog] [P3]
- [ ] 2.2.2.5 A white crafting material marked Junk in Standing Orders still sells, and Mail-marked items are never sold or auto-marked [backlog] [P3]
- [ ] 2.2.2.6 The picked quality is remembered after `/reload`, and `/sov upto uncommon` updates the button [backlog] [P3]
- [ ] 2.2.2.7 Esc > Options > AddOns > Standing Orders: Vendor opens the panel, and so does `/sov config` (`acc-settings`) `auto validated` [backlog] [P3]
- [ ] 2.2.2.8 Each "when a vendor opens" choice works: Sell Junk (`acc-autopilot-junk`), Sell up to (`acc-autopilot-quality`), Sell All (`acc-autopilot-all`) `auto validated` [backlog] [P3]
- [ ] 2.2.2.9 "Do nothing" leaves your bags alone at a vendor [backlog] [P3]
- [ ] 2.2.2.10 `/sov auto quality` changes it and the panel shows the change. `/sov auto off` stops it, and `/sov auto junk` turns it back on [backlog] [P3]
- [ ] 2.2.2.11 Auto-mark (when Custodian doesn't do it): on, Poor. Gray items become Junk and chat lists them once. An item you raise back to Normal isn't re-marked [backlog] [P3]
- [ ] 2.2.2.12 With Custodian's own auto-marking, the panel shows "Open Standing Orders settings" instead [backlog] [P3]
- [ ] 2.2.2.13 The Standing Orders: Custodian section's "all my characters / this character only" switch matches `/soc scope` [backlog] [P3]

</details>

<details open><summary><strong>2.2.3 Optional Mechanic, self-tests and release tooling (#8, #10–#18) · 0.1.0</strong> · 0 / 3</summary>

- [ ] 2.2.3.1 `/sov help` shows `[poor|common|uncommon|rare|epic]` in full [backlog] [P4]
- [ ] 2.2.3.2 `/mech tests` lists StandingOrders_Vendor (Filters, Commands, Environment), and **Run All** passes with no error [backlog] [P4]
- [ ] 2.2.3.3 With `/sov debug` on, opening a vendor shows its lines in `/mech console` [backlog] [P4]

</details>

<details open><summary><strong>2.2.4 CurseForge listing (#19, #20) · 0.1.0</strong> · 0 / 1</summary>

- [ ] 2.2.4.1 The README reads as the CurseForge description: features, buttons table, settings, commands and support, with no private-repo links [backlog] [P4]

</details>

<details open><summary><strong>2.2.5 Rename to Standing Orders: Vendor (#21, #22) · 0.1.0</strong> · 0 / 7</summary>

- [ ] 2.2.5.1 After a full restart, the AddOn List shows **Standing Orders: Vendor** with the summary as its tooltip, and chat lines start with "Standing Orders: Vendor:" [backlog] [P4]
- [ ] 2.2.5.2 `/sov help` lists the `/sov` commands, and `/sellall` no longer does anything [backlog] [P4]
- [ ] 2.2.5.3 Esc > Options > AddOns lists **Standing Orders: Vendor**, and its protection section is titled "Standing Orders: Custodian" [backlog] [P4]
- [ ] 2.2.5.4 Without Custodian: the login warning, the Sell All tooltip and `/sov status` say Standing Orders: Custodian isn't installed, with the Custodian link (curseforge.com/projects/1806484) [backlog] [P4]
- [ ] 2.2.5.5 With Custodian: the Sell All tooltip says "Skips items you protect with Standing Orders", and `/sov status` shows "Standing Orders: Custodian (/soc status)" [backlog] [P4]
- [ ] 2.2.5.6 Your settings from before the rename are kept (quality picked, when a vendor opens) [backlog] [P4]
- [ ] 2.2.5.7 The AddOn List has one Standing Orders: Vendor (folder StandingOrders_Vendor; the old SellAll folder is gone), and VendorFlip's `/vf auto sellall on` still runs Sell All [backlog] [P4]

</details>

<details open><summary><strong>2.2.6 Logo and in-game icon (#25, #26, #28, #29) · 0.1.0</strong> · 0 / 5</summary>

- [ ] 2.2.6.1 After a full restart, the AddOn List shows the pot-and-coin icon next to Standing Orders: Vendor [backlog] [P4]
- [ ] 2.2.6.2 The README on GitHub shows the logo at the top right [backlog] [P4]
- [ ] 2.2.6.3 Esc > Options > AddOns > Standing Orders: Vendor shows the icon left of the title, and the "When a vendor opens" header sits under it, not overlapping [backlog] [P4]
- [ ] 2.2.6.4 Chat messages (`/sov status`) start with the small icon, then "Standing Orders: Vendor:" [backlog] [P4]
- [ ] 2.2.6.5 Hovering Sell All, Up to or Junk at a vendor: the tooltip's last line has the icon and "Standing Orders: Vendor. Settings: /sov config" [backlog] [P4]

</details>

<details open><summary><strong>2.2.7 CurseForge project ID (#31) · 0.1.0</strong> · 0 / 1</summary>

- [ ] 2.2.7.1 `node tools/check-all.js --release` finds `## X-Curse-Project-ID: 1806465` and is GREEN `auto executed · after prep` `auto validated` [backlog] [P4]

</details>

<details open><summary><strong>2.2.8 Follow the Custodian rename (#33) · 0.1.0</strong> · 0 / 3</summary>

- [ ] 2.2.8.1 With Custodian installed, `/sov list` shows Custodian's marked items (forwarded to `/soc`) [backlog] [P4]
- [ ] 2.2.8.2 With Custodian's own auto-marking, the settings panel's "Open Standing Orders settings" button opens Custodian's settings [backlog] [P4]
- [ ] 2.2.8.3 `/sov status` shows "item protection: Standing Orders: Custodian (/soc status)" [backlog] [P4]

</details>

<details open><summary><strong>2.2.9 More ways: Mark Junk now and keybindings (#34) · 0.1.0</strong> · 0 / 8</summary>

- [ ] 2.2.9.1 In the settings, with automatic marking off and Custodian's own auto-marking off: **Mark Junk now** marks unmarked grays Junk and chat lists them [backlog] [P3]
- [ ] 2.2.9.2 `/sov mark` does the same; run again, it says "Nothing to mark" [backlog] [P3]
- [ ] 2.2.9.3 `/sov mark <item link>` still goes to Custodian and marks that item [backlog] [P3]
- [ ] 2.2.9.4 Esc > Key Bindings > AddOns > Standing Orders: Vendor lists Sell Junk (vendor open), Sell up to (vendor open) and Sell All (vendor open) [backlog] [P3]
- [ ] 2.2.9.5 At a vendor, the Sell Junk key sells only Junk [backlog] [P3]
- [ ] 2.2.9.6 At a vendor, the Sell up to key sells the picked quality and lower [backlog] [P3]
- [ ] 2.2.9.7 At a vendor, the Sell All key sells everything not protected [backlog] [P3]
- [ ] 2.2.9.8 With no vendor open, any of the keys says "Talk to a vendor first" and sells nothing [backlog] [P3]

</details>

<details open><summary><strong>2.2.10 Chat logging levels (#35) · 0.1.0</strong> · 0 / 4</summary>

- [ ] 2.2.10.1 `/sov log verbose`, `/sov log basic` and `/sov log off` change the level, and `/sov log` alone prints it [backlog] [P3]
- [ ] 2.2.10.2 The settings' Chat logging dropdown offers Off, Basic and (on a dev build) Verbose, shows the current level and what it shows in chat; picking one changes it [backlog] [P3]
- [ ] 2.2.10.3 `/sov debug` switches Verbose on, and again back to the level you had before (Basic if you'd picked Verbose yourself) [backlog] [P3]
- [ ] 2.2.10.4 At Basic, auto-marking prints "Marked as Junk: ..."; at Off it doesn't, and "Mark Junk now" and sale summaries still print [backlog] [P3]

</details>

<details open><summary><strong>2.2.11 Beta layout fixes (#38) · 0.1.0</strong> · 0 / 2</summary>

- [ ] 2.2.11.1 On the default vendor window, all three buttons show in full ("Sell All", "Up to <quality>" with its arrow, "Junk"), below the Merchant and Buyback tabs if they don't fit beside them; picking a longer quality (Uncommon) moves the row if needed [backlog] [P3]
- [ ] 2.2.11.2 The settings page scrolls down to Chat logging, every section header lines up on the left, and the "Open Standing Orders settings" button fits its text [backlog] [P3]

</details>

<details open><summary><strong>2.2.12 Why this junk seller (#43) · 0.1.1</strong> · 0 / 1</summary>

- [ ] 2.2.12.1 The README (on GitHub) and the CurseForge description show "Why this junk seller" right after the lead and the vendor-buttons image, above Features; each bullet is still true (re-check against the most-used junk sellers at each release) [release] [P4]

</details>

<details open><summary><strong>2.2.13 Help and unknown words (#44) · 0.1.1</strong> · 0 / 3</summary>

- [ ] 2.2.13.1 `/sov help` and `/sov ?` list every command, and the first line says `/sov settings` opens the settings [release] [P3]
- [ ] 2.2.13.2 `/sov banana` prints one line: "Unknown command 'banana': /sov help lists them." [release] [P3]
- [ ] 2.2.13.3 With Custodian, `/sov list`, `/sov lock <item>` and `/sov locked <item>` still go to Custodian; without it, they say they need Custodian [release] [P3]

</details>

<details open><summary><strong>2.2.14 Standards audit: dropdowns and /sov debug (#45) · 0.1.1</strong> · 0 / 3</summary>

- [ ] 2.2.14.1 Settings: "When a vendor opens" is a dropdown (Do nothing, Sell Junk, Sell up to a quality, Sell All) with a line saying what the choice does, and "Sell up to:" picks the quality below it [beta] [P4]
- [ ] 2.2.14.2 Picking each choice in that dropdown changes what happens at the next vendor, and `/sov auto` shows the same choice [release] [P4]
- [ ] 2.2.14.3 With Basic saved, `/sov debug` turns on Verbose and `/sov debug` again returns to Basic; from Off it returns to Off [release] [P4]

</details>

<details open><summary><strong>2.2.50 Release from a tag (#50, #51)</strong> · 0 / 1</summary>

- [ ] 2.2.50.1 The 0.1.2 Beta reaches CurseForge from its tag: the Release run is green, CurseForge lists the file as a Beta (WoW Forever), and the v0.1.2 GitHub prerelease has the zip and a `CurseForge file: <id>` line `auto validated` [beta] [P4]

</details>

<details open><summary><strong>2.2.36 Sell by each copy's mark (#36)</strong> · 1 / 4</summary>

Needs Custodian with per-copy marks (MatthewSokol/StandingOrders-Custodian#56, Custodian 1.2.0). Set up first: get a green that says "Binds when equipped" and isn't bound yet (loot one, or buy a cheap one at the auction house), mark its item Junk (`/soc junk` and shift-click it), equip it (now it's soulbound) and take it off again.

- [ ] 2.2.36.1 That green stays in your bags when you click **Junk** and when the Sell Junk autopilot runs (`acc-copy-normal`) `auto validated` [beta] [P2]
- [x] 2.2.36.2 Away from a vendor, Alt+Click the green until it's Locked "(this copy)" (its item is still Junk). **Junk** and **Up to** leave it in your bags, with no red error from Custodian buying it back (`acc-copy-protected`) `auto validated` [release]
- [ ] 2.2.36.3 Ordinary Junk still sells in those runs, and `/sov test` passes with a note counting the bag items that go by their own copy's mark [backlog] [P2]
- [ ] 2.2.36.4 With Custodian 1.1.0 instead (`wow-env profile zip` its 1.1.0 zip, `wow-env restore` after; Claude runs both with the game closed): `/sov test` notes "Per-copy marks: not in this Custodian build", and Junk sells by each item's mark as before. Bank the green first: 1.1.0 would sell it [backlog] [P2]

</details>

<details open><summary><strong>2.2.62 Demo tour and What's new (#62, #63, #64, #65)</strong> · 0 / 5</summary>

- [ ] 2.2.62.1 `/sov demo`: step through the whole tour with Next (8 steps). Each step's window (Demo Merchant, or the settings page) and the tour panel beside it say DEMO; the text shows in the panel and in chat. Clicking Sell All, Up to and Junk in the Demo Merchant window, and `/sov junk`, say "Not in demo mode" and sell nothing. Finish (or End tour) brings back your own settings and the buttons sit under the vendor window again [backlog] [P2]
- [ ] 2.2.62.2 After installing this build over 1.0.0, the What's new popup shows once a few seconds after login, listing 1.1.0's two lines; Take the tour starts the tour; after a `/reload` it doesn't show again (`acc-whatsnew`) `auto validated` [backlog] [P2]
- [ ] 2.2.62.3 Start `/sov demo`, then talk to a vendor: chat says the demo ended, and the autopilot then works as usual [backlog] [P2]
- [ ] 2.2.62.4 During `/sov demo`, clicking Junk on the stand-in window prints "Junk: sold 6 of 6 stacks for 1g 20s" with DEMO (nothing was sold), and with `/sov demo shots` on the same line has no DEMO marker [backlog] [P3]
- [ ] 2.2.62.5 With Custodian installed, Vendor's settings (and the hub's Vendor tab) show a Default marking dropdown with Account wide, Per character and Per copy; picking one changes Custodian's Default marking too, and no "New marks apply to" checkboxes are left [backlog] [P2]

</details>

<details open><summary><strong>2.2.68 LagLens reports (#68)</strong> · 0 / 3</summary>

- [ ] 2.2.68.1 With LagLens on, `/reload` shows no Lua errors; sell Junk at a vendor, then `/laglens api`: Vendor is listed with its bagSlots and sell counts, and selling, queued, lastSold and the scan times [beta] [P1]
- [ ] 2.2.68.2 Without LagLens (disabled), Vendor loads and sells as before, with no Lua errors [beta] [P1]
- [ ] 2.2.68.3 After a few days of play, LagLens's saved data shows no snapshot whose cpu.top lists Vendor, no watch snapshot triggered by Vendor, and no slowFrames and no high maxMs in watchLog[StandingOrders_Vendor] [release] [P2]

</details>

</details>

<details open><summary><strong>2.3 Gate</strong> · 0 / 2</summary>

- [ ] 2.3.1 `wow-env watch -- node tools/release-check.js` is GREEN: installed copy matches, journal steps ok, no Vendor Lua errors `auto executed · when the game exits` `auto validated` [backlog] [P3]
- [ ] 2.3.2 No step is still flagged as a Problem `auto validated` [backlog] [P3]

</details>

<details open><summary><strong>3 Stage 3: deploy</strong> · 0 / 9</summary>

- [ ] 3.1 Standing Orders: Custodian is released first (or at the same time), so the link in Vendor's warning works [backlog] [P3]
- [ ] 3.2 CurseForge project created, its ID in the `.toc` (`## X-Curse-Project-ID`), and Standing Orders: Custodian listed as an **Optional Dependency** [backlog] [P3]
- [ ] 3.3 Screenshots of the main features are in `docs/screenshots/` and the README, with every name blurred or made up. Claude checks each image `auto executed · before the tag` (0.1.1: retake `settings.png`, since "When a vendor opens" is now a dropdown) [beta] [P3]
- [ ] 3.4 No character, realm, guild or player names in the repo, its history or PR text (masked name scan against the WTF folders) `auto executed · before the tag` `auto validated` [backlog] [P3]
- [ ] 3.5 Release tag `v<version>` on the candidate's commit (`pipeline.js released <version>`, a lightweight tag), pushed by name `auto executed · after your go-ahead` [backlog] [P3]
- [ ] 3.6 The Release workflow builds the zip from the tag (`package.ps1`) and `tools/verify-zip.ps1` passes `auto executed · after the tag` `auto validated` [backlog] [P3]
- [ ] 3.7 `wow-env profile zip dist\StandingOrders_Vendor-<version>.zip`: log in once, and the self-tests pass (`smoke-selftest`) `auto validated` [backlog] [P3]
- [ ] 3.8 `wow-env restore` `auto executed · after the zip test` [backlog] [P3]
- [ ] 3.9 The Release workflow uploads the zip to CurseForge (as a Beta, WoW Forever; promoted to Release later on your go-ahead), with the release notes from prep and any known issues [backlog] [P3]

</details>
