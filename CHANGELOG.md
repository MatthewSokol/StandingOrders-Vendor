# Changelog

All notable changes to Standing Orders: Vendor. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/); versions
follow [Semantic Versioning](https://semver.org/) and come from git tags: each merged change
gets its own version, and a release publishes one of them.

## [Unreleased]

## [1.1.1] - 2026-11-29

### Fixed

- **Vendor buttons** move below the Merchant and Buyback tabs when the vendor window is too narrow for both, so Sell All no longer hides behind the Buyback tab.
- **Settings page** scrolls, so every option fits, its sections line up, the "Open Standing Orders settings" button fits its text, and Chat logging is a dropdown.

## [1.1.0] - 2026-11-29

### Added

- **Keybindings** for Sell Junk, Sell up to and Sell All (Esc > Key Bindings > AddOns > Standing Orders: Vendor).
- **Chat logging:** Off, Basic or Verbose, in the settings or with `/sov log`. Off by default: sales, warnings and replies to your commands always show; Basic adds what it does by itself, such as auto-marking Junk. `/sov debug` now switches Verbose on and off.
- **Mark Junk now:** a button in the settings and `/sov mark` mark unmarked items at your auto-mark quality or lower as Junk right away, even with the automatic marking off.

### Fixed

- **Works with Standing Orders: Custodian** (Quartermaster's new name): commands Vendor doesn't know, such as `/sov list`, reach Custodian again, and the settings button opens its settings.

## [1.0.3] - 2026-11-17

### Added

- **CurseForge project ID** in the .toc, so the CurseForge app and other addon managers match your installed copy to the project.

## [1.0.2] - 2026-11-15

### Added

- **Icon everywhere:** the icon also shows at the top of the settings panel, in front of chat messages and in the vendor buttons' tooltips.

## [1.0.1] - 2026-11-15

### Added

- **Icon:** its own pot-and-coin icon in the AddOn List.

## [1.0.0] - 2026-11-15

### Added

First release.

- **Standing Orders: Vendor:** part of the Standing Orders set (Custodian marks and protects items, Mail sends to alts). The command is `/sov`.
- **Three vendor buttons:** Sell All, Up to *quality* (with a quality picker, Poor to Epic), and Junk. No confirmation.
- **White crafting materials** (cloth, herbs, ore...) are kept when selling up to a quality, unless you include them in the settings.
- **Settings panel** (`/sov config`): what to do when a vendor opens (nothing, Sell Junk, Sell up to a quality, or Sell All; Sell Junk by default), and auto-marking new low-quality items as Junk (off by default).
- **Works with Standing Orders: Custodian** for item protection: every button skips Confirm, Locked and Always on me items, and Junk means items marked Junk there. Choose whether new marks apply to all characters or just one.
- **Runs without Custodian** too: it warns at login that nothing is protected, and Junk means gray items.
- **VendorFlip:** Sell All and Up to skip items VendorFlip is holding.
- Item levels set in earlier Vendor test builds move to Standing Orders: Custodian automatically.
- **Self-tests:** `/sov test` checks what each sell mode would sell, your settings, and that Standing Orders: Custodian works with it.
- **Mechanic (optional, for addon developers):** with Mechanic installed, the self-tests show in Mechanic's Tests tab and the debug lines in its console. Players don't need it.

