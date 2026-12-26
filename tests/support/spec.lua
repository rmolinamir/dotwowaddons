-- Tiny synchronous Lua 5.1 test API. Install it in a suite's private environment.
local function display(value)
    if type(value) == "string" then
        return string.format("%q", value)
    end
    return tostring(value)
end

local function expect(actual, fail)
    local function matchers(negated)
        local function check(matches, expectation)
            if matches == negated then
                fail("Expected " .. display(actual) .. (negated and " not " or " ") .. expectation)
            end
        end
        return {
            toBe = function(expected)
                check(actual == expected, "to be " .. display(expected))
            end,
            toBeNil = function()
                check(actual == nil, "to be nil")
            end,
            toBeTruthy = function()
                check(not not actual, "to be truthy")
            end,
            toBeFalsy = function()
                check(not actual, "to be falsy")
            end,
            toContain = function(needle)
                check(actual:find(needle, 1, true) ~= nil, "to contain " .. display(needle))
            end,
        }
    end
    local positive = matchers(false)
    positive.not_ = matchers(true)
    return positive
end

return function(env, suite)
    local hooks, groups = {}, { suite }
    local count = 0
    -- A provider can catch errors with pcall. Its failed expectations still fail the case.
    local failure
    local function fail(message)
        failure = failure or debug.traceback(message, 4)
        error(message, 4)
    end
    function env.expect(actual)
        return expect(actual, fail)
    end
    function env.beforeEach(setup)
        table.insert(hooks, setup)
    end
    function env.describe(name, define)
        local previous = #hooks
        table.insert(groups, name)
        define()
        table.remove(groups)
        while #hooks > previous do
            table.remove(hooks)
        end
    end
    function env.it(name, test)
        local title = table.concat(groups, " > ") .. " > " .. name
        failure = nil
        local ok, reason = xpcall(function()
            for _, setup in ipairs(hooks) do
                setup()
            end
            test()
        end, debug.traceback)
        if failure or not ok then
            error("FAIL: " .. title .. "\n" .. (failure or tostring(reason)), 0)
        end
        count = count + 1
        print("PASS: " .. title)
    end
    return function()
        assert(count > 0, "No tests in " .. suite)
    end
end
