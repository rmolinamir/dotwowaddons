local addon = {}
assert(loadfile("src/doteditmode/src/Geometry/Anchor.lua"))("doteditmode", addon)
local anchor = addon.anchor
local frame = { left = 162, bottom = 80, width = 112, height = 70, screenWidth = 800, screenHeight = 600 }

describe("persistent screen anchors", function()
    it("measures a corner from the center in UI units", function()
        local x, y = anchor.measure(frame, "TOPLEFT", "CENTER")
        expect(x).toBe(-238)
        expect(y).toBe(-150)
    end)

    it("keeps the frame still for all 81 choices of points", function()
        expect(#anchor.points).toBe(9)
        for _, from in ipairs(anchor.points) do
            for _, to in ipairs(anchor.points) do
                local x, y = anchor.measure(frame, from, to)
                local target = anchor.resolve(frame, from, to, tostring(x), tostring(y))
                expect(target.left).toBe(frame.left)
                expect(target.bottom).toBe(frame.bottom)
            end
        end
    end)

    it("follows the center as a screen grows wider", function()
        local wide = { width = 112, height = 70, screenWidth = 1200, screenHeight = 600 }
        local target = anchor.resolve(wide, "TOPLEFT", "CENTER", "+12", "-10.25")
        expect(target.left).toBe(612)
        expect(target.bottom).toBe(219.75)
    end)

    it("places a bottom edge flush with the screen", function()
        local target = anchor.resolve(frame, "BOTTOM", "BOTTOM", "0", "0")
        expect(target.bottom).toBe(0)
        expect(target.left).toBe(344)
    end)

    it("rejects incomplete and non-decimal input", function()
        for _, bad in ipairs({ "", "-", "nan", "4px", "1e2", "0xff", "1.2.3", "+" }) do
            expect(anchor.resolve(frame, "CENTER", "CENTER", bad, "0")).toBeNil()
            expect(anchor.resolve(frame, "CENTER", "CENTER", "1", bad)).toBeNil()
        end
    end)

    it("stops each edge leaving the screen", function()
        for _, edge in ipairs({ "LEFT", "RIGHT", "TOP", "BOTTOM" }) do
            expect(anchor.resolve(frame, "CENTER", edge, "0", "0")).toBeNil()
        end
    end)
end)
