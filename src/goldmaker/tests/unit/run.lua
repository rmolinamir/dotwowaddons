-- Use the same private namespace and TOC order as the game in each integration test.
local spec = dofile("packages/test-kit/src/spec.lua")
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
    reconcile = true,
    pricing = true,
    exit = true,
    review = true,
    materials = true,
}
local function run(name)
    local env = setmetatable({}, { __index = _G })
    env._G = env
    local function load(path)
        local chunk = assert(loadfile(path))
        return setfenv(chunk, env)
    end
    env.loadfile = load
    local finish = spec(env, "goldmaker/" .. name)
    if suites[name] then
        -- Keep the runner API but discard client globals between independent cases.
        local api = {}
        for key, value in pairs(env) do
            api[key] = value
        end
        env.beforeEach(function()
            for key in pairs(env) do
                env[key] = api[key]
            end
            load("src/goldmaker/tests/unit/wow_stubs.lua")()
        end)
    end
    load("src/goldmaker/tests/unit/" .. name .. "_test.lua")()
    finish()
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
