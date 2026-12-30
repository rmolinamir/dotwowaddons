local _, addon = ...
local W = addon.widgets

local function elapsed(seconds)
    if not seconds or seconds < 0 then
        return "unknown"
    elseif seconds < 60 then
        return "<1 min"
    elseif seconds < 3600 then
        return math.floor(seconds / 60) .. " min"
    elseif seconds < 86400 then
        return ("%.1fh"):format(seconds / 3600)
    end
    return ("%.1fd"):format(seconds / 86400)
end

local function summary(parent)
    local net = W.text(parent, 26, 70, 366, "GameFontNormal")
    local open = W.text(parent, 413, 70, 340, "GameFontNormal")
    local closed = W.text(parent, 26, 98, 370)
    local bought = W.text(parent, 413, 98, 340)
    local suffix = W.text(parent, 26, 122, 370)
    local speed = W.text(parent, 413, 122, 340)
    return function(report)
        net:SetText("Estimated net   " .. W.gain(report.known > 0 and report.gain or nil))
        open:SetText(("Open cost   %s   •   Lots %d"):format(W.money(report.invested), report.open))
        bought:SetText(("Lots bought %d   •   Paid %s"):format(report.bought, W.money(report.paid)))
        closed:SetText(
            ("Sold %d   •   Profitable %d   •   Unresolved %d"):format(
                report.sold,
                report.wins,
                report.unknown
            )
        )
        suffix:SetText(
            "Best suffix   " .. (report.suffix and report.suffix .. "   " .. W.gain(report.best) or "—")
        )
        speed:SetText("Median time to verified sale   " .. elapsed(report.median))
    end
end

local function detail(sheet, back)
    local page = W.page(sheet)
    local name = W.text(page, 26, 72, 730, "GameFontNormalLarge")
    local paid = W.text(page, 26, 107, 730, "GameFontHighlight")
    local eventRows = {}
    local charges = W.text(page, 26, 139, 730)
    local proceeds = W.text(page, 26, 166, 730, "GameFontNormal")
    W.rule(page, 26, 199, 728)
    local note = W.text(page, 26, 215, 726)
    note:SetWordWrap(true)
    for i = 1, 6 do
        eventRows[i] = W.text(page, 26, 255 + 25 * (i - 1), 724, "GameFontHighlight")
    end
    local lot
    local function showEvents(reset)
        page:events(reset)
    end
    local offset = W.pager(page, 6, showEvents)
    function page:events(reset)
        local events = lot.events or {}
        local first = offset(#events, reset)
        for i, label in ipairs(eventRows) do
            local event = events[#events - first - i + 1]
            local text = ""
            if event then
                local since = event.at and lot.boughtAt and event.at - lot.boughtAt
                text = event.kind
                    .. "   "
                    .. W.money(event.amount)
                    .. "     •     "
                    .. elapsed(since)
                    .. " after purchase"
            elseif i == 1 then
                text = "No tracked listing attempts."
            end
            label:SetText(text)
        end
    end
    W.button(page, 602, 429, 153, "Back to flips", function()
        page:Hide()
        back()
    end)
    return function(row)
        page:SetShown(row ~= nil)
        if not row then
            return
        end
        lot = row.lot
        name:SetText(row.link)
        paid:SetText(
            ("Bought x%d   %s   •   %s   •   %s"):format(
                lot.quantity or 1,
                W.money(lot.paid),
                lot.source or "unknown source",
                row.status
            )
        )
        local deposit = row.listing and row.listing.deposit
        charges:SetText(
            "Lost deposits and fees   "
                .. W.money(lot.charges or 0)
                .. (lot.unknownFee and " + unknown fee" or "")
                .. (deposit and "     •     Held deposit   " .. W.money(deposit) or "")
        )
        local roi = row.gain and lot.paid > 0 and ("   (%.1f%%)"):format(row.gain * 100 / lot.paid) or ""
        proceeds:SetText(
            "Sale   "
                .. W.money(lot.gross)
                .. "     After cut   "
                .. W.money(lot.proceeds)
                .. "     Net   "
                .. W.gain(row.gain)
                .. roi
        )
        if row.status == "Partial" then
            note:SetText("Partial fill. The remaining cost is uncertain. Excluded from net and open cost.")
        elseif row.status == "Sold" then
            local duration = elapsed(lot.boughtAt and lot.closedAt - lot.boughtAt)
            note:SetText(
                "Verified sale after "
                    .. duration
                    .. ". "
                    .. (
                        row.gain and "Net estimates a 5% auction cut. Check your mail for payment."
                        or "Unknown cut or fee. Excluded from estimated net."
                    )
            )
        else
            note:SetText(
                "Awaiting a verified auction sale. Merchant sales and missing auctions cannot prove proceeds."
            )
        end
        page:events(true)
    end
end

function addon.flipSheet(parent)
    local sheet = W.sheet(parent)
    W.text(sheet, 26, 25, 360, "GameFontNormalLarge"):SetText("My Flips")
    W.button(sheet, 655, 20, 102, "Close", function()
        sheet:Hide()
    end)
    local list, days = W.page(sheet), 7
    local showSummary = summary(list)
    local function display(reset)
        sheet:display(reset)
    end
    local inspect = detail(sheet, function()
        list:Show()
        display()
    end)
    local offset = W.pager(list, 6, display)
    local period = W.button(list, 501, 20, 134, "Last 7 days", function()
        days = days == 7 and 30 or 7
        display(true)
    end)
    W.rule(list, 26, 149, 728)
    local columns = {
        { title = "Lot", x = 26, width = 292 },
        { title = "Status", x = 326, width = 77 },
        { title = "Paid", x = 406, width = 112 },
        { title = "Sale", x = 520, width = 112 },
        { title = "Net", x = 638, width = 119 },
    }
    for _, column in ipairs(columns) do
        W.text(list, column.x, 162, column.width, "GameFontNormal"):SetText(column.title)
    end
    local empty = W.text(list, 26, 237, 724, "GameFontHighlight")
    empty:SetJustifyH("CENTER")
    empty:SetText("Buy through dottrader, then use Post to track a resale here.")
    local rows = {}
    for i = 1, 6 do
        local row = {}
        local target = W.itemButton(list, function()
            list:Hide()
            inspect(row.result)
        end)
        target:SetPoint("TOPLEFT", list, "TOPLEFT", 24, -181 - (i - 1) * 33)
        target:SetSize(734, 33)
        for j, column in ipairs(columns) do
            row[j] = W.text(target, column.x - 24, 10, column.width)
        end
        W.rule(target, 0, 32, 730)
        row.button = target
        rows[i] = row
    end
    W.text(list, 26, 393, 732):SetText(
        "Click a lot for history. Open cost includes all ages and unverified exits. Net uses verified auction sales only."
    )
    W.button(list, 602, 429, 153, "Update history", function()
        display()
    end)
    function sheet:display(reset)
        local report = addon.flips.report(addon.trading:history(), GetServerTime(), days)
        period:SetText("Last " .. days .. " days")
        showSummary(report)
        empty:SetShown(#report.rows == 0)
        local start = offset(#report.rows, reset)
        for i, row in ipairs(rows) do
            local result = report.rows[start + i]
            row.result = result
            row.button:ShowItem(result)
            row.button:SetShown(result ~= nil)
            if result then
                row[1]:SetText(result.link)
                row[2]:SetText(result.status)
                row[3]:SetText(W.money(result.lot.paid))
                row[4]:SetText(W.money(result.lot.gross))
                row[5]:SetText(W.gain(result.gain))
            end
        end
    end
    function sheet:open()
        self:Show()
        inspect(nil)
        list:Show()
        self:display(true)
    end
    return sheet
end
