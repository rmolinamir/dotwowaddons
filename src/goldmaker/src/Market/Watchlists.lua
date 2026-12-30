local _, addon = ...
local watch = {}
addon.watchlists = watch
watch.kinds = { "Name / suffix", "Any gear", "Gear guide", "BiS picks", "Past wins", "Exact roll" }

function watch.save(book, rule, index)
    if not book then
        return nil, "No character history available."
    end
    if not rule.name:find("%S") then
        return nil, "Give this watch a name."
    end
    if rule.kind == "Name / suffix" and not rule.query:find("[^%s,]") then
        return nil, "Enter a name or suffix."
    end
    if rule.kind == "Exact roll" and not rule.key then
        return nil, "Select a gear roll first."
    end
    if rule.rate > 100 then
        return nil, "Enter a sale rate from 0 to 100."
    end
    book.watches = book.watches or {}
    if not index and #book.watches >= 50 then
        return nil, "Edit or remove a watch before adding more."
    end
    book.watches[index or #book.watches + 1] = rule
    book.watchRevision = (book.watchRevision or 0) + 1
    return true
end

function watch.remove(book, index)
    table.remove(book.watches, index)
    book.watchRevision = (book.watchRevision or 0) + 1
end

function watch.toggle(book, index)
    local rule = book.watches[index]
    rule.paused = not rule.paused
    book.watchRevision = (book.watchRevision or 0) + 1
end

function watch.exact(book, key)
    for index, rule in ipairs(book and book.watches or {}) do
        if rule.kind == "Exact roll" and rule.key == key then
            return index
        end
    end
end

local function contains(text, query)
    if query == "" then
        return true
    end
    text = text:lower()
    for term in query:gmatch("[^,]+") do
        local literal = term:match("^%s*(.-)%s*$")
        if literal ~= "" and text:find(literal:lower(), 1, true) then
            return true
        end
    end
    return false
end

local function buyer(profile, query, picksOnly)
    if not profile then
        return false
    end
    local level = "L" .. profile.level .. " " .. (profile.slot or "") .. " "
    if profile.pick and contains(level .. profile.pick, query) then
        return true
    end
    if profile.raidPick and contains("T1 " .. profile.raidPick, query) then
        return true
    end
    if not picksOnly then
        return contains(
            level
                .. (profile.alternate or "")
                .. " "
                .. (profile.fit or "")
                .. " "
                .. (profile.raidAlternate or ""),
            query
        )
    end
    return false
end

local function turnover(item, minimum)
    if minimum == 0 then
        return true
    end
    local posts = item.posts
    if posts and posts.total >= 5 then
        return posts.sold * 100 >= posts.total * minimum
    end
    local rate = item.reference and item.reference.rate
    return rate and rate >= 100 * minimum
end

function watch.matches(rule, item, winners)
    if
        rule.paused
        or item.purchased
        or not item.cost
        or (rule.cap > 0 and item.cost > rule.cap)
        or (rule.roi > 0 and (not item.roi or item.roi < rule.roi))
        or (item.sales or 0) < rule.sales
        or not turnover(item, rule.rate)
    then
        return false
    end
    if rule.kind == "Exact roll" then
        return rule.key == item.key
    elseif rule.kind == "BiS picks" then
        return buyer(item.gear, rule.query, true)
    elseif rule.kind == "Gear guide" then
        return buyer(item.gear, rule.query) or buyer(item.fit, rule.query)
    elseif rule.kind == "Past wins" and not winners[item.key] then
        return false
    end
    return contains(item.link:match("%[(.-)%]") or item.link, rule.query)
end
