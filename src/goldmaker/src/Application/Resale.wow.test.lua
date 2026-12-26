describe("merchant resale after a scan", function()
    local function review(house, age, link)
        local scan = { resale = { house = house, at = GetServerTime() - age, asks = { ["42"] = 25 } } }
        return addon.newResale(function()
            return { link = link or "item:42", units = 5, cost = 50 }
        end, scan, UnitFactionGroup, GetServerTime)(1)
    end

    it("uses the age of the scan and the cost of the bundle", function()
        local quote = review("Horde", 123)
        expect(quote.minutes).toBe(2)
        expect(quote.margin).toBe(68)
    end)

    it("rejects an hour-old scan", function()
        expect(review("Horde", 3600)).toBeNil()
    end)

    it("rejects the opposite faction", function()
        expect(review("Alliance", 0)).toBeNil()
    end)

    it("never assumes the faction fee at a neutral house", function()
        faction = "Neutral"
        expect(review("Neutral", 0)).toBeNil()
    end)

    it("keeps a variant separate from its base item", function()
        expect(review("Horde", 0, "item:42::::::::60:::2:1:12721:")).toBeNil()
    end)

    it("keeps the cheapest recipe after closing without changing the auction lists", function()
        local ah = C_AuctionHouse
        ah.ReplicateItems = function() end
        ah.GetNumReplicateItems = function()
            return 2
        end
        ah.MakeItemKey = function()
            return {}
        end
        ah.GetItemKeyInfo = function()
            return { isCommodity = false }
        end
        ah.GetReplicateItemLink = function()
            return "item:42"
        end
        ah.GetReplicateItemInfo = function(index)
            return nil, nil, 1, nil, nil, nil, nil, nil, nil, 50 - index * 25, nil, nil, nil, nil, nil, 0, 42
        end
        C_Item.GetItemInfoInstant = function()
            return 42, nil, nil, ""
        end
        frame:OnEvent("AUCTION_HOUSE_SHOW")
        addon.scan:start()
        frame:OnEvent("REPLICATE_ITEM_LIST_UPDATE")
        addon.scan:tick()
        expect(addon.scan.resale).toBeNil()
        addon.scan:tick()
        expect(#addon.scan.data.materials).toBe(0)
        expect(#addon.scan.data.vendor).toBe(0)
        frame:OnEvent("AUCTION_HOUSE_CLOSED")
        expect(addon.scan.data).toBeNil()
        expect(addon.scan.resale.asks["42"]).toBe(25)
    end)
end)
