# SellAll

WoW **Forever** addon (interface 16001, modern `C_Container` and bag frame APIs). The addon lives in `SellAll/`; `README.md` documents its features. Item protection (levels, guards, Alt+Click, the intro) lives in the separate Faves addon (`C:\Users\Matt\code\Faves`), an optional dependency (`## OptionalDeps`). SellAll must keep working without it: check `KS` (Faves) before using it.

## Workflow after every edit (always, without being asked)

1. **Check** (there's no Lua interpreter on this machine): at minimum verify blocks and brackets balance with `node tools/check.js SellAll/SellAll.lua`.
2. **Install:** `powershell -ExecutionPolicy Bypass -File ./install.ps1` installs into `C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns\SellAll`. Then verify each installed file with `diff -r --strip-trailing-cr -q -I '^## Version:'` (the install fills in the .toc's version).
3. **Commit** on a feature/fix branch (not `main`), push, and open a PR or add to the open one. Update the PR title and description when its scope grows.
4. **Don't merge** until the user has tested in game and says it's good. Then merge, switch to `main`, pull, and confirm the installed copy matches.
5. **End every reply that changed the addon with "How to test"**: `/reload`, then concrete in-game steps and what should happen. Mention `/sellall status` and `/sellall debug` where they help.

## Notes

- Use Faves for anything about item levels or locks (`Faves.GetLevel`, `IsLocked`, `Guard`). `SellAll.IsLocked`/`Guard`/`GetLevel` are kept only as aliases for VendorFlip.
- Don't replace Blizzard functions (`UseContainerItem`) to change selling: that taints them.
- Install Faves too when testing (`install.ps1` in its repo). A brand-new addon folder needs a full game restart, not `/reload`.
- Releases: `TESTING.md` is the pre-release checklist (open it as a GitHub issue to tick items off). `package.ps1` builds `dist/SellAll-<version>.zip` from the release tag (`vX.Y.Z` on HEAD; the .toc says `@project-version@`). Versions follow the dev-routine skill: each merged change becomes its own candidate version (`candidate/vX.Y.Z`, kept local), and a release pushes one `vX.Y.Z` tag. wow-mod-dev covers the TOC token and deploying. upload it to CurseForge with the `CHANGELOG.md` entry.
