local _, addon = ...
local anchor = {}
addon.anchor = anchor

anchor.points = {
    "TOPLEFT",
    "TOP",
    "TOPRIGHT",
    "LEFT",
    "CENTER",
    "RIGHT",
    "BOTTOMLEFT",
    "BOTTOM",
    "BOTTOMRIGHT",
}
anchor.names = {
    TOPLEFT = "Top left",
    TOP = "Top",
    TOPRIGHT = "Top right",
    LEFT = "Left",
    CENTER = "Center",
    RIGHT = "Right",
    BOTTOMLEFT = "Bottom left",
    BOTTOM = "Bottom",
    BOTTOMRIGHT = "Bottom right",
}

-- Coordinates start at the lower left. Each row of buttons starts at the top.
local function displacement(point, width, height)
    local x = point:find("LEFT") and 0 or point:find("RIGHT") and width or width / 2
    local y = point:find("BOTTOM") and 0 or point:find("TOP") and height or height / 2
    return x, y
end

local function alignedOrigin(frame, from, to)
    local x, y = displacement(from, frame.width, frame.height)
    local sx, sy = displacement(to, frame.screenWidth, frame.screenHeight)
    return sx - x, sy - y
end

function anchor.measure(frame, from, to)
    local left, bottom = alignedOrigin(frame, from, to)
    return frame.left - left, frame.bottom - bottom
end

local function decimal(text)
    if text:match("^[+-]?%d*%.?%d*$") then
        return tonumber(text)
    end
end

function anchor.resolve(frame, from, to, xText, yText)
    local x, y = decimal(xText), decimal(yText)
    if not x or not y then
        return nil, "Enter a number for X and Y."
    end
    local left, bottom = alignedOrigin(frame, from, to)
    left, bottom = left + x, bottom + y
    -- Measured offsets are shown to two decimal places.
    if
        left < -0.01
        or bottom < -0.01
        or left + frame.width > frame.screenWidth + 0.01
        or bottom + frame.height > frame.screenHeight + 0.01
    then
        return nil, "Outside the screen. Try Keep position."
    end
    return { from = from, to = to, x = x, y = y, left = left, bottom = bottom }
end
