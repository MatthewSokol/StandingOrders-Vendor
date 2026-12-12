# Builds dist\StandingOrders_Vendor-<version>.zip for uploading to CurseForge. The version comes from the vX.Y.Z tag on HEAD
# and fills the .toc's @project-version@ (the BigWigs packager does the same from the tag).
# Test build from an untagged commit: -Version 1.2.3-test
# The zip holds one top-level StandingOrders_Vendor/ folder. Lessons from earlier releases (WaterboyReimagined\release.ps1):
# entries use forward slashes (Compress-Archive on Windows PowerShell 5.1 writes backslashes) and are dated
# 00:00 UTC of today, like the commits, so the zip doesn't show when you worked.
param([string]$Version)
$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
$src = Join-Path $PSScriptRoot "StandingOrders_Vendor"

$tag = $null
if (-not $Version) {
    # git writes to stderr on an untagged commit, which "Stop" would turn into an error
    $ErrorActionPreference = "Continue"
    $tag = git -C $PSScriptRoot describe --tags --exact-match --match "v[0-9]*" 2>$null
    $ErrorActionPreference = "Stop"
    if (-not $tag) { Write-Error "HEAD has no release tag. Tag the release on main first (git tag vX.Y.Z), or pass -Version for a test build."; exit 1 }
    $Version = $tag -replace "^v", ""
}
$tocVersion = $Version # plain X.Y.Z in the .toc, from the tag or -Version

$dist = Join-Path $PSScriptRoot "dist"
New-Item -ItemType Directory -Force $dist | Out-Null

# The release notes for CurseForge: every CHANGELOG.md entry from this version's down to the previous release tag's
# (betas included: a plain vX.Y.Z tag, never one with a suffix). A test build (-Version) takes this entry alone.
$changelog = [IO.File]::ReadAllText((Join-Path $PSScriptRoot "CHANGELOG.md")).Replace("`r`n", "`n")
$start = [regex]::Match($changelog, "(?m)^## \[" + [regex]::Escape($Version) + "\]")
if ($start.Success) {
    $rest = $changelog.Substring($start.Index)
    $prev = $null
    if ($tag) {
        $ErrorActionPreference = "Continue"
        $prev = git -C $PSScriptRoot describe --tags --abbrev=0 --match "v[0-9]*.[0-9]*.[0-9]*" --exclude "*-*" "$tag^" 2>$null
        $ErrorActionPreference = "Stop"
    }
    $next = if ($prev) { "(?m)^## \[" + [regex]::Escape(($prev -replace '^v', '')) + "\]" } else { "(?m)(?<!\A)^## \[" }
    $end = [regex]::Match($rest, $next)
    $notes = if ($end.Success) { $rest.Substring(0, $end.Index) } else { $rest }
} else {
    $notes = "## [$Version]`n`nTest build.`n"
}
[IO.File]::WriteAllText((Join-Path $dist "StandingOrders_Vendor-$Version-changelog.md"), $notes.TrimEnd() + "`n")
$zipPath = Join-Path $dist "StandingOrders_Vendor-$Version.zip"
if (Test-Path $zipPath) { Remove-Item $zipPath -Force }

$stamp = [DateTimeOffset]::new([DateTime]::UtcNow.Date, [TimeSpan]::Zero)
# DemoShots.lua (the demo's screenshot mode) is for development only: it and its #@do-not-package@ TOC block stay out.
$files = @(Get-ChildItem $src -Recurse -File | Where-Object { $_.Name -ne "DemoShots.lua" })
$zip = [System.IO.Compression.ZipFile]::Open($zipPath, [System.IO.Compression.ZipArchiveMode]::Create)
try {
    foreach ($f in $files) {
        $name = "StandingOrders_Vendor/" + $f.FullName.Substring($src.Length + 1).Replace('\', '/')
        $entry = $zip.CreateEntry($name, [System.IO.Compression.CompressionLevel]::Optimal)
        $entry.LastWriteTime = $stamp
        if ($f.Extension -eq ".toc") {
            # fill the version token, keeping the file's bytes otherwise
            $bytes = [Text.Encoding]::UTF8.GetBytes(([IO.File]::ReadAllText($f.FullName).Replace("@project-version@", $tocVersion) -replace "(?ms)^#@do-not-package@.*?^#@end-do-not-package@\r?\n", ""))
        } else {
            $bytes = [IO.File]::ReadAllBytes($f.FullName)
        }
        $out = $entry.Open()
        try { $out.Write($bytes, 0, $bytes.Length) } finally { $out.Dispose() }
    }
} finally { $zip.Dispose() }

Write-Host "Built $zipPath ($($files.Count) files, version $tocVersion)"
