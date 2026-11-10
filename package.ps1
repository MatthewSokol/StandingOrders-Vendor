# Builds dist\SellAll-<version>.zip for uploading to CurseForge (version read from SellAll.toc).
# The zip holds one top-level SellAll\ folder, which is what players extract into Interface\AddOns.
$src = Join-Path $PSScriptRoot "SellAll"
$toc = Get-Content (Join-Path $src "SellAll.toc")
$version = ($toc | Select-String '^## Version:\s*(.+)$').Matches[0].Groups[1].Value.Trim()

$dist = Join-Path $PSScriptRoot "dist"
New-Item -ItemType Directory -Force $dist | Out-Null
$zip = Join-Path $dist "SellAll-$version.zip"
if (Test-Path $zip) { Remove-Item $zip }
Compress-Archive -Path $src -DestinationPath $zip
Write-Host "Built $zip"
