# Pack a GameMaker Windows export and publish it as a GitHub release.
# Players then get it from Play-Mathpath.bat.
#
#   powershell -ExecutionPolicy Bypass -File tools\publish-release.ps1 -ExportDir "C:\path\to\export" -Version 0.1.0
#
# -ExportDir is the folder that contains Mathpath.exe (the Create Executable output).
# The release must contain an asset named exactly Mathpath-windows.zip.
param(
    [Parameter(Mandatory = $true)][string]$ExportDir,
    [string]$Version = "",
    [string]$Notes = ""
)
$ErrorActionPreference = "Stop"

$repoRoot = Split-Path $PSScriptRoot -Parent
$repoFile = Join-Path $repoRoot "launcher\repo.txt"
$repo = $null
foreach ($line in Get-Content -Path $repoFile -Encoding UTF8) {
    $t = $line.Trim()
    if ($t -and -not $t.StartsWith("#")) { $repo = $t; break }
}
if (-not $repo) { throw "launcher\repo.txt has no owner/name" }

if (-not $Version) {
    $Version = (Get-Content -Path (Join-Path $repoRoot "version.txt") -Raw -Encoding UTF8).Trim()
}
if ($Version -notmatch '^\d+\.\d+\.\d+$') {
    throw "Version must look like 0.1.0 (got '$Version')."
}

$export = Resolve-Path $ExportDir
$exe = Get-ChildItem -Path $export -Filter "Mathpath.exe" -Recurse | Select-Object -First 1
if (-not $exe) { throw "Mathpath.exe not found under $export. Export Windows from GameMaker first (Build -> Create Executable)." }
$payload = $exe.Directory.FullName

$dist = Join-Path $repoRoot "dist"
New-Item -ItemType Directory -Force -Path $dist | Out-Null
$gameZip = Join-Path $dist "Mathpath-windows.zip"
$launcherZip = Join-Path $dist "Mathpath-launcher.zip"
if (Test-Path $gameZip) { Remove-Item $gameZip -Force }
if (Test-Path $launcherZip) { Remove-Item $launcherZip -Force }

Write-Host "Packing $payload"
Compress-Archive -Path (Join-Path $payload "*") -DestinationPath $gameZip
$pack = Join-Path $dist "_pack"
if (Test-Path $pack) { Remove-Item $pack -Recurse -Force }
New-Item -ItemType Directory -Force -Path $pack | Out-Null
Copy-Item (Join-Path $repoRoot "Play-Mathpath.bat") $pack
Copy-Item (Join-Path $repoRoot "launcher") (Join-Path $pack "launcher") -Recurse
Copy-Item (Join-Path $repoRoot "guide_app") (Join-Path $pack "guide_app") -Recurse
Compress-Archive -Path (Join-Path $pack "*") -DestinationPath $launcherZip
Remove-Item $pack -Recurse -Force

Set-Content -Path (Join-Path $repoRoot "version.txt") -Value $Version -Encoding ASCII
Write-Host "Wrote version.txt = $Version"
Write-Host "Zips:"
Write-Host "  $gameZip"
Write-Host "  $launcherZip"

$gh = Get-Command gh -ErrorAction SilentlyContinue
if (-not $gh) {
    Write-Host ""
    Write-Host "GitHub CLI (gh) is not installed, so the release was not uploaded."
    Write-Host "Install https://cli.github.com/ then run:  gh auth login"
    Write-Host "Upload both zips to https://github.com/$repo/releases/new"
    Write-Host "Tag: v$Version    Asset name must stay Mathpath-windows.zip"
    exit 0
}

if (-not $Notes) {
    $Notes = "Windows build $Version. Run Play-Mathpath.bat (or the launcher zip) to install and update."
}
$tag = "v$Version"
Write-Host "Publishing $tag to $repo"
& gh release create $tag $gameZip $launcherZip --repo $repo --title "Mathpath $Version" --notes $Notes
if ($LASTEXITCODE -ne 0) { throw "gh release create failed." }
Write-Host "Release: https://github.com/$repo/releases/tag/$tag"
