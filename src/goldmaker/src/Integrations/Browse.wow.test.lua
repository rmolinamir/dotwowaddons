describe("Shift-clicking a Goldmaker row", function()
    local query, searches

    beforeEach(function()
        query, searches = nil, 0
        addon.house = "Horde"
        C_Item.GetItemNameByID = function(id)
            expect(id).toBe(123)
            return "Cap"
        end
        C_AuctionHouse.IsThrottledMessageSystemReady = function()
            return true
        end
        AuctionHouseFrame = {
            IsVisible = function()
                return true
            end,
            SetSearchText = function(_, name)
                query = name
                return true
            end,
            SearchBar = {
                StartSearch = function()
                    searches = searches + 1
                end,
            },
        }
    end)

    it("searches for the localized base name to show all suffixes", function()
        addon.browseLink(wolf)
        expect(query).toBe("Cap")
        expect(searches).toBe(1)
    end)

    it("uses the displayed item name when the base name is not cached", function()
        C_Item.GetItemNameByID = function() end
        addon.browseLink(wolf)
        expect(query).toBe("Cap of the Wolf")
    end)

    it("leaves the name in the search box while Blizzard throttles requests", function()
        C_AuctionHouse.IsThrottledMessageSystemReady = function()
            return false
        end
        addon.browseLink(wolf)
        expect(query).toBe("Cap")
        expect(searches).toBe(0)
    end)

    it("never searches stale text when the active tab rejects the name", function()
        AuctionHouseFrame.SetSearchText = function()
            return false
        end
        addon.browseLink(wolf)
        expect(searches).toBe(0)
    end)

    it("respects Blizzard's disabled Search button", function()
        AuctionHouseFrame.SearchBar.SearchButton = {
            IsEnabled = function()
                return false
            end,
        }
        addon.browseLink(wolf)
        expect(query).toBe("Cap")
        expect(searches).toBe(0)
    end)

    it("preserves an open chat link instead of starting a search", function()
        IsShiftKeyDown = function()
            return true
        end
        local inserted
        ChatFrameUtil = {
            GetActiveWindow = function()
                return {}
            end,
            InsertLink = function(link)
                inserted = link
            end,
        }
        addon.browseLink(wolf)
        expect(inserted).toBe(wolf)
        expect(query).toBeNil()
    end)

    it("ignores clicks while editing a filter", function()
        GetCurrentKeyBoardFocus = function()
            return {}
        end
        addon.browseLink(wolf)
        expect(query).toBeNil()
    end)

    it("does not interfere with an active price check", function()
        addon.scan.checking = true
        addon.browseLink(wolf)
        expect(query).toBeNil()
    end)

    it("does not change the search during review", function()
        addon.trading.review = {}
        addon.browseLink(wolf)
        expect(query).toBeNil()
    end)

    it("does nothing if Blizzard's auction window is unavailable", function()
        AuctionHouseFrame = nil
        addon.browseLink(wolf)
        expect(searches).toBe(0)
    end)
end)
