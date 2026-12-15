# SPDX-FileCopyrightText: 2026 Juan Medina
# SPDX-License-Identifier: MIT

Write-Host "Setting up Lua 5.1 & WoW addon development tools..." -ForegroundColor Cyan

$scoopCmdObj = Get-Command scoop -ErrorAction SilentlyContinue
if ($scoopCmdObj) {
    $scoopCmd = $scoopCmdObj.Source
} else {
    $shimScoop = Join-Path $env:USERPROFILE "scoop\shims\scoop.ps1"
    if (Test-Path $shimScoop) {
        $scoopCmd = $shimScoop
    } else {
        Write-Error "Scoop is required but not installed. Install it from https://scoop.sh/ and re-run this script."
        exit 1
    }
}

$buckets = & $scoopCmd bucket list 2>&1 | Out-String
if ($buckets -notmatch "(?m)^versions\b") {
    Write-Host "Adding Scoop 'versions' bucket..." -ForegroundColor Cyan
    & $scoopCmd bucket add versions
    if ($LASTEXITCODE -ne 0) {
        Write-Error "Failed to add Scoop 'versions' bucket."
        exit $LASTEXITCODE
    }
}

$tools = @(
    @{ Name = "lua51"; Command = "lua51" },
    @{ Name = "stylua"; Command = "stylua" },
    @{ Name = "luacheck"; Command = "luacheck" },
    @{ Name = "lua-language-server"; Command = "lua-language-server" }
)

$shimDir = Join-Path $env:USERPROFILE "scoop\shims"

foreach ($tool in $tools) {
    $existing = Get-Command $tool.Command -ErrorAction SilentlyContinue
    if (-Not $existing) {
        $shimTool = Join-Path $shimDir "$($tool.Command).exe"
        if (Test-Path $shimTool) {
            $existing = Get-Command $shimTool
        }
    }
    if ($existing) {
        Write-Host "$($tool.Name) already installed: $($existing.Source)" -ForegroundColor DarkGray
    } else {
        Write-Host "Installing $($tool.Name) via Scoop..." -ForegroundColor Cyan
        & $scoopCmd install $tool.Name
        if ($LASTEXITCODE -ne 0) {
            Write-Error "Failed to install $($tool.Name)."
            exit $LASTEXITCODE
        }
    }
}

if ((Test-Path $shimDir) -and ($env:PATH -notlike "*$shimDir*")) {
    $env:PATH = "$shimDir;$env:PATH"
}

Write-Host "`nInstalled tool versions:" -ForegroundColor Green
foreach ($tool in $tools) {
    $cmd = Get-Command $tool.Command -ErrorAction SilentlyContinue
    if (-Not $cmd) {
        $candidate = Join-Path $shimDir "$($tool.Command).exe"
        if (Test-Path $candidate) {
            $cmd = Get-Command $candidate
        }
    }
    if (-Not $cmd) {
        Write-Error "$($tool.Command) not found after installation."
        exit 1
    }
    if ($tool.Command -eq "lua51") {
        $ver = cmd /c "`"$($cmd.Source)`" -v 2>&1" | Out-String
    } else {
        $ver = & $cmd.Source --version 2>&1 | Out-String
    }
    Write-Host ("  {0,-22} {1}" -f $tool.Command, $ver.Trim())
}

Write-Host "`nEnvironment setup complete!" -ForegroundColor Green
