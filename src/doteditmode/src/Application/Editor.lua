local _, addon = ...
local anchor = addon.anchor

local function offsetText(number)
    if math.abs(number) < 0.005 then
        return "0"
    end
    local text = ("%.2f"):format(number):gsub("0+$", ""):gsub("%.$", "")
    return text
end

local function unchanged(a, b)
    return a.from == b.from and a.to == b.to and math.abs(a.x - b.x) < 0.1 and math.abs(a.y - b.y) < 0.1
end

local function current(previous, now)
    return now
        and previous.frame == now.frame
        and previous.layout == now.layout
        and previous.record == now.record
        and previous.scale == now.scale
        and previous.screenWidth == now.screenWidth
        and previous.screenHeight == now.screenHeight
        and previous.width == now.width
        and previous.height == now.height
        and unchanged(previous, now)
end

function addon.newEditor(client, view)
    local editor = {}
    local selection, draft, writing

    local function display(message)
        if not draft then
            return
        end
        local target, problem = anchor.resolve(selection, draft.from, draft.to, draft.x, draft.y)
        local enabled = target and not unchanged(selection, target) or false
        local hint = "Pick two points. X moves right, Y moves up."
        if enabled then
            hint = "Apply to preview this position in Edit Mode."
        elseif selection.pending then
            hint = selection.preset and "Use Save in Edit Mode to create a layout."
                or "Use Save or Revert Changes in Edit Mode."
        end
        view:render(draft, enabled, message or problem or hint, message ~= nil or problem ~= nil)
    end

    function editor:close()
        selection, draft = nil, nil
        view:hide()
    end

    function editor:refresh(message)
        -- Blizzard updates the dialog inside its position-change callback.
        if writing then
            return
        end
        selection = client:read()
        if not selection then
            return self:close()
        end
        draft = {
            from = selection.from,
            to = selection.to,
            x = offsetText(selection.x),
            y = offsetText(selection.y),
        }
        display(message)
    end

    function editor:change(field, value)
        if draft then
            draft[field] = value
            display()
        end
    end

    local function offsets(x, y)
        if not draft then
            return
        end
        draft.x, draft.y = offsetText(x), offsetText(y)
        display()
    end

    function editor:zero()
        if draft then
            offsets(0, 0)
        end
    end

    function editor:keep()
        if not draft then
            return
        end
        local active = client:read()
        if not current(selection, active) then
            return self:refresh()
        end
        offsets(anchor.measure(active, draft.from, draft.to))
    end

    function editor:apply()
        if not draft then
            return
        end
        local active = client:read()
        if not current(selection, active) then
            return self:refresh("Selection changed. Review the new position.")
        end
        local target = anchor.resolve(active, draft.from, draft.to, draft.x, draft.y)
        if not target or unchanged(active, target) then
            return
        end
        writing = true
        local ok, message = client:preview(active, target)
        writing = nil
        self:refresh(message)
        return ok
    end

    return editor
end
