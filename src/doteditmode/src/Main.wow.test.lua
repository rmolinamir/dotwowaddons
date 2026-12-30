describe("native Edit Mode lifecycle", function()
    it("waits until the native dialog exists", function()
        send("PLAYER_LOGIN")
        expect(#ui.fields).toBe(0)
        loadEditMode()
        expect(ui.find("Alignment"):IsVisible()).toBeTruthy()
    end)

    it("does not duplicate controls after a second load event", function()
        loadEditMode()
        send("ADDON_LOADED")
        expect(#ui.fields).toBe(2)
    end)

    it("reports a single preview without saving the layout", function()
        loadEditMode()
        typeOffset(1, "12")
        ui.click("Apply")
        expect(manager.changes).toBe(1)
        expect(frame.pending).toBeTruthy()
        expect(ui.find("Apply").enabled).toBeFalsy()
    end)

    it("reloads the native offsets after saving", function()
        loadEditMode()
        typeOffset(2, "122")
        manager:SaveLayouts()
        expect(ui.fields[2]:GetText()).toBe("90")
    end)

    it("discards the draft on combat entry and never replays it", function()
        loadEditMode()
        typeOffset(1, "20")
        combat = true
        send("PLAYER_REGEN_DISABLED")
        expect(ui.find("Alignment"):IsVisible()).toBeFalsy()
        combat = false
        send("PLAYER_REGEN_ENABLED")
        expect(ui.fields[1]:GetText()).toBe("30")
        expect(manager.changes).toBe(0)
    end)

    it("does not keep offsets from a closed settings dialog", function()
        loadEditMode()
        typeOffset(1, "5")
        dialog:Hide()
        dialog:Show()
        expect(ui.fields[1]:GetText()).toBe("30")
    end)

    it("hides the controls for unsupported systems", function()
        loadEditMode()
        frame.name = "Unknown"
        dialog:UpdateDialog(frame)
        expect(ui.find("Alignment"):IsVisible()).toBeFalsy()
    end)

    it("does not reset the draft when another system updates", function()
        loadEditMode()
        typeOffset(1, "10")
        dialog:UpdateDialog({})
        expect(ui.fields[1]:GetText()).toBe("10")
    end)

    it("places the panel above a dialog near the lower edge", function()
        loadEditMode()
        dialog.GetBottom = function()
            return 20
        end
        dialog.GetTop = function()
            return 340
        end
        dialog.scripts.OnDragStop()
        expect(ui.find("Alignment").parent.anchor[1]).toBe("BOTTOM")
    end)
end)
