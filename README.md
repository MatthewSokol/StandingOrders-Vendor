# SellAll

A World of Warcraft **Forever** addon (interface 16001). It sells what's in your bags with one click, with no confirmation.

Works best with **[Faves](https://github.com/MatthewSokol/Faves)**, which handles item protection: mark an item Locked in Faves and SellAll never sells it (and neither does anything else). SellAll runs without Faves, but then nothing is protected: it warns you at login, and Junk means gray items.

## Vendor buttons

Three buttons sit under every vendor window:

| Button | Sells |
|---|---|
| **Sell All** | Every bag item with a vendor price |
| **Up to** *quality* ▾ | Items of that quality or lower, plus Junk. The arrow (or a right-click) picks the quality, Poor to Epic. White crafting materials (cloth, herbs, ore...) are kept unless you include them in the settings |
| **Junk** | Only Junk items |

Every button skips items Faves has as Confirm, Locked or Always on me. Sell All and Up to also skip what **VendorFlip** is holding (items it bought to post on the AH or to disenchant, and the materials it's posting). Junk still sells those, because marking something Junk is your own call.

## Settings

Open them from Esc > Options > AddOns > SellAll, or `/sellall config`.

- **When a vendor opens:** do nothing, Sell Junk (the default), Sell up to a quality, or Sell All.
- **Include white crafting materials** (off by default): when off, selling up to Common or higher keeps white trade goods and reagents, while white gear and weapons still sell. It applies to auto-marking too. Items marked Junk always sell.
- **Auto-mark Junk** (off by default, needs Faves): unmarked items at or below a quality you pick are marked Junk when they land in your bags. Each item is only auto-marked once, so if you change it back it stays changed. When Faves does its own auto-marking (Junk and Mail, in `/faves settings`), SellAll leaves it to Faves and the panel links there instead.
- **Faves:** whether new marks apply to all your characters or just this one.

## Commands

`/sellall` (Sell All), `/sellall upto [poor|common|uncommon|rare|epic]`, `/sellall junk`, `/sellall auto off|junk|quality|all`, `/sellall config`, `/sellall status`, `/sellall debug`, `/sellall test` (self-tests), `/sellall help`.

Addon developers: with [Mechanic](https://github.com/Falkicon/Mechanic) installed (optional), the self-tests also show in its Tests tab and debug lines in its console.

VendorFlip's autopilot can run Sell All for you at vendors (`/vf auto sellall on`).

Item levels, the protection intro, the guard log and lock status are Faves': see `/faves help`. The old `/sellall lock <item>`, `/sellall list`, `/sellall intro` and `/sellall log` are passed on to Faves.
