# Builds the CurseForge upload: dist\SellAll-<version>.zip with one top-level SellAll\ folder (version from
# the .toc). Runs the offline checks first and refuses to build if they fail.
# Lessons from earlier releases (WaterboyReimagined\release.ps1): zip entries use forward slashes
# (Compress-Archive on Windows PowerShell 5.1 writes backslashes), and every entry is dated 00:00 UTC of
# today, like the commits, so the zip doesn't show when you worked.
$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem

$root = $PSScriptRoot
$src = Join-Path $root "SellAll"

node (Join-Path $root "tools\check-all.js")
if ($LASTEXITCODE -ne 0) { throw "Offline checks failed: fix them before packaging." }

$toc = Get-Content (Join-Path $src "SellAll.toc")
$version = ($toc | Where-Object { $_ -match '^## Version:\s*(.+)$' } | ForEach-Object { $Matches[1].Trim() }) | Select-Object -First 1
if (-not $version) { throw "No '## Version:' line in the .toc" }

$dist = Join-Path $root "dist"
New-Item -ItemType Directory -Force $dist | Out-Null
$zipPath = Join-Path $dist "SellAll-$version.zip"
if (Test-Path $zipPath) { Remove-Item $zipPath -Force }

# SellAll\LICENSE.txt is already inside the addon folder.
$files = @(Get-ChildItem $src -Recurse -File | ForEach-Object {
    @{ Path = $_.FullName; Entry = "SellAll/" + $_.FullName.Substring($src.Length + 1).Replace('\', '/') }
})

$stamp = [DateTimeOffset]::new([DateTime]::UtcNow.Date, [TimeSpan]::Zero)
$zip = [System.IO.Compression.ZipFile]::Open($zipPath, [System.IO.Compression.ZipArchiveMode]::Create)
try {
    foreach ($f in $files) {
        $entry = $zip.CreateEntry($f.Entry, [System.IO.Compression.CompressionLevel]::Optimal)
        $entry.LastWriteTime = $stamp
        $out = $entry.Open()
        $in = [System.IO.File]::OpenRead($f.Path)
        try { $in.CopyTo($out) } finally { $in.Dispose(); $out.Dispose() }
    }
} finally { $zip.Dispose() }

Write-Host ""
Write-Host "Built $zipPath ($($files.Count) files):"
$files | ForEach-Object { Write-Host "  $($_.Entry)" }
