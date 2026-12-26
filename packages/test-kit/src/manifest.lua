-- Pass the suite's loader to keep simulated WoW globals inside its sandbox.
return function(name, loadChunk)
    local root = "src/" .. name .. "/src/"
    local addon = {}
    for file in io.lines(root .. name .. ".toc") do
        if file:match("%.lua$") then
            assert(loadChunk(root .. file))(name, addon)
        end
    end
    return addon
end
