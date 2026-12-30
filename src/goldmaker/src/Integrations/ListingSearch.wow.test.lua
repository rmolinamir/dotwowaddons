describe("the selected gear lookup", function()
    local api, ah, sent, browse, searchName, now, other
    beforeEach(function()
        key.itemID, key.itemLevel, key.itemSuffix = 123, 46, 71
        other = { itemID = 123, itemLevel = 46, itemSuffix = 72 }
        browse, sent, searchName, now = {}, {}, nil, 100
        GetServerTime = function()
            return now
        end
        C_Item.GetItemNameByID = function()
            return "Cap"
        end
        ah = C_AuctionHouse
        ah.SendBrowseQuery = function(query)
            searchName = query.searchString
        end
        ah.GetBrowseResults = function()
            return browse
        end
        ah.SendSearchQuery = function(query, _, separate)
            assert(separate)
            sent[#sent + 1] = query
        end
        ah.HasFullItemSearchResults = function()
            return true
        end
        api = addon.newListingSearch(ah)
    end)

    it("uses the exact browse key when the client supplies a matching link", function()
        browse = { { itemKey = other }, { itemKey = key } }
        ah.GetItemKeySampleLink = function(k)
            return k == key and wolf or bear
        end
        api.check(123, wolf)
        expect(searchName).toBeNil()
        expect(sent[1]).toBe(key)
        expect(api.accepts(other)).toBeFalsy()
        expect(api.accepts(key)).toBeTruthy()
        expect(api.complete(key)).toBeTruthy()
    end)

    it("waits for an unthrottled search after a browse by base name", function()
        api.check(123, wolf, nil, 50)
        expect(searchName).toBe("Cap")
        ah.IsThrottledMessageSystemReady = function()
            return false
        end
        browse = { { itemKey = other, minPrice = 10 }, { itemKey = key, minPrice = 50 } }
        api.browsed()
        api.tick()
        expect(#sent).toBe(0)
        ah.IsThrottledMessageSystemReady = function()
            return true
        end
        api.tick()
        expect(sent[1]).toBe(key)
        expect(api.accepts({ itemID = 123, itemSuffix = 71, itemLevel = 30 })).toBeFalsy()
    end)

    it("refreshes a previous browse that has only a different roll of the item", function()
        browse = { { itemKey = other, minPrice = 50 } }
        ah.GetItemKeySampleLink = function(k)
            return k == key and wolf or bear
        end
        api.check(123, wolf, nil, 50)
        expect(searchName).toBe("Cap")
        expect(#sent).toBe(0)
        browse[2] = { itemKey = key, minPrice = 50 }
        api.browsed()
        api.tick()
        expect(sent[1]).toBe(key)
    end)

    it("continues with the next key if the first one contains a different roll", function()
        browse = { { itemKey = key, minPrice = 30 }, { itemKey = other, minPrice = 60 } }
        api.check(123, wolf, nil, 30)
        api.browsed()
        api.tick()
        rows = { auction(bear, 1, 30) }
        expect(api.accepts(key)).toBeFalsy()
        api.tick()
        expect(#sent).toBe(1)
        now = now + 1
        api.tick()
        expect(sent[2]).toBe(other)
        expect(api.accepts(key)).toBeFalsy()
    end)

    it("requests another browse page when the first page lacks the selected item", function()
        local requests = 0
        ah.RequestMoreBrowseResults = function()
            requests = requests + 1
        end
        ah.HasFullBrowseResults = function()
            return false
        end
        api.check(123, wolf)
        browse = { { itemKey = { itemID = 456 } } }
        api.browsed()
        api.tick()
        expect(requests).toBe(1)
        expect(#sent).toBe(0)
        browse[2] = { itemKey = key }
        api.browsed()
        api.tick()
        expect(sent[1]).toBe(key)
    end)

    it("refuses to infer a missing listing from the display name alone", function()
        browse = { { itemKey = key } }
        ah.GetItemKeyInfo = function()
            return { itemName = "Cap of the Wolf" }
        end
        api.check(123, wolf)
        api.browsed()
        api.tick()
        expect(api.accepts(key)).toBeTruthy()
        expect(api.complete(key)).toBeFalsy()
    end)

    it("requests the next page before reporting the offer absent", function()
        api.check(123, wolf, key)
        local requested
        ah.HasFullItemSearchResults = function()
            return requested ~= nil
        end
        ah.RequestMoreItemSearchResults = function(k)
            requested = k
        end
        local _, unrelated = api.accepts(other)
        expect(unrelated).toBeNil()
        local ready, state = api.accepts(key)
        expect(ready).toBeFalsy()
        expect(state).toBe("partial")
        now = now + 1
        api.tick()
        expect(requested).toBe(key)
        expect(api.accepts(key)).toBeTruthy()
        expect(api.complete(key)).toBeTruthy()
    end)

    it("retains the listing when a result row is still loading", function()
        api.check(123, wolf, key)
        ah.GetNumItemSearchResults = function()
            return 1
        end
        expect(api.accepts(key)).toBeTruthy()
        expect(api.complete(key)).toBeFalsy()
    end)

    it("cannot retire an offer if a result belongs to another key", function()
        api.check(123, wolf, key)
        rows = { auction(bear, 1, 50) }
        rows[1].itemKey = other
        local found = api.results(key)
        expect(#found).toBe(0)
        expect(api.complete(key, found)).toBeFalsy()
    end)

    it("treats an item-level fallback as unverified until the link matches", function()
        ah.SendBrowseQuery = nil
        C_Item.GetDetailedItemLevelInfo = function(link)
            expect(link).toBe(wolf)
            return 46
        end
        ah.MakeItemKey = function(id, level)
            expect(id).toBe(123)
            expect(level).toBe(46)
            return key
        end
        api.check(123, wolf)
        expect(api.accepts(key)).toBeTruthy()
        expect(api.complete(key)).toBeFalsy()
        rows = { auction(wolf, 1, 400) }
        expect(api.accepts(key)).toBeTruthy()
        expect(api.complete(key)).toBeTruthy()
    end)
end)
