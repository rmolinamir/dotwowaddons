local _, addon = ...

-- A Forever link identifies a roll with bonus IDs. A Blizzard search uses a
-- different key (item level, itemSuffix). Never substitute one for the other.
local function sameKey(a, b)
    return a
        and b
        and a.itemID == b.itemID
        and (a.itemLevel or 0) == (b.itemLevel or 0)
        and (a.itemSuffix or 0) == (b.itemSuffix or 0)
        and (a.battlePetSpeciesID or 0) == (b.battlePetSpeciesID or 0)
end

local function sorts(field, secondary)
    local order = Enum and Enum.AuctionHouseSortOrder
    if not order then
        return {}
    end
    return {
        { sortOrder = order[field], reverseSort = false },
        { sortOrder = order[secondary], reverseSort = false },
    }
end

local function displayName(link)
    return link and link:match("|h%[(.-)%]|h")
end

local function containsTarget(rows, link)
    local target = addon.tradeKey(link)
    for _, row in ipairs(rows) do
        if row.itemLink and addon.tradeKey(row.itemLink) == target then
            return true
        end
    end
    return false
end

local function candidates(ah, id, link, price)
    local choices = {}
    local name, target = displayName(link), addon.tradeKey(link)
    for _, row in ipairs(ah.GetBrowseResults()) do
        local key = row.itemKey
        if key and key.itemID == id then
            local sample = ah.GetItemKeySampleLink and ah.GetItemKeySampleLink(key)
            if sample and addon.tradeKey(sample) == target then
                return { { key = key, exact = true } }
            end
            local info = ah.GetItemKeyInfo and ah.GetItemKeyInfo(key)
            local named = info and name and info.itemName == name
            -- Name and minimum price help order queries. Neither proves identity.
            choices[#choices + 1] =
                { key = key, score = (named and 2 or 0) + (row.minPrice == price and 1 or 0) }
        end
    end
    table.sort(choices, function(a, b)
        return a.score > b.score
    end)
    return choices
end

-- One player-requested lookup at a time. The scanner owns cancellation and timeout.
function addon.newListingSearch(ah)
    local api = {}
    local id, link, price, awaitingBrowse, active, exact, queued, nextQuery
    local choices = {}

    local function search(key, confirmed)
        active, exact = key, confirmed
        nextQuery = GetServerTime() + 1
        ah.SendSearchQuery(key, sorts("Buyout", "Bid"), true)
    end

    local function nextChoice()
        local choice = table.remove(choices, 1)
        if choice then
            search(choice.key, choice.exact)
        else
            -- Useful for ordinary equipment, but a guessed key cannot prove absence.
            local level = C_Item.GetDetailedItemLevelInfo and C_Item.GetDetailedItemLevelInfo(link)
            search(ah.MakeItemKey(id, level or 0), false)
        end
    end

    local function ready()
        return not ah.IsThrottledMessageSystemReady or ah.IsThrottledMessageSystemReady()
    end

    function api.check(itemID, itemLink, previousKey, cost)
        id, link, price = itemID, itemLink, cost
        if previousKey and previousKey.itemID == id then
            if ready() then
                return search(previousKey, true)
            end
            queued = function()
                search(previousKey, true)
            end
            return
        end
        if link and addon.variant(link) and ah.GetBrowseResults and ah.SendBrowseQuery then
            choices = candidates(ah, id, link, price)
            -- A prior search could have filtered out the selected roll.
            if choices[1] and choices[1].exact then
                return nextChoice()
            end
            local base = C_Item.GetItemNameByID and C_Item.GetItemNameByID(id) or C_Item.GetItemInfo(id)
            if type(base) == "string" and base ~= "" then
                awaitingBrowse = true
                return ah.SendBrowseQuery({ searchString = base, sorts = sorts("Price", "Name") })
            end
        end
        nextChoice()
    end

    function api.browsed()
        if awaitingBrowse then
            choices = candidates(ah, id, link, price)
            if #choices > 0 or (ah.HasFullBrowseResults and ah.HasFullBrowseResults()) then
                awaitingBrowse = false
                queued = nextChoice
            elseif ah.RequestMoreBrowseResults then
                queued = ah.RequestMoreBrowseResults
            end
        end
    end

    function api.tick()
        if not queued or nextQuery and GetServerTime() < nextQuery then
            return
        end
        if not ready() then
            return
        end
        local send = queued
        queued = nil
        -- A rejected query must leave the offer unverified. Never retry a trade.
        pcall(send)
    end

    function api.results(key)
        local rows = {}
        for i = 1, ah.GetNumItemSearchResults(key) do
            local row = ah.GetItemSearchResultInfo(key, i)
            if row and (not row.itemKey or sameKey(key, row.itemKey)) then
                rows[#rows + 1] = row
            end
        end
        return rows
    end

    function api.accepts(key)
        if not sameKey(active, key) then
            return false
        end
        if
            ah.HasFullItemSearchResults
            and not ah.HasFullItemSearchResults(key)
            and ah.RequestMoreItemSearchResults
        then
            queued = function()
                ah.RequestMoreItemSearchResults(key)
            end
            -- This page belongs to the active key. Its positive evidence
            -- can be used while the scanner waits for the rest.
            return false, "partial"
        end
        if not exact and #choices > 0 and not containsTarget(api.results(key), link) then
            active, queued = nil, nextChoice
            return false
        end
        return true
    end

    function api.complete(key, rows)
        if
            not sameKey(active, key)
            or not ah.HasFullItemSearchResults
            or not ah.HasFullItemSearchResults(key)
        then
            return false
        end
        rows = rows or api.results(key)
        return #rows == ah.GetNumItemSearchResults(key) and (exact or link and containsTarget(rows, link))
    end
    return api
end
