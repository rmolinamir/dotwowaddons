describe("merchant stock", function()
    beforeEach(function()
        GetMerchantNumItems = function()
            return 1
        end
    end)

    it("works without a merchant API", function()
        expect(addon.merchantOffer(1)).toBeNil()
    end)

    it("ignores a missing slot", function()
        C_MerchantFrame = { GetItemInfo = function() end }
        GetMerchantItemLink = function()
            error("empty slot")
        end
        expect(addon.merchantOffer(1)).toBeNil()
    end)

    local function stock(binding)
        local item = { isPurchasable = true, price = 50, stackCount = 5, numAvailable = -1 }
        C_MerchantFrame = {
            GetItemInfo = function()
                return item
            end,
        }
        GetMerchantItemLink = function()
            return "item:42"
        end
        C_Item.GetItemInfo = function()
            return "Thread", "item:42", 1, 1, 1, "", "", 20, "", 0, 1, 0, 0, binding
        end
        return item
    end

    it("reads the displayed price for all five units", function()
        stock(0)
        local offer = addon.merchantOffer(1)
        expect(offer.units).toBe(5)
        expect(offer.cost).toBe(50)
    end)

    it("reports the same bundle estimate in chat without buying", function()
        stock(0)
        addon.scan.latest = { house = faction, at = GetServerTime(), asks = { ["42"] = 25 } }
        run("merchant 1", "+0g 0s 68c")
        run("merchant 2", "No merchant estimate")
    end)

    it("excludes purchases that require tokens", function()
        stock(0).hasExtendedCost = true
        expect(addon.merchantOffer(1)).toBeNil()
    end)

    it("excludes currency rewards", function()
        stock(0).currencyID = 12
        expect(addon.merchantOffer(1)).toBeNil()
    end)

    it("ignores sold out items", function()
        stock(0).numAvailable = 0
        expect(addon.merchantOffer(1)).toBeNil()
    end)

    it("ignores items that bind on pickup", function()
        stock(1)
        expect(addon.merchantOffer(1)).toBeNil()
    end)

    it("waits for the binding information", function()
        stock(nil)
        expect(addon.merchantOffer(1)).toBeNil()
    end)
end)
