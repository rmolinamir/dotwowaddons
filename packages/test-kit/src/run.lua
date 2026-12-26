-- Each test file runs in a separate Lua process. Only WoW suites need a simulated client.
local packageName, file = ...
local spec = dofile("packages/test-kit/src/spec.lua")
local name = file:gsub("%.test%.lua$", ""):gsub("%.wow$", "")
local path = "src/" .. packageName .. "/"
local env = setmetatable({}, { __index = _G })
env._G = env
local function load(path)
    local chunk = assert(loadfile(path))
    return setfenv(chunk, env)
end
env.loadfile = load
local finish = spec(env, packageName .. "/" .. name)
if file:match("%.wow%.test%.lua$") then
    -- Keep the runner API but discard client globals between independent cases.
    local api = {}
    for key, value in pairs(env) do
        api[key] = value
    end
    env.beforeEach(function()
        for key in pairs(env) do
            env[key] = api[key]
        end
        load(path .. "tests/wow_stubs.lua")()
    end)
end
load(path .. "src/" .. file)()
finish()
