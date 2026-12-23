# Changelog

All notable changes to Standing Orders: Vendor. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/); versions
follow [Semantic Versioning](https://semver.org/) and come from git tags: each merged change
gets its own version, and a release publishes one of them.

## [Unreleased]

### Added

- **Works with LagLens:** with LagLens installed, its lag snapshots show what Vendor was doing: bag scans, items sold, sale runs, and how long its scans took. Nothing changes without LagLens.

## [1.1.0] - 2026-12-19

### Added

- **Demo tour:** `/sov demo` walks you through every feature in two minutes, in the real buttons and settings, with Back, Next and End tour. It never sells or marks anything, keeps none of your changes, and ends when you open a vendor.
- **Welcome and What's new:** a short popup after you install or update, with a Take the tour button. `/sov whatsnew` shows it again.

### Changed

- **No more Confirm in the text:** tooltips, help, the demo and the description no longer list Confirm, which Custodian doesn't offer yet.
- **Default marking:** the settings page now has Custodian's Default marking dropdown (Account wide, Per character, Per copy) in place of two checkboxes that only knew the first two.

### Known issues

Shipped as a Release on request before these were played in game; they're queued for testing:

- The full demo tour (all 8 steps) hasn't been stepped through in game yet.
- The What's new popup after updating from 1.0.0 hasn't been seen in game yet.
- Talking to a vendor during the demo (it should end the demo) hasn't been tried in game yet.
- The Default marking dropdown hasn't been tried in game with Custodian yet.

## [1.0.0] - 2026-12-12

### Changed
- First full release. The features of the 0.1.2 Beta, plus 0.2.0: with Standing Orders: Custodian 1.2.0, every sell mode goes by the mark of the copy in each bag slot.

## [0.2.0] - 2026-12-05

### Added

- **Custodian 1.2.0 per-copy marks:** every sell mode goes by the mark of the copy in each bag slot, so a BoE item you've equipped isn't sold for its item's Junk mark, and a copy you've locked on its own stays even when its item is Junk. With an older Custodian, each item's mark counts, as before.

## [0.1.2] - 2026-12-05

### Changed

- **Releases** are now built and uploaded to CurseForge from the project's source: each version is a Beta first, and becomes a Release after a few days of play without a new bug. The addon itself is the same as 0.1.1.

## [0.1.1] - 2026-11-30

### Changed

- **Settings:** "When a vendor opens" is a dropdown, with a line saying what the choice does; the quality for Sell up to sits right below it.
- **`/sov debug`** goes back to the chat-logging level you had before (or Basic if you picked Verbose yourself), instead of the default.
- **Help:** `/sov ?` lists the commands like `/sov help`, whose first line says `/sov settings` opens the settings. An unknown word prints one line pointing to `/sov help`; only Custodian's own commands (such as `/sov list`) are passed on to it.

## [0.1.0] - 2026-11-29

### Added

First beta.

- **Standing Orders: Vendor:** part of the Standing Orders set (Custodian marks and protects items, Mail sends to alts). The command is `/sov`.
- **Three vendor buttons:** Sell All, Up to *quality* (with a quality picker, Poor to Epic), and Junk. No confirmation. On a narrow vendor window they sit below the Merchant and Buyback tabs.
- **Keybindings** for Sell Junk, Sell up to and Sell All (Esc > Key Bindings > AddOns > Standing Orders: Vendor).
- **White crafting materials** (cloth, herbs, ore...) are kept when selling up to a quality, unless you include them in the settings.
- **Settings page** (`/sov config`): what to do when a vendor opens (nothing, Sell Junk, Sell up to a quality, or Sell All; Sell Junk by default), auto-marking new low-quality items as Junk (off by default), and chat logging.
- **Mark Junk now:** a button in the settings and `/sov mark` mark unmarked items at your auto-mark quality or lower as Junk right away, even with the automatic marking off.
- **Works with Standing Orders: Custodian** for item protection: every button skips Locked and Always on me items, and Junk means items marked Junk there. Set Custodian's Default marking from Vendor's settings too.
- **Runs without Custodian** too: it warns at login that nothing is protected, and Junk means gray items.
- **VendorFlip:** Sell All and Up to skip items VendorFlip is holding.
- **Chat logging:** Off, Basic or Verbose, in the settings dropdown or with `/sov log`. Off by default: sales, warnings and replies to your commands always show; Basic adds what it does by itself, such as auto-marking Junk. `/sov debug` switches Verbose on and off.
- **Icon:** its own pot-and-coin icon in the AddOn List, the settings page, chat messages and the vendor buttons' tooltips.
- **Self-tests:** `/sov test` checks what each sell mode would sell, your settings, chat logging, and that Standing Orders: Custodian works with it.

### Other

- **CurseForge project ID** in the .toc, so the CurseForge app and other addon managers match your installed copy to the project.
- **Mechanic (optional, for addon developers):** with Mechanic installed, the self-tests show in Mechanic's Tests tab and the debug lines in its console. Players don't need it.
