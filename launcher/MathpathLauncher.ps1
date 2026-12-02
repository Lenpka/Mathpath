# Mathpath launcher window. Serves launcher\ui and installs the latest GitHub release on PLAY.
$ErrorActionPreference = "Stop"

function Read-Repo {
    $file = Join-Path $PSScriptRoot "repo.txt"
    foreach ($line in Get-Content -Path $file -Encoding UTF8) {
        $t = $line.Trim()
        if ($t -and -not $t.StartsWith("#")) { return $t }
    }
    throw "launcher\repo.txt has no owner/name"
}

$Root = Join-Path $env:LOCALAPPDATA "Mathpath"
$Game = Join-Path $Root "game"
$StateFile = Join-Path $Root "installed.txt"
$Ui = Join-Path $PSScriptRoot "ui"
$Guide = Join-Path (Split-Path $PSScriptRoot -Parent) "guide_app\index.html"
New-Item -ItemType Directory -Force -Path $Root | Out-Null
$Repo = Read-Repo

function Get-Installed {
    if (Test-Path $StateFile) { return (Get-Content -Path $StateFile -Raw -Encoding UTF8).Trim() }
    return ""
}

function Format-Playtime($seconds) {
    $s = [int]$seconds
    if ($s -lt 0) { $s = 0 }
    $h = [math]::Floor($s / 3600)
    $m = [math]::Floor(($s % 3600) / 60)
    return "$h h $m m"
}

function Read-Notebook {
    $dirs = @($Root, $Game, (Join-Path $env:LOCALAPPDATA "Mathpath"))
    $files = @()
    foreach ($dir in $dirs) {
        if (-not (Test-Path $dir)) { continue }
        $files += Get-ChildItem -Path $dir -Filter "*.sav" -File -ErrorAction SilentlyContinue
    }
    $rank = @{ "notebook_1.sav" = 1; "notebook_2.sav" = 2; "notebook_3.sav" = 3; "scratch.sav" = 4 }
    $pick = $files | Where-Object { $rank.ContainsKey($_.Name) } | Sort-Object { $rank[$_.Name] }, LastWriteTime -Descending | Select-Object -First 1
    if (-not $pick) { return $null }
    $text = [IO.File]::ReadAllText($pick.FullName)
    $nl = $text.IndexOf("`n")
    if ($nl -lt 0) { return $null }
    $body = $text.Substring($nl + 1).Trim([char]0).Trim()
    try { $data = $body | ConvertFrom-Json } catch { return $null }
    $titles = @{ "notebook_1.sav" = "SAVE FILE 1"; "notebook_2.sav" = "SAVE FILE 2"; "notebook_3.sav" = "SAVE FILE 3"; "scratch.sav" = "SCRATCH PAPER" }
    $abilities = @()
    if ($data.player.abilities) { $abilities = @($data.player.abilities) }
    function Pct($ids) {
        $have = 0
        foreach ($id in $ids) { if ($abilities -contains $id) { $have++ } }
        return [int](100 * $have / $ids.Count)
    }
    $place = [string]$data.meta.place
    if (-not $place) { $place = "University" }
    return @{
        slot     = $titles[$pick.Name]
        place    = $place
        name     = [string]$data.meta.name
        playtime = (Format-Playtime $data.meta.playtime)
        math     = (Pct @("estimation", "visualization", "rigor", "qed"))
        physics  = (Pct @("inertia", "momentum", "elasticity", "conservation"))
        chemistry = (Pct @("catalyst", "titration", "exothermic", "synthesis"))
    }
}

function Get-Release($RepoName) {
    $uri = "https://api.github.com/repos/$RepoName/releases/latest"
    try {
        return Invoke-RestMethod -Uri $uri -Headers @{
            "User-Agent" = "MathpathLauncher"
            "Accept"     = "application/vnd.github+json"
        }
    } catch {
        $code = 0
        if ($_.Exception.Response) { $code = [int]$_.Exception.Response.StatusCode }
        if ($code -eq 404) { return $null }
        throw
    }
}

function Install-Release($rel) {
    $tag = [string]$rel.tag_name
    $installed = Get-Installed
    $exe = Join-Path $Game "Mathpath.exe"
    if ($tag -eq $installed -and (Test-Path $exe)) {
        return @{ ok = $true; message = "Already on $tag. Starting."; start = $true }
    }
    $asset = $rel.assets | Where-Object { $_.name -eq "Mathpath-windows.zip" } | Select-Object -First 1
    if (-not $asset) {
        return @{ ok = $false; message = "Release $tag has no Mathpath-windows.zip."; start = $false }
    }
    if (Get-Process -Name "Mathpath" -ErrorAction SilentlyContinue) {
        return @{ ok = $false; message = "Mathpath is already running. Close it, then press PLAY."; start = $false }
    }
    $zip = Join-Path $Root "Mathpath-windows.zip"
    $staging = Join-Path $Root "staging"
    Invoke-WebRequest -Uri $asset.browser_download_url -OutFile $zip -UseBasicParsing
    if (Test-Path $staging) { Remove-Item $staging -Recurse -Force }
    New-Item -ItemType Directory -Force -Path $staging | Out-Null
    Expand-Archive -Path $zip -DestinationPath $staging -Force
    $found = Get-ChildItem -Path $staging -Filter "Mathpath.exe" -Recurse | Select-Object -First 1
    if (-not $found) {
        return @{ ok = $false; message = "The zip has no Mathpath.exe."; start = $false }
    }
    if (Test-Path $Game) { Remove-Item $Game -Recurse -Force }
    New-Item -ItemType Directory -Force -Path $Game | Out-Null
    Copy-Item -Path (Join-Path $found.Directory.FullName "*") -Destination $Game -Recurse -Force
    Set-Content -Path $StateFile -Value $tag -Encoding UTF8
    Remove-Item $staging -Recurse -Force -ErrorAction SilentlyContinue
    Remove-Item $zip -Force -ErrorAction SilentlyContinue
    return @{ ok = $true; message = "Installed $tag. Starting."; start = $true }
}

function Start-Game {
    $exe = Join-Path $Game "Mathpath.exe"
    if (-not (Test-Path $exe)) { return $false }
    Start-Process -FilePath $exe -WorkingDirectory $Game | Out-Null
    return $true
}

function Play-Game {
    try {
        $rel = Get-Release $Repo
    } catch {
        if (Start-Game) { return @{ ok = $true; message = "Offline. Started the installed game." } }
        return @{ ok = $false; message = "Could not reach GitHub, and no game is installed." }
    }
    if (-not $rel) {
        if (Start-Game) { return @{ ok = $true; message = "No release yet. Started the installed game." } }
        return @{ ok = $false; message = "No release yet. Publish Mathpath-windows.zip on GitHub, then press PLAY." }
    }
    $step = Install-Release $rel
    if ($step.start) {
        if (-not (Start-Game)) { return @{ ok = $false; message = "Installed, but Mathpath.exe is missing." } }
    }
    return @{ ok = $step.ok; message = $step.message }
}

function Send-Bytes($ctx, $bytes, $type, $code) {
    $ctx.Response.StatusCode = $code
    $ctx.Response.ContentType = $type
    $ctx.Response.ContentLength64 = $bytes.Length
    $ctx.Response.OutputStream.Write($bytes, 0, $bytes.Length)
    $ctx.Response.OutputStream.Close()
}

function Send-Json($ctx, $obj, $code) {
    $json = $obj | ConvertTo-Json -Compress -Depth 5
    Send-Bytes $ctx ([Text.Encoding]::UTF8.GetBytes($json)) "application/json; charset=utf-8" $code
}

function Send-File($ctx, $path) {
    $ext = [IO.Path]::GetExtension($path).ToLowerInvariant()
    $type = "application/octet-stream"
    if ($ext -eq ".html") { $type = "text/html; charset=utf-8" }
    elseif ($ext -eq ".css") { $type = "text/css; charset=utf-8" }
    elseif ($ext -eq ".js") { $type = "text/javascript; charset=utf-8" }
    Send-Bytes $ctx ([IO.File]::ReadAllBytes($path)) $type 200
}

function Find-Browser {
    $candidates = @(
        "${env:ProgramFiles}\Microsoft\Edge\Application\msedge.exe",
        "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe",
        "${env:ProgramFiles}\Google\Chrome\Application\chrome.exe",
        "${env:ProgramFiles(x86)}\Google\Chrome\Application\chrome.exe"
    )
    foreach ($c in $candidates) { if (Test-Path $c) { return $c } }
    return $null
}

$listener = New-Object System.Net.HttpListener
$port = 47321
$listener.Prefixes.Add("http://127.0.0.1:$port/")
try { $listener.Start() }
catch {
    Write-Host "Could not open the launcher window: $($_.Exception.Message)"
    exit 1
}

$url = "http://127.0.0.1:$port/"
$browser = Find-Browser
$proc = $null
if ($browser) {
    $profile = Join-Path $Root "window"
    $proc = Start-Process -FilePath $browser -ArgumentList @(
        "--app=$url",
        "--window-size=1180,720",
        "--user-data-dir=$profile"
    ) -PassThru
} else {
    Start-Process $url | Out-Null
}
Write-Host "Launcher: $url"

$quit = $false
$seenPing = $false
$lastPing = Get-Date
while ($listener.IsListening -and -not $quit) {
    $async = $listener.BeginGetContext($null, $null)
    while (-not $async.AsyncWaitHandle.WaitOne(400)) {
        if ($seenPing -and ((Get-Date) - $lastPing).TotalSeconds -gt 6) { $quit = $true; break }
    }
    if ($quit -or -not $listener.IsListening) { break }
    if (-not $async.IsCompleted) { continue }
    $ctx = $listener.EndGetContext($async)
    $path = $ctx.Request.Url.AbsolutePath
    try {
        if ($path -eq "/guide") {
            if (Test-Path $Guide) { Send-File $ctx $Guide }
            else { Send-Bytes $ctx ([Text.Encoding]::UTF8.GetBytes("Guide is not built yet.")) "text/plain; charset=utf-8" 404 }
        } elseif ($path -eq "/" -or $path -eq "/index.html") {
            Send-File $ctx (Join-Path $Ui "index.html")
        } elseif ($path -eq "/style.css" -or $path -eq "/app.js") {
            $file = Join-Path $Ui ($path.TrimStart("/"))
            if (-not (Test-Path $file)) { Send-Bytes $ctx ([Text.Encoding]::ASCII.GetBytes("missing")) "text/plain" 404 }
            else { Send-File $ctx $file }
        } elseif ($path -eq "/api/state") {
            Send-Json $ctx @{
                repo      = $Repo
                installed = (Get-Installed)
                hasGame   = (Test-Path (Join-Path $Game "Mathpath.exe"))
                save      = (Read-Notebook)
            } 200
        } elseif ($path -eq "/api/play" -and $ctx.Request.HttpMethod -eq "POST") {
            $result = Play-Game
            Send-Json $ctx $result 200
        } elseif ($path -eq "/api/ping") {
            $seenPing = $true
            $lastPing = Get-Date
            Send-Bytes $ctx ([Text.Encoding]::ASCII.GetBytes("ok")) "text/plain" 200
        } elseif ($path -eq "/api/quit") {
            Send-Json $ctx @{ ok = $true } 200
            $quit = $true
        } else {
            Send-Bytes $ctx ([Text.Encoding]::ASCII.GetBytes("no")) "text/plain" 404
        }
    } catch {
        try { Send-Json $ctx @{ ok = $false; message = $_.Exception.Message } 500 } catch {}
    }
}

$listener.Stop()
$listener.Close()
if ($proc -and -not $proc.HasExited) {
    try { Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue } catch {}
}
exit 0
