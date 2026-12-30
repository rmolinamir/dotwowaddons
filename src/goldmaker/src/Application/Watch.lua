local _, addon = ...

-- Re-evaluate only when the market or the saved rules change. Reading the
-- count, selecting rows and paging do not rescan thousands of auctions.
function addon.newWatch(clock, notify)
    local service = { matches = {}, counts = {}, count = 0 }
    local alerts = setmetatable({}, { __mode = "k" })
    local previous, owner, lastSound
    local cache, revision = {}, nil

    -- Repricing can change the return in place. Other valuation changes
    -- replace the offer. Weak keys let old results go as the scan advances.
    local function matchingRules(book, item, winners)
        local entry = cache[item]
        if entry and entry.roi == item.roi and entry.winner == winners[item.key] then
            return entry
        end
        entry = { roi = item.roi, winner = winners[item.key] }
        for index, rule in ipairs(book.watches) do
            if addon.watchlists.matches(rule, item, winners) then
                entry[#entry + 1] = index
            end
        end
        cache[item] = entry
        return entry
    end

    function service:observe(book, items, snapshot)
        local changed = previous ~= snapshot or book ~= owner
        if book ~= owner then
            alerts = setmetatable({}, { __mode = "k" })
            lastSound = nil
        end
        previous, owner = snapshot, book
        self.matches, self.counts, self.count = {}, {}, 0
        if not book or not book.watches or not book.watches[1] then
            return
        end
        if changed or revision ~= book.watchRevision then
            cache = setmetatable({}, { __mode = "k" })
            revision = book.watchRevision
        end
        -- Keep alert history when switching to Last search and back or
        -- returning to the previous snapshot after stopping a scan.
        local seen
        if snapshot then
            seen = alerts[snapshot] or {}
            alerts[snapshot] = seen
        end
        local now = clock()
        local winners = {}
        for _, rule in ipairs(book.watches) do
            if not rule.paused and rule.kind == "Past wins" then
                winners = addon.flips.winners(book, now)
                break
            end
        end
        local fresh = false
        for _, item in ipairs(items) do
            if not item.purchased then
                local indices = matchingRules(book, item, winners)
                for _, index in ipairs(indices) do
                    self.counts[index] = (self.counts[index] or 0) + 1
                    if not self.matches[item.key] then
                        self.matches[item.key] = book.watches[index].name
                        self.count = self.count + 1
                    end
                    if seen and not seen[item.key] then
                        fresh, seen[item.key] = true, true
                    end
                end
            end
        end
        if fresh and book.watchSound and (not lastSound or now - lastSound >= 3) then
            lastSound = now
            notify()
        end
    end

    function service:update(source)
        local scan = addon.scan
        local book = addon.trading:history()
        local snapshot = scan.show and (scan.preview or scan.data)
        if not source and book and book.watches and book.watches[1] then
            local view = addon.results("suffix")
            source = view and view.items
        end
        self:observe(book, source or {}, snapshot and snapshot.comparisons)
    end

    return service
end
