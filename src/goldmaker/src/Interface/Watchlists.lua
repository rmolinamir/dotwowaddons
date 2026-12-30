local _, addon = ...
local W = addon.widgets
local rules = addon.watchlists

local function editor(parent, done)
    local form = W.page(parent)
    local index, key, paused, kind
    W.text(form, 26, 79, 300, "GameFontNormal"):SetText("Watch name")
    local name = W.input(form, 26, 101, 430, 60, false)
    W.text(form, 482, 79, 255, "GameFontNormal"):SetText("Match by  •  click to change")
    local change, hint, query, example
    local hints = {
        "Match any part of the item name. Try Frozen Wrath, Shadow Wrath.",
        "All suffix gear. Optionally narrow by name.",
        "Match a build, slot or level. Try Frost Mage, L40.",
        "Match named leveling or raid picks. Optionally narrow by build.",
        "Exact rolls with a profitable flip in the last 30 days. Optionally narrow by name.",
        "This exact item and suffix, even when the price changes.",
    }
    local function selectKind(i)
        kind = i
        change:SetText(rules.kinds[i])
        hint:SetText(hints[i])
        query:SetShown(i ~= #rules.kinds)
        example:SetText(
            i == #rules.kinds and "Leave numeric limits at zero to watch this roll at any price."
                or "Separate alternatives with commas. Leave numeric limits at zero to ignore them."
        )
    end
    change = W.button(form, 482, 101, 265, "", function()
        selectKind(kind % (key and #rules.kinds or #rules.kinds - 1) + 1)
    end)
    hint = W.text(form, 26, 150, 721, "GameFontHighlight")
    query = W.input(form, 26, 172, 721, 128, false)
    example = W.text(form, 26, 212, 720)
    W.rule(form, 26, 237, 721)
    local function limit(label, x, width, digits)
        W.text(form, x, 259, width, "GameFontNormal"):SetText(label)
        return W.number(form, x, 281, width, digits)
    end
    local gold = limit("Max gold", 26, 96, 7)
    local silver = limit("Silver", 130, 60, 2)
    local copper = limit("Copper", 198, 60, 2)
    local roi = limit("Min profit (%)", 291, 135, 6)
    local sales = limit("Min exact sales", 450, 135, 5)
    local rate = limit("Min sale rate (%)", 609, 138, 3)
    local note = W.text(form, 26, 330, 720)
    note:SetWordWrap(true)
    note:SetText(
        "Sale rate uses your last 30 days of 24h listings for this roll. With fewer than five outcomes, it uses TSM's regional rate for all rolls. Unknown values cannot meet a positive limit."
    )
    local errorText = W.text(form, 26, 386, 721, "GameFontNormal")
    local function read(box)
        return tonumber(box:GetText()) or 0
    end
    W.button(form, 482, 429, 120, "Back", function()
        done()
    end)
    W.button(form, 610, 429, 137, "Save watch", function()
        local rule = {
            name = name:GetText(),
            kind = rules.kinds[kind],
            key = key,
            paused = paused,
            query = kind == #rules.kinds and "" or query:GetText(),
            cap = read(gold) * 10000 + read(silver) * 100 + read(copper),
            sales = read(sales),
            roi = read(roi),
            rate = read(rate),
        }
        local ok, message = rules.save(addon.trading:history(), rule, index)
        if not ok then
            return errorText:SetText(message)
        end
        done(true)
    end)
    return function(rule, i)
        form:SetShown(rule ~= nil)
        if not rule then
            return
        end
        index, paused, key = i, rule.paused, rule.key
        for k, title in ipairs(rules.kinds) do
            if title == rule.kind then
                selectKind(k)
            end
        end
        name:SetText(rule.name)
        query:SetText(rule.query)
        gold:SetText(tostring(math.floor(rule.cap / 10000)))
        silver:SetText(tostring(math.floor(rule.cap / 100) % 100))
        copper:SetText(tostring(rule.cap % 100))
        roi:SetText(tostring(rule.roi))
        sales:SetText(tostring(rule.sales))
        rate:SetText(tostring(rule.rate))
        errorText:SetText("")
    end
end

local function limits(rule)
    local terms = { rule.kind }
    if rule.cap > 0 then
        terms[#terms + 1] = "up to " .. W.money(rule.cap)
    end
    if rule.roi > 0 then
        terms[#terms + 1] = rule.roi .. "% profit"
    end
    if rule.sales > 0 then
        terms[#terms + 1] = rule.sales .. " sales"
    end
    if rule.rate > 0 then
        terms[#terms + 1] = rule.rate .. "% rate"
    end
    return table.concat(terms, "   •   ")
end

local function newRule(item)
    return {
        kind = item and "Exact roll" or "Name / suffix",
        key = item and item.key,
        name = item and (item.link:match("%[(.-)%]") or item.key) or "",
        query = "",
        roi = 0,
        sales = 0,
        rate = 0,
        cap = 0,
    }
end

function addon.watchSheet(parent, showMatches)
    local sheet = W.sheet(parent)
    W.text(sheet, 26, 25, 360, "GameFontNormalLarge"):SetText("Smart Watchlists")
    W.button(sheet, 655, 20, 102, "Close", function()
        sheet:Hide()
    end)
    local list = W.page(sheet)
    local empty = W.text(list, 55, 194, 665, "GameFontHighlight")
    empty:SetJustifyH("CENTER")
    empty:SetWordWrap(true)
    empty:SetText(
        "Choose New watch to track a suffix, build or price.\nUse Watch roll on an appraisal to save one exact roll."
    )
    W.text(list, 26, 70, 730)
        :SetText(
            "Watches use their own limits. Open matches to review each roll. A watch never buys an item."
        )
    W.rule(list, 26, 95, 730)
    local rows, edit, removing = {}, nil, nil
    local function display()
        sheet:display()
    end
    local offset = W.pager(list, 6, display)
    local function done(changed)
        removing = nil
        edit(nil)
        list:Show()
        if changed then
            parent:Refresh(nil, true)
        end
        display()
    end
    edit = editor(sheet, done)
    local function openForm(rule, index)
        list:Hide()
        edit(rule, index)
    end
    local sound = W.button(list, 337, 429, 101, "Sound off", function()
        local book = addon.trading:history()
        book.watchSound = not book.watchSound
        display()
    end)
    W.button(list, 445, 429, 119, "New watch", function()
        openForm(newRule())
    end)
    local queue = W.button(list, 572, 429, 185, "Show matches", function()
        sheet:Hide()
        showMatches()
    end)
    for i = 1, 6 do
        local y = 104 + (i - 1) * 51
        local row = W.page(list)
        rows[i] = row
        row.name = W.text(row, 26, y, 362, "GameFontNormal")
        row.summary = W.text(row, 26, y + 19, 413)
        row.count = W.text(row, 441, y + 10, 60)
        W.button(row, 501, y + 5, 66, "Edit", function()
            openForm(row.rule, row.index)
        end)
        row.pause = W.button(row, 572, y + 5, 86, "Pause", function()
            rules.toggle(addon.trading:history(), row.index)
            done(true)
        end)
        row.remove = W.button(row, 663, y + 5, 94, "Remove", function()
            if removing == row.rule then
                rules.remove(addon.trading:history(), row.index)
                done(true)
            else
                removing = row.rule
                display()
            end
        end)
        W.rule(row, 26, y + 42, 730)
    end
    function sheet:display(reset)
        if not self:IsShown() or not list:IsShown() then
            return
        end
        local book = addon.trading:history()
        local watches = book.watches or {}
        local start = offset(#watches, reset)
        empty:SetShown(#watches == 0)
        for i, row in ipairs(rows) do
            local index = start + i
            local rule = watches[index]
            row:SetShown(rule ~= nil)
            if rule then
                row.index, row.rule = index, rule
                row.name:SetText(rule.name)
                row.summary:SetText(limits(rule))
                row.count:SetText(rule.paused and "Paused" or tostring(addon.watch.counts[index] or 0))
                row.pause:SetText(rule.paused and "Resume" or "Pause")
                row.remove:SetText(removing == rule and "Confirm" or "Remove")
            end
        end
        queue:SetText("Show matches (" .. addon.watch.count .. ")")
        queue:SetEnabled(#watches > 0)
        sound:SetText(book.watchSound and "Sound on" or "Sound off")
    end
    function sheet:open(item)
        local book = addon.trading:history()
        if not book then
            return
        end
        self:Show()
        removing = nil
        if item then
            local index = rules.exact(book, item.key)
            openForm(index and book.watches[index] or newRule(item), index)
        else
            edit(nil)
            list:Show()
            self:display(true)
        end
    end
    return sheet
end
