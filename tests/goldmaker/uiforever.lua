-- Simulator-only fixture. Append after Main.lua in a disposable preview ZIP.
local _, addon = ...
local db = { items = {}, day = 100, house = "Horde" }
addon.market = function()
    return db
end
local rows = {}
local suffixes = {
    "Shadow Wrath",
    "the Eagle",
    "Intellect",
    "the Whale",
    "the Falcon",
    "the Owl",
    "Healing",
    "the Monkey",
}
for i, name in ipairs(suffixes) do
    local link = ("|cff1eff00|Hitem:15283::::::::60:::2:1:%d|h[Lunar Wand of %s]|h|r"):format(12720 + i, name)
    local cost = ({ 65099, 12000, 9600, 17500, 8900, 28000, 11000, 12500 })[i]
    local value = ({ 366430, 31500, 11100, 8700, 13800, 19500, 30000, 15700 })[i]
    local row = { auctionID = i, quantity = 1, itemLink = link, buyoutAmount = cost }
    rows[i] = row
    local key = addon.observe(db, row)
    for j = 1, (i == 3 and 1 or 5) do
        addon.sale(db, key, value + (j - 3) * 50, i * 100 + j, link)
    end
end
addon.opportunities = addon.newOpportunities({
    search = function()
        return { rows = rows, count = #rows, missing = 0 }
    end,
    vendor = function()
        return 12500
    end,
    reference = function()
        return { price = 71000 }
    end,
    lows = function()
        return { [97] = 31000, [98] = 32500, [99] = 33500 }
    end,
})
-- Stand-in for the account-gated auction frame with Blizzard's 800 x 538 dimensions.
local host = addon.widgets.box(UIParent, nil, nil, 800, 538, true)
host:SetPoint("CENTER")
local label = addon.widgets.text(host, 345, 10, 200, "GameFontNormal")
label:SetText("Auction House")
local close = CreateFrame("Button", nil, host, "UIPanelCloseButton")
close:SetPoint("TOPRIGHT", -4, -2)
function addon.auctionFrame()
    return host
end
addon.auctionWindow(true)

-- Drive the same scanner and panel as the game, replacing only the network and item cache.
addon.house = "Horde"
local gear = {
    {
        itemLink = "|cff1eff00|Hitem:9876::::::::60:::2:1:12721|h[Travel Boots of the Bear]|h|r",
        quantity = 1,
        buyoutAmount = 3000,
        vendor = 9200,
    },
    { itemLink = rows[1].itemLink, quantity = 1, buyoutAmount = 65099, vendor = 2400 },
    { itemLink = rows[2].itemLink, quantity = 1, buyoutAmount = 12000, vendor = 13100 },
}
function addon.replication()
    return {
        request = function()
            addon.scan:received()
        end,
        count = function()
            return #gear
        end,
        read = function(index)
            return gear[index + 1]
        end,
        check = function(id)
            addon.scan:searched({ itemID = id })
        end,
        results = function()
            return gear
        end,
    }
end
