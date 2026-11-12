# SellAll

WoW **Forever** addon (interface 16001, modern `C_Container` and bag frame APIs). The addon lives in `SellAll/`; `README.md` documents its features. Item protection (levels, guards, Alt+Click, the intro) lives in the separate Faves addon (`C:\Users\Matt\code\Faves`), an optional dependency (`## OptionalDeps`). SellAll must keep working without it: check `KS` (Faves) before using it.

## Workflow after every edit (always, without being asked)

1. **Check:** `node tools/check-all.js` (once: `cd tools && npm install`). It checks the TOC and changelog, Lua structure, and runs the smoke tests (`tools/smoke.lua` without Faves, `tools/smoke-faves.lua` with fake Faves and Mechanic) in a Lua VM. It must end GREEN. When adding a feature, add checks to the smoke scripts and, for pure logic, a self-test in `SellAll/Tests.lua`.
2. **Install:** `powershell -ExecutionPolicy Bypass -File ./install.ps1` installs into `C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns\SellAll`. Then verify each installed file with `diff --strip-trailing-cr -q`.
3. **Commit** on a feature/fix branch (not `main`), push, and open a PR or add to the open one. Update the PR title and description when its scope grows.
4. **Don't merge** until the user has tested in game and says it's good. Then merge, switch to `main`, pull, and confirm the installed copy matches.
5. **End every reply that changed the addon with "How to test"**: `/reload`, then concrete in-game steps and what should happen. Mention `/sellall status`, `/sellall debug` and `/sellall test` where they help.

## Notes

- Use Faves for anything about item levels or locks (`Faves.GetLevel`, `IsLocked`, `Guard`). `SellAll.IsLocked`/`Guard`/`GetLevel` are kept only as aliases for VendorFlip.
- Don't replace Blizzard functions (`UseContainerItem`) to change selling: that taints them.
- Install Faves too when testing (`install.ps1` in its repo). A brand-new addon folder needs a full game restart, not `/reload`.
- **Mechanic** (github.com/Falkicon/Mechanic) is an optional dev tool, never a dependency players need. `SellAll/Mechanic.lua` registers the self-tests (`SA.tests`, MechanicLib's tests contract: `runAll` returns `passed, total`) and debug log only when `LibStub("MechanicLib-1.0", true)` exists. Debug output goes through `Debug()`, which keeps a buffer for Mechanic.
- Chat text: write a literal pipe as `||` (a bare `|` is an escape). The smoke harness fails on bare pipes.
- **Releases:** follow [RELEASING.md](RELEASING.md) (the release pipeline, lessons from earlier releases, what a green run is, deploy steps). `TESTING.md` is the in-game checklist.
