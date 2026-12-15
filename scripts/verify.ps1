# SPDX-FileCopyrightText: 2026 Juan Medina
# SPDX-License-Identifier: MIT

param(
    [Parameter(Position = 0, ValueFromRemainingArguments = $true)]
    [string[]]$Files,
    [switch]$CheckOnly,
    [switch]$SkipTests,
    [switch]$SkipLsp
)

$repoRoot = Split-Path $PSScriptRoot -Parent

function Resolve-Tool {
    param([string]$Name)
    $cmd = Get-Command $Name -ErrorAction SilentlyContinue
    if ($cmd) {
        return $cmd.Source
    }
    $shimPath = Join-Path $env:USERPROFILE "scoop\shims\$Name.exe"
    if (Test-Path $shimPath) {
        return $shimPath
    }
    return $null
}

$styluaExe = Resolve-Tool "stylua"
$luacheckExe = Resolve-Tool "luacheck"
$lualsExe = Resolve-Tool "lua-language-server"

if (-Not $styluaExe -or -Not $luacheckExe) {
    Write-Error "Required Lua tools (stylua, luacheck) not found. Run: powershell -ExecutionPolicy Bypass -File .\scripts\setup_env.ps1"
    exit 1
}

if (-Not $Files -or $Files.Count -eq 0) {
    $Files = @("src", "tests")
}

Push-Location $repoRoot
try {
    # Expand target Lua files for LF line-ending verification
    $luaFiles = @()
    foreach ($target in $Files) {
        $resolved = Resolve-Path $target -ErrorAction Stop
        foreach ($item in $resolved) {
            if (Test-Path $item.Path -PathType Container) {
                $found = Get-ChildItem -Path $item.Path -Recurse -File -Filter "*.lua"
                foreach ($f in $found) {
                    $luaFiles += $f.FullName
                }
            } elseif ($item.Path -like "*.lua") {
                $luaFiles += $item.Path
            }
        }
    }

    # 1. Format (StyLua) + LF check
    Write-Host "Running StyLua..." -ForegroundColor Cyan
    $styluaConfig = Join-Path $repoRoot "stylua.toml"
    if ($CheckOnly) {
        & $styluaExe --check --config-path $styluaConfig @Files
        if ($LASTEXITCODE -ne 0) {
            Write-Error "stylua --check failed."
            exit $LASTEXITCODE
        }

        $crlfFiles = @()
        foreach ($filePath in $luaFiles) {
            $content = [System.IO.File]::ReadAllText($filePath)
            if ($content.Contains("`r`n")) {
                $crlfFiles += $filePath
            }
        }
        if ($crlfFiles.Count -gt 0) {
            foreach ($f in $crlfFiles) {
                Write-Host "CRLF line endings found: $f" -ForegroundColor Red
            }
            Write-Error "LF line ending check failed."
            exit 1
        }
    } else {
        & $styluaExe --config-path $styluaConfig @Files
        if ($LASTEXITCODE -ne 0) {
            Write-Error "stylua failed."
            exit $LASTEXITCODE
        }

        foreach ($filePath in $luaFiles) {
            $content = [System.IO.File]::ReadAllText($filePath)
            if ($content.Contains("`r`n")) {
                [System.IO.File]::WriteAllText($filePath, $content.Replace("`r`n", "`n"), [System.Text.UTF8Encoding]::new($false))
            }
        }
    }

    # 2. Lint (Luacheck)
    Write-Host "Running Luacheck..." -ForegroundColor Cyan
    $luacheckConfig = Join-Path $repoRoot ".luacheckrc"
    & $luacheckExe --config $luacheckConfig @Files
    if ($LASTEXITCODE -ne 0) {
        Write-Error "luacheck failed."
        exit $LASTEXITCODE
    }

    # 3. LuaLS Static Analysis (optional if installed and not skipped)
    if ($lualsExe -and -Not $SkipLsp) {
        Write-Host "Running LuaLS static check..." -ForegroundColor Cyan
        $logDir = Join-Path $repoRoot ".tools\luals-log"
        $metaDir = Join-Path $repoRoot ".tools\luals-meta"
        if (-Not (Test-Path $logDir)) {
            New-Item -ItemType Directory -Path $logDir -Force | Out-Null
        }
        if (-Not (Test-Path $metaDir)) {
            New-Item -ItemType Directory -Path $metaDir -Force | Out-Null
        }
        $luarcPath = Join-Path $repoRoot ".luarc.json"
        $checkTarget = if ($Files.Count -eq 1) { (Resolve-Path $Files[0]).Path } else { $repoRoot }
        & $lualsExe --check $checkTarget --check_format=pretty --configpath $luarcPath --logpath $logDir --metapath $metaDir --checklevel=Error
        if ($LASTEXITCODE -ne 0) {
            Write-Error "lua-language-server --check failed."
            exit $LASTEXITCODE
        }
    }

    # 4. Unit Tests
    if (-Not $SkipTests) {
        Write-Host "Running Lua 5.1 unit tests..." -ForegroundColor Cyan
        & (Join-Path $PSScriptRoot "test.ps1")
        if ($LASTEXITCODE -ne 0) {
            Write-Error "Unit tests failed."
            exit $LASTEXITCODE
        }
    }

    Write-Host "Verification completed successfully!" -ForegroundColor Green
} finally {
    Pop-Location
}
