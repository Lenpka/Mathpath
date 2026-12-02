# Mathpath launcher. Downloads the latest GitHub release and starts the game.
# Players run Play-Mathpath.bat. The repository is launcher\repo.txt ("owner/name").
$ErrorActionPreference = "Stop"

function Read-Repo {
    $file = Join-Path $PSScriptRoot "repo.txt"
    if (-not (Test-Path $file)) { throw "Missing $file" }
    foreach ($line in Get-Content -Path $file -Encoding UTF8) {
        $t = $line.Trim()
        if ($t -and -not $t.StartsWith("#")) { return $t }
    }
    throw "launcher\repo.txt has no owner/name"
}

function Say($text) { Write-Host $text }

$root = Join-Path $env:LOCALAPPDATA "Mathpath"
$game = Join-Path $root "game"
$state = Join-Path $root "installed.txt"
New-Item -ItemType Directory -Force -Path $root | Out-Null

$repo = Read-Repo
$installed = ""
if (Test-Path $state) { $installed = (Get-Content -Path $state -Raw -Encoding UTF8).Trim() }

function Start-Game {
    $exe = Join-Path $game "Mathpath.exe"
    if (-not (Test-Path $exe)) { throw "Mathpath.exe was not in the release." }
    Say "Запуск Mathpath."
    Start-Process -FilePath $exe -WorkingDirectory $game
}

function Release-OrNull {
    param($RepoName)
    $uri = "https://api.github.com/repos/$RepoName/releases/latest"
    try {
        return Invoke-RestMethod -Uri $uri -Headers @{
            "User-Agent" = "MathpathLauncher"
            "Accept"     = "application/vnd.github+json"
        }
    } catch {
        $code = $null
        if ($_.Exception.Response) { $code = [int]$_.Exception.Response.StatusCode }
        if ($code -eq 404) { return $null }
        throw
    }
}

Say "Проверяю обновление ($repo)..."
try {
    $rel = Release-OrNull $repo
} catch {
    if (Test-Path (Join-Path $game "Mathpath.exe")) {
        Say "Сеть недоступна. Запускаю уже установленную версию."
        Start-Game
        exit 0
    }
    Say "Не удалось спросить GitHub об обновлении: $($_.Exception.Message)"
    exit 1
}

if (-not $rel) {
    if (Test-Path (Join-Path $game "Mathpath.exe")) {
        Say "На GitHub ещё нет релиза. Запускаю уже установленную версию."
        Start-Game
        exit 0
    }
    Say @"
Сборки ещё нет.
Репозиторий: https://github.com/$repo
Когда автор выложит релиз с файлом Mathpath-windows.zip, этот лаунчер скачает его сам.
"@
    exit 1
}

$tag = [string]$rel.tag_name
if ($tag -eq $installed -and (Test-Path (Join-Path $game "Mathpath.exe"))) {
    Say "Уже стоит $tag."
    Start-Game
    exit 0
}

$asset = $rel.assets | Where-Object { $_.name -eq "Mathpath-windows.zip" } | Select-Object -First 1
if (-not $asset) {
    Say "В релизе $tag нет файла Mathpath-windows.zip."
    exit 1
}

if (Get-Process -Name "Mathpath" -ErrorAction SilentlyContinue) {
    Say "Mathpath сейчас запущен. Закрой игру и запусти лаунчер снова."
    exit 1
}

$zip = Join-Path $root "Mathpath-windows.zip"
$staging = Join-Path $root "staging"
Say "Скачиваю $tag..."
Invoke-WebRequest -Uri $asset.browser_download_url -OutFile $zip -UseBasicParsing

if (Test-Path $staging) { Remove-Item $staging -Recurse -Force }
New-Item -ItemType Directory -Force -Path $staging | Out-Null
Expand-Archive -Path $zip -DestinationPath $staging -Force

$found = Get-ChildItem -Path $staging -Filter "Mathpath.exe" -Recurse | Select-Object -First 1
if (-not $found) {
    Say "В архиве нет Mathpath.exe."
    exit 1
}

if (Test-Path $game) { Remove-Item $game -Recurse -Force }
New-Item -ItemType Directory -Force -Path $game | Out-Null
Copy-Item -Path (Join-Path $found.Directory.FullName "*") -Destination $game -Recurse -Force
Set-Content -Path $state -Value $tag -Encoding UTF8
Remove-Item $staging -Recurse -Force
Remove-Item $zip -Force

Say "Установлено $tag."
Start-Game
exit 0
