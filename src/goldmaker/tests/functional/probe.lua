function GoldmakerRead(tag)
    local lines = {}
    local function visit(f)
        for _, r in ipairs({ f:GetRegions() }) do
            if r.GetText and r:GetText() and r:IsShown() then
                table.insert(lines, r:GetText())
            end
        end
        for _, c in ipairs({ f:GetChildren() }) do
            if c:IsShown() then
                visit(c)
            end
        end
    end
    for _, f in ipairs({ UIParent:GetChildren() }) do
        if f:IsShown() and math.abs(f:GetWidth() - 730) < 1 and math.abs(f:GetHeight() - 500) < 1 then
            table.insert(lines, "[open]")
            visit(f)
        end
    end
    if GameTooltip and GameTooltip:IsShown() then
        visit(GameTooltip)
    end
    print("GM_BEGIN" .. tag, table.concat(lines, " ~ "), "GM_END" .. tag)
end
