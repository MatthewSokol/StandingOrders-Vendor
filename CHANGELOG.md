# Changelog

## 1.0.0

First release.

- **Sell All** button under every vendor window, and `/sellall`. It sells every bag item with a vendor price, with no confirmation.
- **Item levels**, shared across your characters:
  - **Junk** sells automatically when a vendor opens.
  - **Normal** is the default.
  - **Confirm** currently acts as Locked.
  - **Locked** is protected from everything below.

  Alt+Left-click an item in your bags to make it more protected, Alt+Right-click to make it less protected. Bag icons and a tooltip line show each item's level.
- **Lock guards** for every action that would lose a Locked item:
  - Vendor: a Locked item sold any way is bought straight back.
  - Disenchant, Prospecting, Milling: the targeting cursor is cancelled.
  - Destroy: the delete popup closes.
  - Trade and mail: the item is removed from the window.
- **VendorFlip:** Sell All skips items VendorFlip is holding.
- **One-time intro** listing what protection covers and what it doesn't yet (`/sellall intro` reopens it).

**Known limits:**
- Auction house posting isn't guarded yet.
- Alt+Click, bag icons and the disenchant guard only work in the default bags, not ArkInventory.
