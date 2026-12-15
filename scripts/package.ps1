# SPDX-FileCopyrightText: 2026 Juan Medina
# SPDX-License-Identifier: MIT

param(
    [string]$Version = "",
    [string]$OutputDir = ""
)

$repoRoot = Split-Path $PSScriptRoot -Parent
$srcDir = Join-Path $repoRoot "src"
$tocPath = Join-Path $srcDir "Cecile_Games.toc"
$licensePath = Join-Path $repoRoot "LICENSE"

if (-Not (Test-Path $tocPath)) {
    Write-Error "Addon source not found: $tocPath"
    exit 1
}

if ($Version -eq "") {
    $verLine = Select-String -Path $tocPath -Pattern "^##\s*Version:\s*(.+)$" | Select-Object -First 1
    if (-Not $verLine) {
        Write-Error "Version tag not found in: $tocPath"
        exit 1
    }
    $Version = $verLine.Matches[0].Groups[1].Value.Trim()
}

if ($OutputDir -eq "") {
    $OutputDir = Join-Path $repoRoot "dist"
}

if (-Not (Test-Path $OutputDir)) {
    New-Item -ItemType Directory -Path $OutputDir -Force | Out-Null
}

$zipPath = Join-Path $OutputDir ("Cecile_Games-v" + $Version + ".zip")
if (Test-Path $zipPath) {
    Remove-Item -Path $zipPath -Force
}

Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem

$files = Get-ChildItem -Path $srcDir -Recurse -File | Sort-Object FullName
$count = 0
$archive = [System.IO.Compression.ZipFile]::Open($zipPath, [System.IO.Compression.ZipArchiveMode]::Create)
try {
    foreach ($file in $files) {
        $rel = $file.FullName.Substring($srcDir.Length + 1).Replace("\", "/")
        if ($rel -eq "media/icon.png") {
            continue
        }
        $entryName = "Cecile_Games/" + $rel
        [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile(
            $archive,
            $file.FullName,
            $entryName,
            [System.IO.Compression.CompressionLevel]::Optimal
        ) | Out-Null
        $count++
    }

    if (Test-Path $licensePath) {
        [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile(
            $archive,
            $licensePath,
            "Cecile_Games/LICENSE",
            [System.IO.Compression.CompressionLevel]::Optimal
        ) | Out-Null
        $count++
    }
} finally {
    $archive.Dispose()
}

$sizeKb = [math]::Round((Get-Item $zipPath).Length / 1KB, 1)
Write-Host ("Created {0} ({1} files, {2} KB)" -f $zipPath, $count, $sizeKb) -ForegroundColor Green
