-- SPDX-FileCopyrightText: 2026 Juan Medina
-- SPDX-License-Identifier: MIT

-- Entry point for running all pure Lua 5.1 unit tests under tests/.

package.path = "tests/lib/?.lua;" .. package.path

local Harness = require("harness")
Harness.InstallGlobals()

local function DiscoverTestFiles()
    local files = {}
    local isWindows = package.config:sub(1, 1) == "\\"
    local cmd = isWindows and 'dir /b /s "tests\\test_*.lua" 2>nul' or "find tests -type f -name 'test_*.lua' 2>/dev/null"
    local pipe = io.popen(cmd)
    if pipe then
        for line in pipe:lines() do
            local normalized = line:gsub("\\", "/")
            local rel = normalized:match("/(tests/[^/]+/test_[^/]+%.lua)$") or normalized:match("^(tests/.+)$")
            if not rel then rel = normalized:match("/(tests/test_[^/]+%.lua)$") end
            if rel then files[#files + 1] = rel end
        end
        pipe:close()
    end
    table.sort(files)
    return files
end

local testFiles = {}
if arg and #arg > 0 then
    for i = 1, #arg do
        testFiles[#testFiles + 1] = arg[i]
    end
else
    testFiles = DiscoverTestFiles()
end

if #testFiles == 0 then
    print("No test files found.")
    os.exit(1)
end

for _, path in ipairs(testFiles) do
    local chunk, err = loadfile(path)
    if not chunk then
        io.stderr:write("Error loading test file '" .. path .. "': " .. tostring(err) .. "\n")
        os.exit(1)
    end
    chunk()
end

local passed, failed = Harness.Run(nil)
if failed > 0 or passed == 0 then os.exit(1) end
os.exit(0)
