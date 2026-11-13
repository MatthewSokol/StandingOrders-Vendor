# Changelog

All notable changes to SellAll. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/); versions
follow [Semantic Versioning](https://semver.org/) and come from git tags: each merged change
gets its own version, and a release publishes one of them.

## [Unreleased]

### Added

First release.

- **Three vendor buttons:** Sell All, Up to *quality* (with a quality picker, Poor to Epic), and Junk. No confirmation.
- **White crafting materials** (cloth, herbs, ore...) are kept when selling up to a quality, unless you include them in the settings.
- **Settings panel** (`/sellall config`): what to do when a vendor opens (nothing, Sell Junk, Sell up to a quality, or Sell All; Sell Junk by default), and auto-marking new low-quality items as Junk (off by default).
- **Works with Faves** for item protection: every button skips Confirm, Locked and Always on me items, and Junk means Faves Junk. Choose whether new marks apply to all characters or just one.
- **Runs without Faves** too: it warns at login that nothing is protected, and Junk means gray items.
- **VendorFlip:** Sell All and Up to skip items VendorFlip is holding.
- Item levels set in earlier SellAll test builds move to Faves automatically.
- **Self-tests:** `/sellall test` checks what each sell mode would sell, your settings, and that Faves works with SellAll.
- **Mechanic (optional, for addon developers):** with Mechanic installed, SellAll's self-tests show in its Tests tab and its debug lines in its console. Players don't need it.
