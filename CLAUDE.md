# Standing Orders: Vendor (folder `SellAll`)

Players see it as **Standing Orders: Vendor** (`/sov`, `/sellall` kept as an alias), part of the Standing Orders suite; Faves is shown as Standing Orders: Quartermaster (`/soq`). The folder, `_G.SellAll`, `SellAllDB` and frame names stay `SellAll`: VendorFlip and the Standing Orders hub find it by them.

WoW **Forever** addon (interface 16001, modern `C_Container` and bag frame APIs). The addon lives in `SellAll/`; `README.md` documents its features. Item protection (levels, guards, Alt+Click, the intro) lives in the separate Faves addon (`C:\Users\Matt\code\Faves`), an optional dependency (`## OptionalDeps`). SellAll must keep working without it: check `KS` (Faves) before using it.

Pipeline: `.devroutine/pipeline.json`, run with the dev-routine skill (`pipeline.js loop` after every edit). The wow-mod-dev skill covers the rest of the routine (check, install, verify, branch and PR, no merge until tested in game, "How to test"); wow-mod-debug covers bugs.

## Repo specifics

- **Install:** `install.ps1` copies to `_forever_\Interface\AddOns\SellAll` and fills the .toc's `@project-version@` from `git describe`. The pipeline's verify stage compares the copy, ignoring the Version line.
- **How to test:** mention `/sov status` and `/sov debug` where they help. Install Faves too when testing (`install.ps1` in its repo).
- **Releases:** [RELEASING.md](RELEASING.md) maps the release pipeline onto the skills; `TESTING.md` is the staged checklist (step ids match the test journal, `SellAllDB.journal`, which `tools/release-check.js` reads after the game exits). `package.ps1` builds `dist/SellAll-<version>.zip` from the `vX.Y.Z` tag on HEAD (`-Version` for a test build).

## Notes

- Use Faves for anything about item levels or locks (`Faves.GetLevel`, `IsLocked`, `Guard`). `SellAll.IsLocked`/`Guard`/`GetLevel` are kept only as aliases for VendorFlip.
- Don't replace Blizzard functions (`UseContainerItem`) to change selling: that taints them.
- Autopilot selling at a vendor the player opened is allowed (wow-mod-dev ground rule 2: a non-protected action in a window the user opened). Never add selling or buying without an open vendor, or chains that keep going after it closes.
