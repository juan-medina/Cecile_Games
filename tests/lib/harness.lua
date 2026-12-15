-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- Pure Lua 5.1 BDD unit test harness and WoW addon loader/mock helpers.

local Harness = {}

local suites = {}
local currentSuite = nil

local function FormatValue(v)
    if type(v) == "string" then return string.format("%q", v) end
    return tostring(v)
end

local function DeepEqual(a, b, visited)
    if a == b then return true end
    if type(a) ~= "table" or type(b) ~= "table" then return false end

    visited = visited or {}
    if visited[a] and visited[a][b] then return true end
    visited[a] = visited[a] or {}
    visited[a][b] = true

    for k, va in pairs(a) do
        if not DeepEqual(va, b[k], visited) then return false end
    end
    for k, _ in pairs(b) do
        if a[k] == nil then return false end
    end
    return true
end

local Assert = setmetatable({}, {
    __call = function(_, cond, msg)
        if not cond then error(msg or "assertion failed", 2) end
        return cond
    end,
})

function Assert.equal(actual, expected, msg)
    if actual ~= expected then
        local prefix = msg and (msg .. ": ") or ""
        error(string.format("%sexpected %s, got %s", prefix, FormatValue(expected), FormatValue(actual)), 2)
    end
end

function Assert.not_equal(actual, unexpected, msg)
    if actual == unexpected then
        local prefix = msg and (msg .. ": ") or ""
        error(string.format("%sexpected value not equal to %s", prefix, FormatValue(unexpected)), 2)
    end
end

function Assert.same(actual, expected, msg)
    if not DeepEqual(actual, expected) then
        local prefix = msg and (msg .. ": ") or ""
        error(string.format("%stables are not deeply equal", prefix), 2)
    end
end

function Assert.is_true(val, msg)
    if val ~= true then
        local prefix = msg and (msg .. ": ") or ""
        error(string.format("%sexpected true, got %s", prefix, FormatValue(val)), 2)
    end
end

function Assert.is_false(val, msg)
    if val ~= false then
        local prefix = msg and (msg .. ": ") or ""
        error(string.format("%sexpected false, got %s", prefix, FormatValue(val)), 2)
    end
end

function Assert.is_nil(val, msg)
    if val ~= nil then
        local prefix = msg and (msg .. ": ") or ""
        error(string.format("%sexpected nil, got %s", prefix, FormatValue(val)), 2)
    end
end

function Assert.not_nil(val, msg)
    if val == nil then
        local prefix = msg and (msg .. ": ") or ""
        error(prefix .. "expected non-nil value", 2)
    end
end

function Assert.near(actual, expected, eps, msg)
    eps = eps or 1e-6
    if type(actual) ~= "number" or math.abs(actual - expected) > eps then
        local prefix = msg and (msg .. ": ") or ""
        error(string.format("%sexpected %s +/- %s, got %s", prefix, tostring(expected), tostring(eps), FormatValue(actual)), 2)
    end
end

function Assert.throws(fn, pattern, msg)
    local ok, err = pcall(fn)
    if ok then
        local prefix = msg and (msg .. ": ") or ""
        error(prefix .. "expected function to throw an error, but it succeeded", 2)
    end
    if pattern and not string.find(tostring(err), pattern) then
        local prefix = msg and (msg .. ": ") or ""
        error(string.format("%serror %s did not match pattern %s", prefix, FormatValue(tostring(err)), FormatValue(pattern)), 2)
    end
end

local function NewSuite(name, parent)
    return {
        name = name,
        parent = parent,
        beforeEach = {},
        afterEach = {},
        tests = {},
        children = {},
    }
end

local function Describe(name, fn)
    local suite = NewSuite(name, currentSuite)
    if currentSuite then
        currentSuite.children[#currentSuite.children + 1] = suite
    else
        suites[#suites + 1] = suite
    end
    local prev = currentSuite
    currentSuite = suite
    local ok, err = pcall(fn)
    currentSuite = prev
    if not ok then error(err, 0) end
end

local function It(name, fn)
    if not currentSuite then error("it() must be called inside describe()", 2) end
    currentSuite.tests[#currentSuite.tests + 1] = { name = name, fn = fn }
end

local function BeforeEach(fn)
    if not currentSuite then error("before_each() must be called inside describe()", 2) end
    currentSuite.beforeEach[#currentSuite.beforeEach + 1] = fn
end

local function AfterEach(fn)
    if not currentSuite then error("after_each() must be called inside describe()", 2) end
    currentSuite.afterEach[#currentSuite.afterEach + 1] = fn
end

local WowMock = {}

function WowMock.NewNamespace()
    return {}
end

function WowMock.LoadAddonFile(relPath, ns, addonName)
    ns = ns or {}
    local fullPath = "src/" .. relPath
    local chunk, err = loadfile(fullPath)
    if not chunk then error("Failed to load addon file '" .. fullPath .. "': " .. tostring(err), 2) end
    chunk(addonName or "Cecile_Games", ns)
    return ns
end

function WowMock.LoadCorePure(ns)
    ns = ns or {}
    WowMock.LoadAddonFile("Core/Locale.lua", ns)
    WowMock.LoadAddonFile("Core/Util.lua", ns)
    WowMock.LoadAddonFile("Core/Pool.lua", ns)
    WowMock.LoadAddonFile("Core/Registry.lua", ns)
    return ns
end

function WowMock.SeededRng(seed)
    local state = (seed or 12345) % 2147483647
    if state <= 0 then state = 1 end
    return function(a, b)
        state = (state * 48271) % 2147483647
        local unit = (state - 1) / 2147483646
        if a == nil then
            return unit
        elseif b == nil then
            return math.floor(unit * a) + 1
        else
            return math.floor(unit * (b - a + 1)) + a
        end
    end
end

function Harness.InstallGlobals()
    _G.describe = Describe
    _G.it = It
    _G.before_each = BeforeEach
    _G.after_each = AfterEach
    _G.assert = Assert
    _G.WowMock = WowMock
end

function Harness.Reset()
    suites = {}
    currentSuite = nil
end

local function CollectBeforeHooks(suite, out)
    if suite.parent then CollectBeforeHooks(suite.parent, out) end
    for _, fn in ipairs(suite.beforeEach) do
        out[#out + 1] = fn
    end
end

local function CollectAfterHooks(suite, out)
    for _, fn in ipairs(suite.afterEach) do
        out[#out + 1] = fn
    end
    if suite.parent then CollectAfterHooks(suite.parent, out) end
end

local function RunSuite(suite, prefix, filter, stats)
    local fullSuiteName = prefix ~= "" and (prefix .. " > " .. suite.name) or suite.name

    for _, test in ipairs(suite.tests) do
        local fullTestName = fullSuiteName .. " :: " .. test.name
        if not filter or string.find(string.lower(fullTestName), string.lower(filter), 1, true) then
            local befores = {}
            local afters = {}
            CollectBeforeHooks(suite, befores)
            CollectAfterHooks(suite, afters)

            local ok = true
            local errMsg = nil

            for _, fn in ipairs(befores) do
                local hookOk, hookErr = pcall(fn)
                if not hookOk then
                    ok = false
                    errMsg = hookErr
                    break
                end
            end

            if ok then
                local testOk, testErr = pcall(test.fn)
                if not testOk then
                    ok = false
                    errMsg = testErr
                end
            end

            for _, fn in ipairs(afters) do
                local afterOk, afterErr = pcall(fn)
                if not afterOk and ok then
                    ok = false
                    errMsg = afterErr
                end
            end

            if ok then
                stats.passed = stats.passed + 1
                print("  [PASS] " .. fullTestName)
            else
                stats.failed = stats.failed + 1
                stats.failures[#stats.failures + 1] = { name = fullTestName, err = tostring(errMsg) }
                print("  [FAIL] " .. fullTestName)
                print("         " .. tostring(errMsg))
            end
        end
    end

    for _, child in ipairs(suite.children) do
        RunSuite(child, fullSuiteName, filter, stats)
    end
end

function Harness.Run(filter)
    local stats = { passed = 0, failed = 0, failures = {} }
    for _, suite in ipairs(suites) do
        RunSuite(suite, "", filter, stats)
    end

    print("")
    print(string.format("Results: %d passed, %d failed", stats.passed, stats.failed))
    return stats.passed, stats.failed
end

return Harness
