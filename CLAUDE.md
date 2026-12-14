# Standing Orders: Vendor

Players see it as **Standing Orders: Vendor** (`/sov`), part of the Standing Orders suite with Standing Orders: Custodian (`/soc`, item protection), Standing Orders: Mail (`/som`, mail to alts) and the Standing Orders hub (`/so`). Internal names: folder `StandingOrders_Vendor`, global `StandingOrdersVendor`, saved variables `StandingOrdersVendorDB`, slash key `SOV`. The hub and VendorFlip (a separate addon, not part of the suite) find it by the folder and global.

WoW **Forever** addon (interface 16001, modern `C_Container` and bag frame APIs). The addon lives in `StandingOrders_Vendor/`; `README.md` documents its features. Item protection (levels, guards, Alt+Click, the intro) lives in the separate Custodian addon (repo `StandingOrders-Custodian`, local folder `C:\Users\Matt\code\StandingOrders-Quartermaster`), an optional dependency (`## OptionalDeps`). Vendor must keep working without it: check `KS` (Custodian) before using it.

Pipeline: `.devroutine/pipeline.json`, run with the dev-routine skill (`pipeline.js loop` after every edit). The wow-mod-dev skill covers the rest of the routine (check, install, verify, branch and PR, no merge until tested in game, "How to test"); wow-mod-debug covers bugs.

## Repo specifics

- **Install:** `install.ps1` copies to `_forever_\Interface\AddOns\StandingOrders_Vendor` and fills the .toc's `@project-version@` from `git describe`. The pipeline's verify stage compares the copy, ignoring the Version line.
- **How to test:** mention `/sov status` and `/sov debug` where they help. Install Custodian too when testing (`install.ps1` in its repo).
- **Releases:** [RELEASING.md](RELEASING.md) maps the release pipeline onto the skills; `TESTING.md` is the staged checklist (step ids match the test journal, `StandingOrdersVendorDB.journal`, which `tools/release-check.js` reads after the game exits). `package.ps1` builds `dist/StandingOrders_Vendor-<version>.zip` from the `vX.Y.Z` tag on HEAD (`-Version` for a test build).

## Demo

`/sov demo` (`Demo.lua`) is the tour; `/sov demo shots` (`DemoShots.lua`, dev builds only) hides the markers for screenshots. The real buttons move to a stand-in Demo Merchant window, since an addon can't open a vendor; opening a real vendor ends the demo. The guard is `SA.DemoBlocked` (Vendor.lua); settings are an in-memory copy (`internal.UseDB`). Demo tooltips are built from text (the buttons' own), never a real item: `check-all.js` and `smoke-demo.lua` check it. Every listing screenshot is staged from a step plus `demo shots`, on any character. The popups are `WhatsNew.lua` (`SA.WhatsNew`: add a version's lines at its candidate).

| Step | Shows | Screenshot |
|---|---|---|
| buttons | The three buttons in the Demo Merchant window; clicking one prints a simulated sale summary | vendor-buttons, sale-summary (click Junk) |
| quality | Up to set to Uncommon, its tooltip | quality-menu (click the arrow) |
| mats | Settings: Include white crafting materials | settings |
| autopilot | Settings: When a vendor opens | settings |
| protect | The Sell All tooltip: what it skips | tooltip |
| ways | Keybindings and `/sov` commands | none |
| automark | Settings: Auto-mark Junk, chat logging | settings |
| start | How to start for real (panel at top center) | none |
| (tour, step 1, markers painted out) | The Demo Merchant window and the tour panel | demo-tour |
| (`/sov whatsnew`) | The What's new popup and Take the tour | whats-new |

## Notes

- Use Custodian for anything about item levels or locks (`StandingOrdersCustodian.GetLevel`, `IsLocked`, `Guard`). `StandingOrdersVendor.IsLocked`/`Guard`/`GetLevel` are kept only as aliases for VendorFlip, and stay the item's mark.
- Selling goes by the copy in each bag slot (`SlotLevel`: Custodian's `GetSlotLevel(bag, slot)`, pcall'd, when it has per-copy marks, else `GetLevel(id)`), since a soulbound copy or one marked on its own can differ from its item. Auto-marking still marks items.
- Don't replace Blizzard functions (`UseContainerItem`) to change selling: that taints them.
- Autopilot selling at a vendor the player opened is allowed (wow-mod-dev ground rule 2: a non-protected action in a window the user opened). Never add selling or buying without an open vendor, or chains that keep going after it closes.
