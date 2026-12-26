local addon = {}
assert(loadfile("src/goldmaker/Market/Variant.lua"))("goldmaker", addon)
local wolf = "|cff1eff00|Hitem:123::::::::60:::2:1:12721:1:28:123:|h[Cap of the Wolf]|h|r"
local bear = "item:123::::::::60:::2:1:12722:"
assert(addon.variant(wolf) == "123:12721")
assert(addon.variant(bear) == "123:12722")
assert(not addon.variant("item:123::::::0:42"))
assert(not addon.variant("item:123:::::::42"))
assert(addon.variant("item:123::::::-42:10") == "123:legacy:-42")
assert(addon.variant("item:123::::::::12:::3:2:3524:12721") == "123:12721")
assert(not addon.variant("item:123::::::::12:::3:1:3524"))
assert(not addon.variant("item:123::::::::12:::3:2:12721"))
