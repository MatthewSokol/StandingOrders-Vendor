# CurseForge UI updates

Append-only log of every change made through CurseForge's author pages in the browser (wow-mod-seo's
`references/curseforge-ui.md`). No names or account details.

## 2026-12-23: 1.1.0 file changelog (project 1806465, file 10443273)
- Plan: approval page "Vendor CurseForge update: 1.1.0 file notes" (https://claude.ai/artifact/L5KgiZTEDnFd4AqcNdFc9Q), row 1.1: drop the two Known issues lines the user has since played (the demo tour, the What's new popup), and say so.
- Approved: row 1.1 ticked on the page (saved 2026-12-23T06:48:49Z, content version 4dcd487a72). The page's Proceed record didn't save; the user approved in chat: "Proceeded".
- Backup: docs/curseforge-backup/2026-12-23/file-10443273-changelog.md (the live changelog, read from the file's edit form 2026-12-23T06:47Z, nothing saved).
- Done: Edit file > Changelog: click, Ctrl+A, paste the repo's 1.1.0 entry, one keystroke, Submit ("Project file updated successfully"). Display name, game version and release type unchanged. The logged-out public file page (checked 2026-12-23T06:50Z) shows the new Known issues section with headings and bullets rendered.
- Surprise, not a failure: reopened after a reload, the edit form now shows the notes with escaped Markdown (`\## \[1.1.0\]`, `\*\*`), run together, ending in "undefined", in its Markdown mode. The public page is right. Don't Submit that form again without retyping the text, or the escapes may be saved.
- Validation: see the validation page below once reviewed.
