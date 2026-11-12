# Releasing SellAll

How a release goes, step by step:

1. You say you're ready to release.
2. Claude applies the lessons from your earlier addon releases (below).
3. Claude gives you a task list (a GitHub issue built from [TESTING.md](TESTING.md) plus the release steps).
4. The checks run, and Claude reads Mechanic's output (below).
5. Repeat until the run is **green**.
6. Claude gives you the deploy steps for CurseForge, or any other site you choose.

## What "green" means

Both halves have to pass for the same commit.

**Offline: Claude runs these on this machine. No game or Mechanic needed.**

```bash
node tools/check-all.js --release
```

It checks:

- the TOC: interface 16001, an x.y.z version, every file present and listed, Faves and Mechanic only optional, and the CurseForge project ID
- that `CHANGELOG.md` has a section for the version
- the Lua structure of every file
- the smoke tests: a Lua VM loads SellAll and sells from fake bags, with and without Faves and Mechanic. The tests fail on any bare `|` in chat text.

`--release` turns warnings into failures. `package.ps1` runs the same checks and won't build a zip if they fail.

**Mechanic: the desktop `mech` tool, plus the game.**

| Check | How | Green means |
|---|---|---|
| TOC validation | `mech addon.validate SellAll` | No errors |
| Lint | `mech addon.lint SellAll` (reads `.luacheckrc`) | No warnings, or each one explained |
| Self-tests in game | `/reload`, then `/mech tests` and **Run All** (or `/sellall test` without Mechanic) | Every SellAll test passes |
| Errors in game | `/mech errors` after a vendor visit: open a vendor, click each button, open `/sellall config` | No SellAll errors |
| Output Claude reads | After you confirm the `/reload`, Claude runs `mech addon.output` (agent mode, SellAll as the target) | Same results as the Tests tab; no errors in the console |

Mechanic is a developer tool. Players don't need it, and SellAll only lists it under `OptionalDeps`. With Mechanic installed, SellAll registers its self-tests and sends its debug lines to Mechanic's console. Without it, `Mechanic.lua` does nothing.

### One-time Mechanic setup on this PC

You have the in-game addons (`!Mechanic`, `Mechanic`). The desktop half needs Python 3.10 or newer, which isn't installed yet:

1. Install Python 3.10+ from python.org, and tick "Add to PATH".
2. Clone [Falkicon/Mechanic](https://github.com/Falkicon/Mechanic). In its `desktop/` folder, run `python -m pip install -e ".[mcp]"`, then run `mech setup`.
3. Optional: add it to Claude Code as an MCP server (`mech mcp`), so Claude can call `addon.validate`, `addon.lint` and `addon.output` directly.

**Don't use `mech release`** (`release.all`). It commits and creates an *annotated* tag, and annotated tags record the real time. Version bumps and tags are done by hand, as in the deploy steps below.

## Lessons from earlier releases

These come from WaterboyReimagined, VendorFlip, Faves and SellAll itself:

- **No character or player names in anything public:** the repo, its history, docs, examples, test data or screenshots. Pixelate names in screenshots. Check before the repo or project goes public. (WaterboyReimagined had to be republished because of this.)
- **Check the CurseForge slug** (`curseforge.com/wow/addons/<name>`) before settling on a name. Keepsake was already taken.
- **Build the zip with `package.ps1`, never `Compress-Archive`:**
  - one top-level `SellAll/` folder
  - forward-slash paths
  - entries dated 00:00 UTC
  - LICENSE included
- **Bump the `.toc` version and `CHANGELOG.md` together.** `check-all.js` fails if they don't match.
- **`## X-Curse-Project-ID`** goes into the `.toc` once the CurseForge project exists, then rebuild the zip.
- **Lightweight tags only** (`git tag v1.0.0`). Annotated tags record the real time.
- **Merge by fast-forward locally**, never with GitHub's merge button (it stamps the real time).
- **Only register events that exist on Forever.** Registering an unknown one stops the file from loading. The smoke stub enforces this.
- **Test a fresh install with a full game restart.** `/reload` doesn't pick up a new addon folder.
- **Release Faves first** (or at the same time), so the link in SellAll's warning works. List Faves as an *Optional* dependency on CurseForge.
- **Write literal pipes in chat text as `||`.** A bare `|` is an escape: `uncommon|rare` showed up as "uncommonare".

## Deploy steps

Claude fills in the version and the details at release time.

1. Bump `## Version` in `SellAll/SellAll.toc` and add the matching section to `CHANGELOG.md`, on a release branch. Commit, open a PR, test, and fast-forward it into `main`.
2. Run `node tools/check-all.js --release` and the Mechanic checks on `main`. Everything should be green.
3. Run `powershell -ExecutionPolicy Bypass -File ./package.ps1`. That builds `dist/SellAll-<version>.zip`.
4. Tag: `git tag v<version>`, then `git push origin v<version>`.
5. **CurseForge**, the first time only:
   - Create the project: name SellAll, category Bags & Inventory. Use the README for the description and the logo as the avatar.
   - Put its project ID in the `.toc` as `## X-Curse-Project-ID: <id>` (on a branch, fast-forwarded into `main` like any change), and rebuild the zip.
   - Add Faves as an **Optional Dependency**.
6. **CurseForge**, every release:
   - Upload File: pick the zip and the game version for WoW Forever (interface 16001).
   - Release type: Release.
   - Changelog: paste this version's `CHANGELOG.md` section as Markdown.
7. **Other sites** (optional):
   - **GitHub Releases:** create a release from the tag and attach the zip (`gh release create v<version> dist/SellAll-<version>.zip --notes-file <changelog section>`).
   - **Wago or WoWInterface:** upload the same zip with the same notes.
8. After the release: install from CurseForge on a clean AddOns folder, or check with the CurseForge app, and make sure it loads.
