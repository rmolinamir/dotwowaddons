local client
beforeEach(function()
    client = addon.newEditMode(manager, dialog, UIParent, InCombatLockdown)
end)

describe("native anchors", function()
    it("reads a scaled frame in screen units", function()
        local a = client:read()
        expect(a.left).toBe(30)
        expect(a.bottom).toBe(90)
        expect(a.width).toBe(120)
        expect(a.height).toBe(60)
        expect(a.x).toBe(30)
    end)

    it("converts the offset once at the native edit", function()
        local a = client:read()
        local target = addon.anchor.resolve(a, "TOPLEFT", "CENTER", "12", "-9")
        expect(client:preview(a, target)).toBeTruthy()
        expect(frame.anchor[4]).toBe(16)
        expect(frame.anchor[5]).toBe(-12)
        expect(manager.changes).toBe(1)
        expect(frame.pending).toBeTruthy()
    end)

    it("restores a previous point if the client rejects the new one", function()
        local set = frame.SetPoint
        function frame:SetPoint(from, ...)
            if from == "CENTER" then
                error("test refusal")
            end
            set(self, from, ...)
        end
        local a = client:read()
        local target = addon.anchor.resolve(a, "CENTER", "CENTER", "0", "0")
        expect(client:preview(a, target)).toBeFalsy()
        expect(frame.anchor[1]).toBe("BOTTOMLEFT")
        expect(frame.anchor[4]).toBe(40)
        expect(frame.anchor[5]).toBe(120)
    end)

    it("rejects native writes that do not update the pending record", function()
        manager.OnSystemPositionChange = function() end
        local a = client:read()
        expect(client:preview(a, { from = "LEFT", to = "CENTER", x = 0, y = 0 })).toBeFalsy()
        expect(frame.anchor[1]).toBe("BOTTOMLEFT")
    end)

    it("rejects combat even if the player already selected the frame", function()
        local a = client:read()
        combat = true
        expect(client:preview(a, a)).toBeFalsy()
        expect(manager.changes).toBe(0)
    end)

    it("leaves a second native anchor in place", function()
        frame.systemInfo.anchorInfo2 = {}
        expect(client:read()).toBeNil()
    end)

    it("leaves a directly observed second anchor in place", function()
        frame.GetNumPoints = function()
            return 2
        end
        expect(client:read()).toBeNil()
    end)

    it("preserves a snap to a sibling", function()
        frame.anchor[2] = dialog
        expect(client:read()).toBeNil()
    end)

    it("rejects a frame from the previous layout", function()
        frame.systemInfo = { anchorInfo = {} }
        expect(client:read()).toBeNil()
    end)

    it("ignores a managed frame", function()
        frame.isManagedFrame = true
        expect(client:read()).toBeNil()
    end)

    it("ignores a system that forces a corner on save", function()
        frame.alwaysUseTopRightAnchor = true
        expect(client:read()).toBeNil()
    end)

    it("ignores a temporary layout", function()
        manager.overrideLayoutInfo = {}
        expect(client:read()).toBeNil()
    end)
end)
