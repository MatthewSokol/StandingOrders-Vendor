# Standing Orders: Vendor

<img src="docs/logo.png" alt="Standing Orders: Vendor logo: one hand trades a cracked clay pot for a gleaming gold coin" width="160" align="right">

Sell junk, everything up to a quality you pick, or your whole bag with one click at any vendor in **WoW Forever**. It skips anything you protect with Standing Orders: Custodian, and can sell your junk by itself as soon as you open a vendor.

Part of **Standing Orders**, a set of addons that each work on their own: Vendor sells, [Custodian](https://www.curseforge.com/projects/1806484) marks and protects your items, and Mail sends them to your alts.

![The three buttons under every vendor: Sell All, Up to a quality, and Junk.](docs/screenshots/vendor-buttons.png)

## Why this junk seller

- **Sell up to any quality, from the vendor window:** pick Poor to Epic on the Up to button, and everything at or below it sells in one click.
- **Your crafting materials stay:** white cloth, herbs, ore and leather are kept when you sell up to Common or higher, while white gear and weapons still go.
- **One set of marks protects everywhere:** items you mark Locked or Always on me in Standing Orders: Custodian are skipped here, and Custodian also guards them from disenchanting, trading and mailing.
- **Sell however you like:** a button, a keybinding, a `/sov` command, or automatically when a vendor opens.
- **It only sells:** it never destroys or buys anything, and chat tells you what each sale made.

## Features

- **Three buttons on every vendor:** Sell All, Up to *quality*, and Junk. No confirmation popups.
- **Pick the quality:** sell Poor up to Epic, plus everything below it, from a menu with each quality in its color.
- **Keeps crafting materials:** white cloth, herbs and ore stay in your bags when you sell up to Common, unless you choose to include them.
- **Sells junk when a vendor opens** (on by default). You can also make it do nothing, sell up to a quality, or Sell All.
- **Never sells what you protect:** with [Standing Orders: Custodian](https://www.curseforge.com/projects/1806484), items marked Disenchant, Locked or Always on me are always skipped. When Custodian marks copies (1.2.0), each copy counts on its own: a BoE item you've equipped isn't sold for its item's Junk mark, and a copy you've locked stays.
- **Works with VendorFlip:** Sell All leaves the items VendorFlip is holding to post or disenchant alone.

## Screenshots

![The three buttons under every vendor: Sell All, Up to a quality, and Junk.](docs/screenshots/vendor-buttons.png)
*The three buttons under every vendor: Sell All, Up to a quality, and Junk.*

![Pick how far Up to goes: Poor to Epic, each in its color.](docs/screenshots/quality-menu.png)
*Pick how far Up to goes: Poor to Epic, each in its color.*

![One click sells it all, and chat tells you what you made.](docs/screenshots/sale-summary.png)
*One click sells it all, and chat tells you what you made.*

![Protected items are always skipped.](docs/screenshots/tooltip.png)
*Protected items are always skipped.*

![Choose what happens when a vendor opens, auto-marking Junk, where new marks go, and chat logging.](docs/screenshots/settings.png)
*Choose what happens when a vendor opens, auto-marking Junk, where new marks go, and chat logging.*

![New here? /sov demo walks you through every feature, on a stand-in window that never sells anything.](docs/screenshots/demo-tour.png)
*New here? /sov demo walks you through every feature, on a stand-in window that never sells anything.*

![After an update, What's new shows what changed, with a button for the tour.](docs/screenshots/whats-new.png)
*After an update, What's new shows what changed, with a button for the tour.*

## How to use it

New here? Type `/sov demo` for a two-minute tour of every feature. It never sells anything.

Talk to any vendor. Three buttons sit under the vendor window:

| Button | Sells |
|---|---|
| **Sell All** | Every bag item with a vendor price |
| **Up to** *quality* ▾ | Items of that quality or lower, plus Junk. The arrow (or a right-click) picks the quality |
| **Junk** | Only Junk items: marked Junk in Standing Orders, or gray items without it |

You can also sell without clicking: **keybindings** for Sell Junk, Sell up to and Sell All (Esc > Key Bindings > AddOns > Standing Orders: Vendor), the `/sov` commands below, or the automatic run when a vendor opens.

Settings are in Esc > Options > AddOns > Standing Orders: Vendor, or type `/sov config`. `/sov help` lists every command.

## Game versions

WoW Forever (interface 16001).

## Within the game's rules

It only sells while a vendor window you opened is open, with the same action as right-clicking an item. It stops as soon as you close the vendor, and it never buys, moves or plays for you.

## Settings

- **When a vendor opens:** do nothing, Sell Junk (the default), Sell up to a quality, or Sell All.
- **Include white crafting materials** (off by default): when off, selling up to Common or higher keeps white trade goods and reagents, while white gear and weapons still sell. Items marked Junk always sell.
- **Auto-mark Junk** (off by default, needs Standing Orders: Custodian): unmarked items at or below a quality you pick are marked Junk when they land in your bags. Each item is only auto-marked once, so if you change it back, it stays changed. When Custodian does its own auto-marking, Vendor leaves it to Custodian. **Mark Junk now** (button under it, or `/sov mark`) runs the same marking once, even with the automatic marking off.
- **Standing Orders: Custodian:** whether new marks apply to all your characters or just this one.
- **Chat logging:** Off (only sales, warnings and replies to your commands), Basic (also what it does by itself, like auto-marking Junk) or Verbose (debugging detail, on development builds). Off by default; `/sov log off|basic|verbose` sets it too.

## Commands

`/sov` (Sell All), `/sov upto [poor|common|uncommon|rare|epic]`, `/sov junk`, `/sov auto off|junk|quality|all`, `/sov mark` (mark Junk now), `/sov config`, `/sov status`, `/sov log off|basic|verbose`, `/sov debug` (verbose on or off), `/sov test` (self-tests), `/sov demo` (the tour: `next`, `back`, `off`, `list`), `/sov whatsnew` (what's new in this version), `/sov help` (or `/sov ?`). An unknown word just points to `/sov help`.

Item levels and protection belong to Standing Orders: Custodian (`/soc help`). `/sov lock <item>`, `/sov list` and `/sov intro` are passed on to it. VendorFlip's autopilot can run Sell All for you at vendors (`/vf auto sellall on`).

## Without Standing Orders: Custodian

Vendor works on its own, but then nothing is protected: it warns you at login, Sell All sells everything with a vendor price, and Junk means gray items.

<!-- feature-status:start -->
## Feature status

### Released

- **Demo tour:** `/sov demo` walks you through every feature in two minutes, in the real buttons and settings, with Back, Next and End tour. It never sells or marks anything, keeps none of your changes, and ends when you open a vendor.
- **Welcome and What's new:** a short popup after you install or update, with a Take the tour button. `/sov whatsnew` shows it again.
- **Custodian 1.2.0 per-copy marks:** every sell mode goes by the mark of the copy in each bag slot, so a BoE item you've equipped isn't sold for its item's Junk mark, and a copy you've locked on its own stays even when its item is Junk. With an older Custodian, each item's mark counts, as before.
- **Standing Orders: Vendor:** part of the Standing Orders set (Custodian marks and protects items, Mail sends to alts). The command is `/sov`.
- **Three vendor buttons:** Sell All, Up to *quality* (with a quality picker, Poor to Epic), and Junk. No confirmation. On a narrow vendor window they sit below the Merchant and Buyback tabs.
- **Keybindings** for Sell Junk, Sell up to and Sell All (Esc > Key Bindings > AddOns > Standing Orders: Vendor).
- **White crafting materials** (cloth, herbs, ore...) are kept when selling up to a quality, unless you include them in the settings.
- **Settings page** (`/sov config`): what to do when a vendor opens (nothing, Sell Junk, Sell up to a quality, or Sell All; Sell Junk by default), auto-marking new low-quality items as Junk (off by default), and chat logging.
- **Mark Junk now:** a button in the settings and `/sov mark` mark unmarked items at your auto-mark quality or lower as Junk right away, even with the automatic marking off.
- **Works with Standing Orders: Custodian** for item protection: every button skips Confirm, Locked and Always on me items, and Junk means items marked Junk there. Choose whether new marks apply to all characters or just one.
- **Runs without Custodian** too: it warns at login that nothing is protected, and Junk means gray items.
- **VendorFlip:** Sell All and Up to skip items VendorFlip is holding.
- **Chat logging:** Off, Basic or Verbose, in the settings dropdown or with `/sov log`. Off by default: sales, warnings and replies to your commands always show; Basic adds what it does by itself, such as auto-marking Junk. `/sov debug` switches Verbose on and off.
- **Icon:** its own pot-and-coin icon in the AddOn List, the settings page, chat messages and the vendor buttons' tooltips.
- **Self-tests:** `/sov test` checks what each sell mode would sell, your settings, chat logging, and that Standing Orders: Custodian works with it.

<!-- feature-status:end -->

## Support

Bugs and ideas: the comments on [CurseForge](https://www.curseforge.com/wow/addons/standing-orders-vendor).

## For addon developers

With [Mechanic](https://github.com/Falkicon/Mechanic) installed (optional), the self-tests show in its Tests tab and the debug lines in its console. Players don't need it.

## License

MIT (see `LICENSE`).

## Development

Install the working copy into the game with `powershell -ExecutionPolicy Bypass -File ./install.ps1`. Checks,
the in-game release checklist and deploying are in [RELEASING.md](RELEASING.md) and [TESTING.md](TESTING.md).
