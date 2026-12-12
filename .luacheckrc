-- luacheck config, used by Mechanic's addon.lint (mech addon.lint Vendor) and plain luacheck.
std = "lua51"
max_line_length = false
exclude_files = { "tools/", "dist/", ".luacheckrc" }
ignore = {
  "212", -- unused arguments (event handlers, menu callbacks)
}

-- Globals Vendor creates or writes.
globals = {
  "StandingOrdersVendor",
  "StandingOrdersVendorDB",
  "SLASH_SOV1",
  "SlashCmdList",
}

-- WoW Forever (16001) API and frames Vendor reads, plus optional addons (Custodian, VendorFlip, Mechanic).
read_globals = {
  "time", "C_AddOns", "C_Container", "C_Item", "C_Timer", "CreateFrame", "debugprofilestop", "DEFAULT_CHAT_FRAME", "Enum",
  "GameTooltip", "GameTooltip_Hide", "GetAddOnMetadata", "GetCoinTextureString", "GetItemInfo", "GetItemInfoInstant",
  "GetMoney", "GetMoneyString", "InterfaceOptions_AddCategory", "InterfaceOptionsFrame_OpenToCategory",
  "ITEM_QUALITY_COLORS", "LibStub", "MenuUtil", "MerchantFrame", "NUM_BAG_SLOTS", "Settings", "UIErrorsFrame",
  "StandingOrdersVendorSellAllButton", "StandingOrdersVendorUpToButton", "StandingOrdersVendorJunkButton",
  "StandingOrdersQuartermaster", "VendorFlip", "UIParent", "SettingsPanel", "HideUIPanel", "InterfaceOptionsFrame", "UISpecialFrames", "tinsert", "InCombatLockdown",
}
