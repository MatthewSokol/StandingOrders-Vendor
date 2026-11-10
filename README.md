# SellAll

A World of Warcraft **Forever** addon (interface 16001). It sells everything in your bags with one click, with no confirmation, and lets you mark items so they can't be lost by accident.

## Selling

- **Sell All** button under every vendor window, or `/sellall`. It sells every bag item that has a vendor price, except Confirm and Locked items.
- **VendorFlip:** Sell All also skips what VendorFlip is holding: items it bought to post on the AH or to disenchant, and the materials it's posting. Junk items still sell, because marking something Junk is your own call. VendorFlip's autopilot can run Sell All for you at vendors (`/vf auto sellall on`).
- **Junk** items sell automatically when you open a vendor. Turn this off with `/sellall auto`.
- `/sellall junk` sells only Junk items.

## Item levels

Levels are per item ID and shared across all your characters.

| Level | Icon | What happens |
|---|---|---|
| Junk | coin | Sold automatically when a vendor opens |
| Normal | none | Sold by Sell All (the default) |
| Confirm | star | Levelling favorite. Meant to ask before it's lost; until that window exists it acts as **Locked** |
| Locked | key | Never sold, disenchanted, destroyed, traded or mailed |

Change a level with **Alt+Left-click** in your bags (more protected) or **Alt+Right-click** (less protected). You can also use `/sellall junk|normal|confirm|lock <shift-clicked item or ID>`. `/sellall list` shows every marked item. Item tooltips show the level.

## Lock guards

Every action that would lose an item goes through one check, `SellAll.Guard(itemID, link, action)`. When the item is Confirm or Locked, the action is blocked and you see *"… is Locked. Unfavorite it to … it"*.

| Action | How it's blocked |
|---|---|
| Vendor | Sell All skips it. Anything else that sells it (right-click, dragging it to the vendor, other addons' auto-sell) is **bought straight back**. |
| Disenchant / Prospect / Mill | While the spell's targeting cursor is up, protected bag slots are covered in red and the click is blocked |
| Destroy | The delete confirmation is closed and the item goes back to your bag |
| Trade | The item is taken back out of the trade window |
| Mail | The attachment is removed |

Other addons can call `SellAll.IsLocked(itemID)` to respect locks too.

**Limits:** Alt+Click, bag icons and the disenchant guard only work in the default bags (not ArkInventory). The vendor, destroy, trade and mail guards work everywhere. Auction house posting isn't guarded yet.

## Commands

`/sellall help`, `/sellall intro` (what protection covers, also shown once on first login), `/sellall status` (which guards are active), `/sellall log` (recent guard decisions), `/sellall debug`.
