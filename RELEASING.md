# Releasing Standing Orders: Vendor

The lifecycle comes from your skills: **dev-routine** (candidates, release prep, deployment steps) and **wow-mod-dev** (test environments, the gate, tags, the addon sites). This file maps your release pipeline onto them and adds what's specific to Vendor. The checklist itself is [TESTING.md](TESTING.md).

## The pipeline

| Your step | What happens |
|---|---|
| 1. You say you're ready | Claude runs `pipeline.js candidates` and confirms which candidate to release (default: the newest) |
| 2. Lessons applied | The lessons below, plus the skills' ground rules (terms of use, botting, privacy, screenshots) |
| 3. Task list | TESTING.md as a GitHub issue or checklist page, stamped with the build under test. Each row is `auto executed · <trigger>` (Claude runs it unasked), `auto validated` (a check proves it; you can only Override it, with a note), both, or yours |
| 4. Mechanic's output | Stage 1 runs `mech addon.validate` and `mech addon.lint`. Stage 2 runs the self-tests in `/mech tests`, then the gate after you exit the game |
| 5. Green run | Every row done or proven on the same build: `pipeline.js prep`, `check-all.js --release`, the smoke and acceptance passes, `release-check.js`, and **zero open problems**. Overridden rows and deferred problems ship as known issues |
| 6. Deploy steps | prep writes them into `.devroutine/out/releases/v<version>/RELEASE.md`, only when every stage passed. Claude asks once before pushing the tag |

### Mechanic

Mechanic is a developer tool. Players don't need it, and Vendor only lists it under `OptionalDeps`. With Mechanic installed, Vendor registers its self-tests and sends its debug lines to Mechanic's console. Without it, `Mechanic.lua` does nothing.

The desktop `mech` tool needs Python 3.10+, which isn't installed yet:
1. Install Python, then clone [Falkicon/Mechanic](https://github.com/Falkicon/Mechanic).
2. In its `desktop/` folder, run `python -m pip install -e ".[mcp]"`, then `mech setup`.
3. Optional: add `mech mcp` to Claude Code as an MCP server.

**Don't use `mech release`.** It creates annotated tags, which record the real time.

### Without the game: what Claude checks

```bash
node ~/.claude/skills/dev-routine/scripts/pipeline.js loop    # after every edit
node tools/check-all.js --release                             # before a release: warnings become failures
```

`check-all.js` checks:
- the `.toc`: interface 16001, `@project-version@`, every file present and listed, Custodian and Mechanic only optional, and the CurseForge ID
- Keep a Changelog headings
- the Lua structure
- the smoke tests: 134 checks with and without Custodian (with and without its per-copy marks) and Mechanic, failing on any bare `|` in chat text
- that debug is off

The pipeline's test stage also runs `tools/test-gate.js`, which tests the gate against fake WoW folders.

### With the game: the gate

```bash
node ~/.claude/skills/wow-mod-dev/scripts/wow-env.js watch -- node tools/release-check.js
```

Claude starts this as a background task. You play the pass, then exit the game. The gate then checks three things and says GREEN or not:
- The installed copy matches the repo.
- `StandingOrdersVendorDB.journal` proves the required steps for the installed version since the install. Step ids are in TESTING.md.
- BugGrabber saved no Vendor errors.

### Problems found while testing

A problem you note on a checklist row is a failed test. When you end a pass, or ask, Claude reads the checklist and triages every open problem right away (TESTING.md has the details):
- **Blocks the release** (the default): a Fix row for Claude, then Re-test rows for you.
- **Deferred** (only on your word): it goes into the backlog or an issue, and the release notes list it as a known issue.
- **The row was wrong:** the row's text gets fixed.

The gate's last row needs zero open problems.

## Lessons from earlier releases

These come from WaterboyReimagined, VendorFlip, Custodian and Vendor:

- **No character or player names** in anything public, test characters included. That covers the repo, its history, test data, screenshots and the addon page. WaterboyReimagined had to be republished because of this.
- **Check the CurseForge slug** before settling on a name. Keepsake was already taken.
- **Build the zip with `package.ps1`, never `Compress-Archive`.** The zip needs forward-slash paths and entries dated 00:00 UTC. `tools/verify-zip.ps1` checks this.
- **The version comes from the tag** (`## Version: @project-version@`). `install.ps1` and `package.ps1` fill it in. Only `vX.Y.Z` is pushed; candidate tags stay local.
- **Lightweight tags only.** Annotated tags, including `mech release`'s, record the real time.
- **Merge by fast-forward locally**, never with GitHub's merge button.
- **Only register events that exist on Forever.** The smoke stub enforces this.
- **Restart the game fully** after a `.toc` change or a new addon folder.
- **Release Custodian first,** and list it as an *Optional* dependency on CurseForge.
- **Write literal pipes in chat text as `||`.**
- **Mechanic's Run All** expects `runAll()` to return `passed, total`.

## Vendor's deploy steps

prep writes the general steps. For Vendor:

1. **First time only:** create the CurseForge project (category Bags & Inventory, with the README as the description). Add `## X-Curse-Project-ID` to the `.toc` on a branch and merge it. List Custodian as an Optional Dependency. Wago works the same way, with `## X-Wago-ID`.
2. **Betas ship from a tag** (your standing permission, once the candidate's [beta] rows pass with no blocking bug): `pipeline.js released <version>` tags `v<version>` on the candidate, then `git push origin v<version>`. The **Release** workflow (`.github/workflows/release.yml`) checks the tag is a plain vX.Y.Z on main, runs the checks, builds the zip with `package.ps1`, checks it, and uploads it with `tools/cf-upload.js` as a **Beta** (repo variable `CF_RELEASE_TYPE=beta`, WoW Forever via `CF_GAME_VERSION=1.60.1`). The run summary gives the CurseForge file id and says whether the description or screenshots need updating by hand.
3. **Beta, then promote:** a Beta reaches only players who opt in (CurseForge app or WowUp: release type or channel set to Beta). After each upload the workflow makes a GitHub **prerelease** for the tag, with the zip and a `CurseForge file: <id>` line, since CurseForge's API can't list a project's files. **Promoting** a Beta to Release needs your go-ahead and keeps the same file and version: `gh workflow run promote.yml -f version=x.y.z -f dry_run=false` (`.github/workflows/promote.yml`) finds the id in the GitHub release, switches the CurseForge file to Release (`tools/cf-promote.js`, the upload API's `update-file`, not yet verified live: check the file afterwards) and marks the GitHub release as a full release. Its default dry run only finds the id and checks the token. The first full release is always 1.0.0: make `candidate 1.0.0` from the same code, ship it as a Beta, then promote it.
4. **Setup, once:** the `CF_API_KEY` secret (a CurseForge API token, from your CurseForge account; you add it under the repo's Settings > Secrets and variables > Actions), and CurseForge's own GitHub packaging webhook must stay disconnected, so the workflow is the only uploader. A manual run (Actions > Release > Run workflow) is a dry run: it checks everything and the token, and uploads nothing.
5. If the README changed, rebuild the CurseForge description (`node tools/curseforge-description.js`) and paste `docs/curseforge-description.md` (from its `# Standing Orders: Vendor` line) into the project's Description, Markdown editor.
6. Check that the new version shows on each site and in an addon manager.
