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

local function purchaseMatches(request, event, id, quantity)
    if request.kind ~= "Buy" or request.id ~= id then
        return false
    end
    if request.commodity then
        return event == "COMMODITY_PURCHASED" and quantity == request.quantity
    end
    return event == "AUCTION_HOUSE_PURCHASE_COMPLETED"
end

-- Creation events carry only an ID and can come from another auction window.
local function postedAuction(request, rows, soldStatus)
    local listing = addon.postedListing(request)
    local match
    for _, row in ipairs(rows) do
        if request.created[row.auctionID] and addon.matchesPost(row, listing, soldStatus) then
            if match and match.auctionID ~= row.auctionID then
                -- A later disappearance cannot tell us which listing was ours.
                request.ambiguous = true
                return nil
            end
            match = row
        end
    end
    return match
end

-- The application owns a single review and a single outstanding request.
-- No timer, slash handler or server event can submit a bid.
---@param port DottraderTradingPort
function addon.newTrading(port, market, changed, purchased, recheck)
    local trading = { bought = 0, spent = 0 }
    -- The character ledger identifies a market and buyer. Keep the shortcut
    -- outside the ledger so it vanishes on reload with the rest of the session.
    local vendorMaterials = {}
    local function report(text)
        trading.message = text
        changed()
        return text
    end
    function trading:cash()
        return call(port.cash)
    end
    function trading:history()
        return addon.ledger.forCharacter(market(), call(port.character))
    end
    function trading:lastVendorMaterial()
        if next(vendorMaterials) then
            local item = vendorMaterials[self:history()]
            if item then
                return { commodity = item.commodity, link = item.link }
            end
        end
    end
    function trading:discard()
        if self.review and self.review.commodity or self.pending and self.pending.kind == "Quote" then
            self.review, self.pending = nil, nil
            call(port.cancelQuote)
        end
        if self.review and self.review.warning then
            call(port.dismiss)
        end
        self.review = nil
    end
    local function clearPending()
        local request = trading.pending
        trading.pending = nil
        if request and request.kind == "Post" then
            addon.releaseSales(request)
        end
    end
    function trading:close()
        self:discard()
        clearPending()
        self.message = nil
    end
    function trading:fail(reason)
        self:discard()
        return report(reason)
    end
    local function prepare(request)
        if trading.pending then
            return report("Waiting for server.")
        end
        trading:discard()
        local cash = trading:cash()
        if not cash or cash < request.charge then
            if request.commodity then
                call(port.cancelQuote)
            end
            return report("Insufficient funds.")
        end
        if request.kind == "Buy" then
            request.existing = addon.ledger.existing(request.link, call(port.bags))
            if request.source == "vendor" then
                local price = request.vendor or call(port.vendor, request.link) or request.quote.item.value
                request.vendorPayout = price and price * (request.quantity or 1)
            end
        end
        request.cash = cash
        request.expires = math.min(port.clock() + 15, request.quote and request.quote.expires or math.huge)
        request.market = market()
        trading.review = request
        return report("Review transaction.")
    end
    function trading:buy(quote, source)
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
            plan = addon.resalePlan(quote, port.clock()),
            vendor = call(port.vendor, quote.link),
            source = source,
        })
    end
    function trading:quote(item, count, source)
        if self.pending or self.review then
            return
        end
        if
            item.purchased
            or not item.commodity
            or not count
            or count < 1
            or count ~= math.floor(count)
            or count > 999999
        then
            return report("Check quantity.")
        end
        local sweep
        if count > item.available then
            if source == "vendor" then
                sweep = addon.vendorSweep(item, self:cash(), port.clock(), count)
            end
            if not sweep then
                return report("Check quantity.")
            end
        end
        local total = sweep and sweep.spend or item.cost * count
        if not call(port.ready) or (self:cash() or -1) < total then
            return report("Busy or low funds.")
        end
        local request = {
            kind = "Quote",
            sweep = sweep,
            id = item.commodity,
            quantity = count,
            charge = total,
            source = source,
            link = item.link,
            timeout = port.clock() + 10,
            commodity = true,
            quote = { item = item },
        }
        self.pending = request
        if not pcall(port.requestQuote, request.id, count) then
            self.pending = nil
            return report("Quote unavailable.")
        end
        if self.pending == request then
            return report("Requesting quote...")
        end
    end
    function trading:post(item, duration, price)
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
    function trading:cancel(item)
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
    function trading:owned()
        local list = {}
        local book = self:history()
        for _, row in ipairs(call(port.owned) or {}) do
            addon.ledger.observeQuantity(book, row)
            if
                row.status == 0
                and row.auctionID
                and row.itemLink
                and row.quantity
                and row.quantity >= 1
                and row.buyoutAmount
                and row.buyoutAmount > 0
            then
                list[#list + 1] = {
                    key = tostring(row.auctionID),
                    quantity = row.quantity,
                    id = row.auctionID,
                    link = row.itemLink,
                    value = row.buyoutAmount,
                    cost = call(port.cancelCost, row.auctionID),
                    bid = row.bidAmount,
                }
            end
        end
        return list
    end
    function trading:query()
        call(port.query)
    end
    local assignments = {}
    function trading:bags(duration)
        local list = call(port.bags) or {}
        local now = call(port.clock)
        assignments = addon.ledger.matchLots(self:history(), list, assignments)
        for _, item in ipairs(list) do
            local lot = assignments[item.guid]
            item.key = item.guid
            item.costRecord = lot
            item.cost = lot and lot.price
            -- Older saved purchases carry only a price per unit.
            item.paid = lot and (lot.paid or (lot.price and lot.price * (item.quantity or 1)))
            item.origin = lot and lot.source
            item.plan = lot and lot.plan
            item.planAge = item.plan and now and item.plan.at and now - item.plan.at
            item.vendor = call(port.vendor, item.link)
            item.charges = lot and lot.charges
            item.unknownFee = lot and lot.unknownFee
            item.deposit = call(port.deposit, item, duration)
        end
        return list
    end
    local function valid(request)
        if port.clock() >= request.expires or request.market ~= market() or not call(port.ready) then
            return false
        end
        if (trading:cash() or -1) < request.charge then
            return false
        end
        if request.kind == "Buy" then
            if request.commodity then
                if request.sweep and call(port.vendor, request.link) ~= request.quote.item.value then
                    return false
                end
                return (call(port.quoteTime) or 0) > 0
            end
            if port.clock() >= request.quote.expires then
                return false
            end
            local present = call(request.quote.valid)
            return present == true, present == false
        elseif request.kind == "Post" then
            local item = call(port.slot, request.item.bag, request.item.slot)
            return item
                and item.guid == request.item.guid
                and item.quantity == request.item.quantity
                and item.commodity == request.item.commodity
                and item.link == request.link
                and call(port.deposit, item, request.duration) == request.charge
        end
        for _, row in ipairs(trading:owned()) do
            if
                row.id == request.id
                and row.quantity == request.quantity
                and row.link == request.link
                and row.bid == request.bid
                and row.cost == request.charge
                and row.value == request.price
            then
                return true
            end
        end
        return false
    end
    -- Recheck only the reviewed listing. An error by itself proves neither a
    -- sale nor a disappearance, and this callback can never resubmit the bid.
    local function failedPurchase(request, reason, auctionError)
        local message = report(reason)
        if recheck and request.kind == "Buy" and not request.commodity then
            recheck(request.quote, auctionError)
        end
        return message
    end

    function trading:confirm()
        local request = self.review
        if not request or self.pending then
            return
        end
        local allowed, listingChanged = valid(request)
        if listingChanged then
            self:discard()
            return failedPurchase(request, "Listing changed. Check again.")
        end
        if not allowed then
            return self:fail("Changed or expired. Retry.")
        end
        self.review = nil
        self.pending = request
        request.timeout = port.clock() + 20
        local ok, warning
        if request.kind == "Buy" then
            if request.commodity then
                ok = pcall(port.buyCommodity, request.id, request.quantity)
            else
                ok = pcall(port.buy, request.id, request.charge)
            end
        elseif request.kind == "Post" then
            request.created, request.queried, request.ambiguous = {}, false, false
            ok, warning = pcall(port.post, request.item, request.duration, request.price, request.warning)
        else
            ok = pcall(port.cancel, request.id)
        end
        -- A synchronous server event may already have settled the request.
        if self.pending ~= request then
            return
        end
        if not ok then
            clearPending()
            return failedPurchase(request, "Request failed.")
        end
        if request.kind == "Post" and warning then
            request.warning = true
            self.review, self.pending = request, nil
            return report("Confirm posting warning.")
        end
        return report("Waiting for server.")
    end
    function trading:tick()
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
            clearPending()
            report("Unconfirmed. Check auctions.")
        end
    end
    local function reconcilePost(rows, book, soldStatus)
        local request = trading.pending
        if not request or request.kind ~= "Post" or request.market ~= market() then
            return
        end
        if port.clock() >= request.timeout then
            return trading:tick()
        end
        if request.ambiguous then
            return
        end
        local row = postedAuction(request, rows, soldStatus)
        if not row or (book and book.listings[row.auctionID]) then
            return
        end
        if book then
            addon.ledger.post(book, row.auctionID, request, row.itemKey, port.clock())
        end
        clearPending()
        return report("Auction posted.")
    end

    function trading:settle(rows, soldStatus)
        local book = self:history()
        local db = market()
        local post = self.pending
        if post and post.kind == "Post" and post.market == db then
            -- Owned rows can arrive before the creation ID.
            post.soldStatus = soldStatus
        else
            post = nil
        end
        local result = reconcilePost(rows, book, soldStatus)
        if soldStatus then
            addon.recordOwned(db, rows, soldStatus, book, self.pending == post and post or nil, port.clock())
        end
        return result
    end

    local function receiveQuote(unitPrice, total)
        if trading.review and trading.review.commodity then
            return trading:fail("Quote changed. Retry.")
        end
        local request = trading.pending
        if not request or request.kind ~= "Quote" then
            return
        end
        trading.pending = nil
        local item = request.quote.item
        local validUnit = unitPrice == item.cost
        if request.sweep then
            -- The quote identifies the total, not each seller. The unit
            -- field can be the rounded average of several price levels.
            local checked = addon.vendorSweep(item, trading:cash(), port.clock(), request.quantity)
            validUnit = checked
                and checked.spend == request.charge
                and type(unitPrice) == "number"
                and unitPrice >= item.cost
                and unitPrice <= request.sweep.highest
                and call(port.vendor, request.link) == item.value
        end
        if not validUnit or total ~= request.charge or (call(port.quoteTime) or 0) <= 0 then
            call(port.cancelQuote)
            return report("Price changed. Retry.")
        end
        request.kind = "Buy"
        return prepare(request)
    end

    local function recordPurchase(request)
        trading.bought = trading.bought + (request.quantity or 1)
        trading.spent = trading.spent + request.charge
        local book = trading:history()
        if book then
            addon.ledger.purchase(book, request, port.clock())
            if request.source == "vendor" and request.commodity then
                vendorMaterials[book] = { commodity = request.id, link = request.link }
            end
        end
        request.quote.item.purchased = true
        if purchased then
            purchased(request)
        end
    end

    function trading:event(event, id, extra)
        if event == "COMMODITY_PRICE_UNAVAILABLE" or event == "COMMODITY_PURCHASE_FAILED" then
            if self.review and self.review.commodity or self.pending and self.pending.commodity then
                self.pending = nil
                return self:fail("Quote unavailable.")
            end
            return
        end
        if event == "COMMODITY_PRICE_UPDATED" then
            return receiveQuote(id, extra)
        end

        -- A listing can expire or be canceled outside this panel.
        local request = self.pending
        if event == "AUCTION_HOUSE_AUCTIONS_EXPIRED" or event == "AUCTION_CANCELED" then
            local book = self:history()
            if book then
                local expired = event == "AUCTION_HOUSE_AUCTIONS_EXPIRED"
                local fee
                if
                    not expired
                    and request
                    and request.kind == "Cancel"
                    and request.id == id
                    and request.market == market()
                then
                    fee = request.charge
                end
                addon.ledger.returnListing(book, id, expired and market().day or nil, fee, port.clock())
            end
        end
        if not request then
            return
        end
        if
            event == "AUCTION_HOUSE_SHOW_ERROR"
            or (event == "AUCTION_HOUSE_POST_ERROR" and request.kind == "Post")
        then
            clearPending()
            return failedPurchase(request, "Auction error. Check status.", id)
        end
        if purchaseMatches(request, event, id, extra) then
            recordPurchase(request)
            self.pending = nil
            return report("Purchased. Check mail.")
        elseif request.kind == "Post" and event == "AUCTION_HOUSE_AUCTION_CREATED" and id and id > 0 then
            if request.created[id] then
                return
            end
            request.created[id] = true
            addon.reservePost(request.market, id)
            local rows = call(port.owned) or {}
            local result = self:settle(rows, request.soldStatus)
            if self.pending == request and not request.queried then
                request.queried = true
                self:query()
            end
            return result
        elseif request.kind == "Cancel" and event == "AUCTION_CANCELED" and request.id == id then
            self.pending = nil
            return report("Auction canceled.")
        end
    end
    return trading
end
