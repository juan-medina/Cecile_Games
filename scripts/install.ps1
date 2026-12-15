# SPDX-FileCopyrightText: 2026 Juan Medina
# SPDX-License-Identifier: MIT

param(
    [string]$Flavor = "_forever_",
    [string]$WowDir = "C:\Program Files (x86)\World of Warcraft",
    [string]$Target = "",
    [switch]$WhatIf
)

$repoRoot = Split-Path $PSScriptRoot -Parent
$srcDir = Join-Path $repoRoot "src"
$tocPath = Join-Path $srcDir "Cecile_Games.toc"

if (-Not (Test-Path $tocPath)) {
    Write-Error "Addon source not found: $tocPath"
    exit 1
}

$destinations = @()

if ($Target -ne "") {
    $destinations += $Target
} else {
    if (-Not (Test-Path $WowDir)) {
        Write-Error "World of Warcraft directory not found: $WowDir"
        exit 1
    }

    if ($Flavor -eq "all") {
        $flavorDirs = Get-ChildItem -Directory $WowDir -Filter "_*_"
        foreach ($dir in $flavorDirs) {
            $addOnsDir = Join-Path $dir.FullName "Interface\AddOns"
            if (Test-Path $addOnsDir) {
                $destinations += (Join-Path $addOnsDir "Cecile_Games")
            }
        }
        if ($destinations.Count -eq 0) {
            Write-Error "No WoW flavor Interface\AddOns directories found under: $WowDir"
            exit 1
        }
    } else {
        $flavorPath = Join-Path $WowDir $Flavor
        if (-Not (Test-Path $flavorPath)) {
            Write-Error "WoW flavor directory not found: $flavorPath"
            exit 1
        }
        $destinations += (Join-Path $flavorPath "Interface\AddOns\Cecile_Games")
    }
}

foreach ($destDir in $destinations) {
    $parentDir = Split-Path $destDir -Parent
    if (-Not $WhatIf -and -Not (Test-Path $parentDir)) {
        New-Item -ItemType Directory -Path $parentDir -Force | Out-Null
    }

    if ($WhatIf) {
        Write-Host "[Dry Run] Checking mirror from $srcDir -> $destDir" -ForegroundColor Yellow
    } else {
        Write-Host "Installing $srcDir -> $destDir" -ForegroundColor Cyan
    }

    $robocopyArgs = @($srcDir, $destDir, "/MIR", "/NJH", "/NJS", "/NDL")
    if ($WhatIf) {
        $robocopyArgs += "/L"
    }

    & robocopy @robocopyArgs
    $rc = $LASTEXITCODE
    if ($rc -ge 8) {
        Write-Error "robocopy failed for '$destDir' with exit code $rc"
        exit $rc
    }
}

if ($WhatIf) {
    Write-Host "`nDry run complete (no files modified)." -ForegroundColor Green
} else {
    Write-Host "`nInstalled to $($destinations.Count) destination(s). Run /reload in World of Warcraft to load changes." -ForegroundColor Green
}
