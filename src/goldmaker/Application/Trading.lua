local _, addon = ...

local function call(fn, ...)
    if fn then
        local ok, value = pcall(fn, ...)
        if ok then
            return value
        end
    end
    return nil
end

function addon.tradeKey(link)
    return addon.variant(link) or link:match("item:(%d+)")
end

-- The application owns a single review and a single outstanding request.
-- No timer, slash handler or server event can submit a bid.
function addon.newTrading(port, market, changed, purchased)
    local t = { bought = 0, spent = 0 }
    local function report(text)
        t.message = text
        changed()
        return text
    end
    local function ledger()
        local db = market()
        local who = call(port.character)
        if not who then
            return
        end
        db.ledger = db.ledger or {}
        db.ledger[who] = db.ledger[who] or { costs = {}, listings = {}, lost = 0 }
        return db.ledger[who]
    end
    function t:cash()
        return call(port.cash)
    end
    function t:history()
        return ledger()
    end
    function t:discard()
        if self.review and self.review.commodity or self.pending and self.pending.kind == "Quote" then
            self.review, self.pending = nil, nil
            call(port.cancelQuote)
        end
        if self.review and self.review.warning then
            call(port.dismiss)
        end
        self.review = nil
    end
    function t:close()
        self:discard()
        self.pending, self.message = nil, nil
    end
    function t:fail(reason)
        self:discard()
        return report(reason)
    end
    local function prepare(q)
        if t.pending then
            return report("Waiting for server.")
        end
        t:discard()
        local cash = t:cash()
        if not cash or cash < q.charge then
            if q.commodity then
                call(port.cancelQuote)
            end
            return report("Insufficient funds.")
        end
        q.cash = cash
        q.expires = math.min(port.clock() + 15, q.quote and q.quote.expires or math.huge)
        q.market = market()
        t.review = q
        return report("Review transaction.")
    end
    function t:buy(quote, source)
        if
            not quote
            or quote.item.purchased
            or not quote.id
            or quote.id <= 0
            or quote.expires <= port.clock()
        then
            return self:fail("Check this listing again.")
        end
        return prepare({
            kind = "Buy",
            id = quote.id,
            link = quote.link,
            charge = quote.price,
            quote = quote,
            source = source,
        })
    end
    function t:quote(item, count, source)
        if self.pending or self.review then
            return
        end
        if
            not item.commodity
            or not count
            or count < 1
            or count ~= math.floor(count)
            or count > item.available
        then
            return report("Check quantity.")
        end
        local total = item.cost * count
        if not call(port.ready) or (self:cash() or -1) < total then
            return report("Busy or low funds.")
        end
        local q = {
            kind = "Quote",
            id = item.commodity,
            quantity = count,
            charge = total,
            source = source,
            link = item.link,
            timeout = port.clock() + 10,
            commodity = true,
            quote = { item = item },
        }
        self.pending = q
        if not pcall(port.requestQuote, q.id, count) then
            self.pending = nil
            return report("Quote unavailable.")
        end
        if self.pending == q then
            return report("Requesting quote...")
        end
    end
    function t:post(item, duration, price)
        if
            not price
            or price < 1
            or price > 100000000000
            or price ~= math.floor(price)
            or (duration ~= 1 and duration ~= 2 and duration ~= 3)
        then
            return self:fail("Enter a valid buyout.")
        end
        local deposit = call(port.deposit, item, duration)
        if not deposit or deposit < 0 then
            return self:fail("Deposit unavailable.")
        end
        return prepare({
            kind = "Post",
            item = item,
            link = item.link,
            duration = duration,
            charge = deposit,
            price = price,
        })
    end
    function t:cancel(item)
        local cost = call(port.cancelCost, item.id)
        if not cost or cost < 0 then
            return self:fail("Cannot cancel listing.")
        end
        return prepare({
            kind = "Cancel",
            id = item.id,
            link = item.link,
            charge = cost,
            price = item.value,
            bid = item.bid,
            quantity = item.quantity,
        })
    end
    function t:owned()
        local list = {}
        for _, r in ipairs(call(port.owned) or {}) do
            if
                r.status == 0
                and r.auctionID
                and r.itemLink
                and r.quantity
                and r.quantity >= 1
                and r.buyoutAmount
                and r.buyoutAmount > 0
            then
                list[#list + 1] = {
                    key = tostring(r.auctionID),
                    quantity = r.quantity,
                    id = r.auctionID,
                    link = r.itemLink,
                    value = r.buyoutAmount,
                    cost = call(port.cancelCost, r.auctionID),
                    bid = r.bidAmount,
                }
            end
        end
        return list
    end
    function t:query()
        call(port.query)
    end
    function t:bags(duration)
        local list = {}
        local book = ledger()
        local used = {}
        for _, item in ipairs(call(port.bags) or {}) do
            local key = addon.tradeKey(item.link)
            used[key] = (used[key] or 0) + 1
            local purchase = book and book.costs[key] and book.costs[key][used[key]]
            if purchase and (purchase.quantity or 1) ~= (item.quantity or 1) then
                purchase = nil
            end
            item.key = item.guid
            item.cost = purchase and purchase.price
            item.origin = purchase and purchase.source
            item.deposit = call(port.deposit, item, duration)
            list[#list + 1] = item
        end
        return list
    end
    local function valid(q)
        if port.clock() >= q.expires or q.market ~= market() or not call(port.ready) then
            return false
        end
        if (t:cash() or -1) < q.charge then
            return false
        end
        if q.kind == "Buy" then
            if q.commodity then
                return (call(port.quoteTime) or 0) > 0
            end
            return port.clock() < q.quote.expires and call(q.quote.valid) == true
        elseif q.kind == "Post" then
            local item = call(port.slot, q.item.bag, q.item.slot)
            return item
                and item.guid == q.item.guid
                and item.quantity == q.item.quantity
                and item.commodity == q.item.commodity
                and item.link == q.link
                and call(port.deposit, item, q.duration) == q.charge
        end
        for _, row in ipairs(t:owned()) do
            if
                row.id == q.id
                and row.quantity == q.quantity
                and row.link == q.link
                and row.bid == q.bid
                and row.cost == q.charge
                and row.value == q.price
            then
                return true
            end
        end
        return false
    end
    function t:confirm()
        local q = self.review
        if not q or self.pending then
            return
        end
        if not valid(q) then
            return self:fail("Changed or expired. Retry.")
        end
        self.review = nil
        self.pending = q
        q.timeout = port.clock() + 20
        local ok, warning
        if q.kind == "Buy" then
            if q.commodity then
                ok = pcall(port.buyCommodity, q.id, q.quantity)
            else
                ok = pcall(port.buy, q.id, q.charge)
            end
        elseif q.kind == "Post" then
            ok, warning = pcall(port.post, q.item, q.duration, q.price, q.warning)
        else
            ok = pcall(port.cancel, q.id)
        end
        if self.pending ~= q then
            return
        end
        if not ok then
            self.pending = nil
            return report("Request failed.")
        end
        if q.kind == "Post" and warning then
            q.warning = true
            self.review, self.pending = q, nil
            return report("Confirm posting warning.")
        end
        return report("Waiting for server.")
    end
    function t:tick()
        if
            self.review
            and (
                port.clock() >= self.review.expires
                or (self.review.commodity and (call(port.quoteTime) or 0) <= 0)
            )
        then
            self:fail("Review expired.")
        end
        if self.pending and port.clock() >= self.pending.timeout then
            if self.pending.kind == "Quote" then
                self:discard()
            end
            self.pending = nil
            report("Unconfirmed. Check auctions.")
        end
    end
    function t:settle(rows, soldStatus)
        local book = ledger()
        if not book then
            return
        end
        for _, row in ipairs(rows) do
            local listing = book.listings[row.auctionID]
            if listing and row.status == soldStatus and row.bidAmount and row.bidAmount > 0 then
                if market().house ~= "Neutral" then
                    book.proceeds = (book.proceeds or 0) + math.floor(row.bidAmount * 95 / 100)
                end
                book.listings[row.auctionID] = nil
            end
        end
    end
    function t:event(event, id, extra)
        if event == "COMMODITY_PRICE_UNAVAILABLE" or event == "COMMODITY_PURCHASE_FAILED" then
            if self.review and self.review.commodity or self.pending and self.pending.commodity then
                self.pending = nil
                return self:fail("Quote unavailable.")
            end
            return
        end
        if event == "COMMODITY_PRICE_UPDATED" then
            if self.review and self.review.commodity then
                return self:fail("Quote changed. Retry.")
            end
            local quote = self.pending
            if not quote or quote.kind ~= "Quote" then
                return
            end
            self.pending = nil
            if id ~= quote.quote.item.cost or extra ~= quote.charge or (call(port.quoteTime) or 0) <= 0 then
                call(port.cancelQuote)
                return report("Price changed. Retry.")
            end
            quote.kind = "Buy"
            return prepare(quote)
        end
        local q = self.pending
        if event == "AUCTION_HOUSE_AUCTIONS_EXPIRED" or event == "AUCTION_CANCELED" then
            local book = ledger()
            local listing = book and book.listings[id]
            if listing then
                if listing.cost then
                    local key = addon.tradeKey(listing.link)
                    local costs = book.costs[key] or {}
                    book.costs[key] = costs
                    costs[#costs + 1] = listing.cost
                end
                book.lost = book.lost + listing.deposit
                book.listings[id] = nil
            end
        end
        if not q then
            return
        end
        if
            event == "AUCTION_HOUSE_SHOW_ERROR" or (event == "AUCTION_HOUSE_POST_ERROR" and q.kind == "Post")
        then
            self.pending = nil
            return report("Auction error. Check status.")
        end
        if
            q.kind == "Buy"
            and q.id == id
            and (
                (not q.commodity and event == "AUCTION_HOUSE_PURCHASE_COMPLETED")
                or (q.commodity and event == "COMMODITY_PURCHASED" and extra == q.quantity)
            )
        then
            self.bought, self.spent = self.bought + (q.quantity or 1), self.spent + q.charge
            local book = ledger()
            local key = addon.tradeKey(q.link)
            if book and key then
                local costs = book.costs[key] or {}
                book.costs[key] = costs
                costs[#costs + 1] =
                    { price = q.charge / (q.quantity or 1), quantity = q.quantity or 1, source = q.source }
            end
            q.quote.item.purchased = true
            if purchased then
                purchased(q)
            end
            self.pending = nil
            return report("Purchased. Check mail.")
        elseif q.kind == "Post" and event == "AUCTION_HOUSE_AUCTION_CREATED" and id and id > 0 then
            local book = ledger()
            if book then
                book.posted = (book.posted or 0) + 1
                book.listings[id] = { deposit = q.charge, price = q.price, link = q.link }
                local costs = book.costs[addon.tradeKey(q.link)]
                if
                    costs
                    and costs[1]
                    and costs[1].price == q.item.cost
                    and (costs[1].quantity or 1) == (q.item.quantity or 1)
                then
                    book.listings[id].cost = table.remove(costs, 1)
                end
            end
            self.pending = nil
            return report("Auction posted.")
        elseif q.kind == "Cancel" and event == "AUCTION_CANCELED" and q.id == id then
            self.pending = nil
            return report("Auction canceled.")
        end
    end
    return t
end
