-- Pass the suite's loader to keep simulated WoW globals inside its sandbox.
return function(name, loadChunk)
    local root = "src/" .. name .. "/src/"
    local addon = {}
    local first = true
    for line in io.lines(root .. name .. ".toc") do
        if first then
            line = line:gsub("^\239\187\191", "") -- UTF-8 BOM
            first = false
        end
        local file = line:match("^%s*(.-)%s*$"):gsub("\\", "/")
        if not file:match("^#") and file:match("%.lua$") then
            assert(loadChunk(root .. file))(name, addon)
        end
    end
    return addon
end
