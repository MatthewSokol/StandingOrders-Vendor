# SellAll: Sell Junk at Vendors

<img src="docs/logo.png" alt="SellAll logo: a coin pouch tipping gold coins and a gray junk item" width="160" align="right">

Sell junk, everything up to a quality you pick, or your whole bag with one click at any vendor in **WoW Forever**. SellAll skips anything you protect with the Faves addon, and can sell your junk by itself as soon as you open a vendor.

## Features

- **Three buttons on every vendor:** Sell All, Up to *quality*, and Junk. No confirmation popups.
- **Pick the quality:** sell Poor up to Epic, plus everything below it, from a menu with each quality in its color.
- **Keeps crafting materials:** white cloth, herbs and ore stay in your bags when you sell up to Common, unless you choose to include them.
- **Sells junk when a vendor opens** (on by default). You can also make it do nothing, sell up to a quality, or Sell All.
- **Never sells what you protect:** with [Faves](https://www.curseforge.com/wow/addons/faves), items marked Confirm, Locked or Always on me are always skipped.
- **Works with VendorFlip:** Sell All leaves the items VendorFlip is holding to post or disenchant alone.

## How to use it

Talk to any vendor. Three buttons sit under the vendor window:

| Button | Sells |
|---|---|
| **Sell All** | Every bag item with a vendor price |
| **Up to** *quality* ▾ | Items of that quality or lower, plus Junk. The arrow (or a right-click) picks the quality |
| **Junk** | Only Junk items: Faves Junk, or gray items without Faves |

Settings are in Esc > Options > AddOns > SellAll, or type `/sellall config`. `/sellall help` lists every command.

## Game versions

WoW Forever (interface 16001).

## Within the game's rules

SellAll only sells while a vendor window you opened is open, with the same action as right-clicking an item. It stops as soon as you close the vendor, and it never buys, moves or plays for you.

## Settings

- **When a vendor opens:** do nothing, Sell Junk (the default), Sell up to a quality, or Sell All.
- **Include white crafting materials** (off by default): when off, selling up to Common or higher keeps white trade goods and reagents, while white gear and weapons still sell. Items marked Junk always sell.
- **Auto-mark Junk** (off by default, needs Faves): unmarked items at or below a quality you pick are marked Junk when they land in your bags. Each item is only auto-marked once, so if you change it back, it stays changed. When Faves does its own auto-marking, SellAll leaves it to Faves.
- **Faves:** whether new marks apply to all your characters or just this one.

## Commands

`/sellall` (Sell All), `/sellall upto [poor|common|uncommon|rare|epic]`, `/sellall junk`, `/sellall auto off|junk|quality|all`, `/sellall config`, `/sellall status`, `/sellall debug`, `/sellall test` (self-tests), `/sellall help`.

Item levels and protection belong to Faves (`/faves help`). The old `/sellall lock <item>`, `/sellall list`, `/sellall intro` and `/sellall log` are passed on to Faves. VendorFlip's autopilot can run Sell All for you at vendors (`/vf auto sellall on`).

## Without Faves

SellAll works on its own, but then nothing is protected: it warns you at login, Sell All sells everything with a vendor price, and Junk means gray items.

## Support

Bugs and ideas: [GitHub issues](https://github.com/MatthewSokol/SellAll/issues) or the comments on
[CurseForge](https://www.curseforge.com/wow/addons/sellall).

## For addon developers

With [Mechanic](https://github.com/Falkicon/Mechanic) installed (optional), SellAll's self-tests show in its Tests tab and its debug lines in its console. Players don't need it.

## License

MIT (see `LICENSE`).

## Development

Install the working copy into the game with `powershell -ExecutionPolicy Bypass -File ./install.ps1`. Checks,
the in-game release checklist and deploying are in [RELEASING.md](RELEASING.md) and [TESTING.md](TESTING.md).
