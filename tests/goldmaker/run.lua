-- Use the same private namespace and TOC order as the game in each integration test.
local suites = {
    valuation = false,
    variant = false,
    vendor = true,
    history = true,
    auctiondb = true,
    providers = true,
    panel = true,
    scanner = true,
    trading = true,
    pricing = true,
}
local function run(name)
    local env = setmetatable({}, { __index = _G })
    env._G = env
    local function load(path)
        local chunk = assert(loadfile(path))
        return setfenv(chunk, env)
    end
    env.loadfile = load
    if suites[name] then
        load("tests/goldmaker/wow_stubs.lua")()
    end
    load("tests/goldmaker/" .. name .. "_test.lua")()
    print("PASS: goldmaker/" .. name)
end

local selected = os.getenv("SUITE")
if selected and selected ~= "" then
    assert(suites[selected] ~= nil, "Unknown goldmaker suite: " .. selected)
    run(selected)
else
    for name in pairs(suites) do
        run(name)
    end
end
