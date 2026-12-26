-- Loaded into a fresh Lua 5.1 environment for each integration suite.
day, realm, faction = 100, "Test", "Horde"
function GetServerTime()
    return day * 86400
end
function GetCurrentRegion()
    return 1
end
function GetRealmName()
    return realm
end
function UnitFactionGroup()
    return faction
end
addon, frame, registered, output = {}, {}, {}, {}
function CreateFrame()
    return frame
end
function frame:RegisterEvent(event)
    registered[event] = true
end
function frame:SetScript(name, fn)
    self[name] = fn
end
SlashCmdList = {}
function print(line)
    output[#output + 1] = line
end
for file in io.lines("src/goldmaker/goldmaker.toc") do
    if file:match("%.lua$") then
        assert(loadfile("src/goldmaker/" .. file))("goldmaker", addon)
    end
end
function auction(link, qty, cost)
    return { itemLink = link, quantity = qty, buyoutAmount = cost }
end
rows = {}
key = {}
C_AuctionHouse = {
    GetNumItemSearchResults = function(k)
        assert(k == key)
        return #rows
    end,
    GetItemSearchResultInfo = function(k, i)
        assert(k == key)
        return rows[i]
    end,
}
C_Item = {
    GetItemInfo = function(link)
        if link ~= "cold" then
            return link, link, 0, 0, 0, "", "", 1, "", 0, 51
        end
    end,
}
wolf = "|cff1eff00|Hitem:123::::::::60:::2:1:12721:1:28:123:|h[Cap of the Wolf]|h|r"
bear = "item:123::::::::60:::2:1:12722:"
function run(cmd, expected)
    output = {}
    SlashCmdList.GOLDMAKER(cmd)
    local log = table.concat(output, " ")
    assert(log:find(expected, 1, true), log)
    return log
end
