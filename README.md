# SellAll

A World of Warcraft **Forever** addon (interface 16001). It sells everything in your bags with one click, with no confirmation.

Works best with **[Faves](https://github.com/MatthewSokol/Faves)**, which handles item protection: mark an item Locked in Faves and Sell All never sells it (and neither does anything else). SellAll runs without Faves, but then nothing is protected: it warns you at login, and Junk means gray items.

## Selling

- **Sell All** button under every vendor window, or `/sellall`. It sells every bag item that has a vendor price, except items Faves has as Confirm or Locked.
- **Junk** items (marked in Faves: Alt+Right-click a Normal item in your bags) sell automatically when you open a vendor. Turn this off with `/sellall auto`.
- `/sellall junk` sells only Junk items.
- **VendorFlip:** Sell All also skips what VendorFlip is holding: items it bought to post on the AH or to disenchant, and the materials it's posting. Junk items still sell, because marking something Junk is your own call. VendorFlip's autopilot can run Sell All for you at vendors (`/vf auto sellall on`).

## Commands

`/sellall`, `/sellall junk`, `/sellall auto`, `/sellall status`, `/sellall debug`, `/sellall help`.

Item levels, the protection intro, the guard log and lock status are Faves': see `/faves help`. The old `/sellall lock <item>`, `/sellall list`, `/sellall intro` and `/sellall log` still work and are passed on to Faves.
