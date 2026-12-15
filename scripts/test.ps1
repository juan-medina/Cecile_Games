# SPDX-FileCopyrightText: 2026 Juan Medina
# SPDX-License-Identifier: MIT

param(
    [Parameter(Position = 0, ValueFromRemainingArguments = $true)]
    [string[]]$Filter
)

$repoRoot = Split-Path $PSScriptRoot -Parent

function Resolve-Lua51 {
    $candidates = @("lua51", "lua5.1")
    foreach ($name in $candidates) {
        $cmd = Get-Command $name -ErrorAction SilentlyContinue
        if ($cmd) {
            return $cmd.Source
        }
    }
    $shimPath = Join-Path $env:USERPROFILE "scoop\shims\lua51.exe"
    if (Test-Path $shimPath) {
        return $shimPath
    }
    return $null
}

$luaExe = Resolve-Lua51
if (-Not $luaExe) {
    Write-Error "Lua 5.1 runtime (lua51) not found. Run: powershell -ExecutionPolicy Bypass -File .\scripts\setup_env.ps1"
    exit 1
}

Push-Location $repoRoot
try {
    $testRoot = Join-Path $repoRoot "tests"
    $allTests = Get-ChildItem -Path $testRoot -Recurse -File -Filter "test_*.lua" | Sort-Object FullName
    $selectedTests = @()

    foreach ($file in $allTests) {
        $rel = $file.FullName.Substring($repoRoot.Length + 1).Replace("\", "/")
        if (-Not $Filter -or $Filter.Count -eq 0) {
            $selectedTests += $rel
        } else {
            foreach ($pattern in $Filter) {
                if ($rel -like "*$pattern*") {
                    $selectedTests += $rel
                    break
                }
            }
        }
    }

    if ($selectedTests.Count -eq 0) {
        Write-Error "No test files matched."
        exit 1
    }

    & $luaExe (Join-Path $repoRoot "tests\run.lua") @selectedTests
    exit $LASTEXITCODE
} finally {
    Pop-Location
}
