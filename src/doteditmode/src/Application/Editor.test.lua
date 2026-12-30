local addon = {}
for _, name in ipairs({ "Geometry/Anchor", "Application/Editor" }) do
    assert(loadfile("src/doteditmode/src/" .. name .. ".lua"))("doteditmode", addon)
end
local client, view, editor, active, requests

local function read()
    if active then
        local copy = {}
        for k, v in pairs(active) do
            copy[k] = v
        end
        return copy
    end
end

beforeEach(function()
    active = {
        frame = {},
        layout = {},
        record = {},
        scale = 1,
        from = "TOPLEFT",
        to = "TOPLEFT",
        x = 20,
        y = -10,
        width = 100,
        height = 60,
        left = 20,
        bottom = 530,
        screenWidth = 800,
        screenHeight = 600,
    }
    requests = {}
    client = { read = read }
    function client:preview(_, target)
        requests[#requests + 1] = target
        for k, v in pairs(target) do
            active[k] = v
        end
        active.pending = true
        editor:refresh()
        return true
    end
    view = {}
    function view:render(draft, enabled, message)
        self.draft, self.enabled, self.message = draft, enabled, message
    end
    function view:hide()
        self.draft = nil
    end
    editor = addon.newEditor(client, view)
    editor:refresh()
end)

describe("an Edit Mode draft", function()
    it("leaves the frame alone while the player changes the controls", function()
        editor:change("to", "CENTER")
        editor:zero()
        expect(view.enabled).toBeTruthy()
        expect(view.draft.x).toBe("0")
        expect(#requests).toBe(0)
    end)
    it("measures new offsets from the displayed position", function()
        editor:change("from", "CENTER")
        editor:change("to", "CENTER")
        editor:keep()
        expect(view.draft.x).toBe("-330")
        expect(view.draft.y).toBe("260")
        editor:apply()
        expect(requests[1].left).toBe(20)
        expect(requests[1].bottom).toBe(530)
    end)
    it("previews once even when the native manager refreshes inside Apply", function()
        editor:change("x", "52.5")
        editor:apply()
        editor:apply()
        expect(#requests).toBe(1)
        expect(view.draft.x).toBe("52.5")
        expect(view.enabled).toBeFalsy()
        expect(view.message).toContain("Revert")
    end)
    it("explains that a preset needs a new layout", function()
        active.preset = true
        editor:change("x", "12")
        editor:apply()
        expect(view.message).toContain("create a layout")
    end)
    it("blocks an incomplete offset even when Apply is invoked directly", function()
        editor:change("x", "-")
        editor:apply()
        expect(view.enabled).toBeFalsy()
        expect(#requests).toBe(0)
    end)
    it("keeps an invalid placement editable", function()
        editor:change("y", "20")
        expect(view.message).toContain("Outside")
        editor:change("y", "-20")
        expect(view.enabled).toBeTruthy()
    end)
    it("drops a draft when a different frame is selected", function()
        editor:change("x", "45")
        active.frame = {}
        editor:apply()
        expect(view.draft.x).toBe("20")
        expect(#requests).toBe(0)
    end)
    it("rejects a draft made in another layout", function()
        editor:change("x", "45")
        active.layout = {}
        editor:apply()
        expect(#requests).toBe(0)
    end)
    it("does not overwrite a native drag", function()
        editor:change("x", "45")
        active.x = 50
        editor:apply()
        expect(view.draft.x).toBe("50")
        expect(#requests).toBe(0)
    end)
    it("drops stale offsets when the screen size changes", function()
        editor:change("to", "RIGHT")
        active.screenWidth = 1000
        editor:keep()
        expect(view.draft.to).toBe("TOPLEFT")
    end)
    it("discards a draft on close without replaying it", function()
        editor:change("x", "45")
        editor:close()
        editor:refresh()
        editor:apply()
        expect(view.draft.x).toBe("20")
        expect(#requests).toBe(0)
    end)
    it("closes if Edit Mode becomes unavailable", function()
        editor:change("x", "45")
        active = nil
        editor:apply()
        expect(view.draft).toBeNil()
        expect(#requests).toBe(0)
    end)
    it("displays a native rejection and restores the actual values", function()
        client.preview = function()
            return false, "Position rejected."
        end
        editor:change("y", "-25")
        editor:apply()
        expect(view.message).toContain("rejected")
        expect(view.draft.y).toBe("-10")
    end)
end)
