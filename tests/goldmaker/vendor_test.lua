rows = {
    auction("small", 1, 50),
    auction("best", 2, 98),
    auction("mine", 3, 1),
    auction("alt", 3, 1),
    auction("cold", 1, 1),
}
rows[3].containsOwnerItem = true
rows[4].containsAccountItem = true
assert(registered.ITEM_SEARCH_RESULTS_UPDATED and registered.AUCTION_HOUSE_CLOSED)
run("", "Open an individual")
frame:OnEvent("ITEM_SEARCH_RESULTS_UPDATED", key)
run("", "best x2 | Buyout 0g 0s 98c | Vendor profit 0g 0s 4c")
run("", "1 incomplete")
rows = { auction("even", 2, 102) }
run("", "No vendor profit")
rows = {}
run("", "No item listings")
frame:OnEvent("AUCTION_HOUSE_CLOSED")
run("", "Open an individual")
C_Item = nil
run("", "unavailable")
