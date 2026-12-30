local _, addon = ...

local function previousWins(rules, book, now)
    for _, rule in ipairs(rules) do
        if not rule.paused and rule.kind == "Past wins" then
            return addon.flips.winners(book, now)
        end
    end
    return {}
end

function addon.newWatch(clock, notify)
    local service = { matches = {}, counts = {}, count = 0 }
    local index, owner, lastSound
    local alerts = setmetatable({}, { __mode = "k" })

    -- Scope changes can restore a snapshot. Alert only once for each roll
    -- in that scan. Weak keys let closed auction house visits go.
    local function alert(snapshot, now)
        local seen = alerts[snapshot] or {}
        alerts[snapshot] = seen
        local fresh = false
        for key in pairs(service.matches) do
            if not seen[key] then
                seen[key], fresh = true, true
            end
        end
        if fresh and (not lastSound or now - lastSound >= 3) then
            lastSound = now
            notify()
        end
    end

    function service:clear()
        index, owner, lastSound = nil, nil, nil
        alerts = setmetatable({}, { __mode = "k" })
        self.matches, self.counts, self.count = {}, {}, 0
    end

    function service:observe(book, items, snapshot)
        if owner ~= book then
            self:clear()
            owner = book
        end
        local rules = book and book.watches
        if not rules or not rules[1] then
            index = nil
            self.matches, self.counts, self.count = {}, {}, 0
            return
        end
        local now = clock()
        index = index or addon.newWatchIndex()
        index:update(rules, items, previousWins(rules, book, now))
        self.matches, self.counts, self.count = index.matches, index.counts, index.count
        if snapshot and book.watchSound then
            alert(snapshot, now)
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
