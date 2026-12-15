$ErrorActionPreference = "Stop"
$payload = Join-Path (Split-Path -Parent $MyInvocation.MyCommand.Path) "payload"

function Say($text, $color = "Gray") { Write-Host $text -ForegroundColor $color }
function Fail($text) { Say ""; Say $text Red; Say ""; Read-Host "Press Enter to close"; exit 1 }

Say "Stronghold Crusader - Steam multiplayer + borderless setup" Cyan
Say ""

$steam = (Get-ItemProperty "HKCU:\Software\Valve\Steam" -ErrorAction SilentlyContinue).SteamPath
if (-not $steam) { Fail "Steam is not installed." }
$steam = $steam -replace "/", "\"
$steamExe = Join-Path $steam "steam.exe"

# Steam app id -> executable name. The Extreme exe is used for Extreme HD, the other for Crusader HD.
$apps = [ordered]@{ "16700" = "Stronghold_Crusader_Extreme.exe"; "40970" = "Stronghold Crusader.exe" }

$libraries = @($steam)
$vdf = Join-Path $steam "steamapps\libraryfolders.vdf"
if (Test-Path $vdf) {
    foreach ($m in [regex]::Matches((Get-Content $vdf -Raw), '"path"\s+"([^"]+)"')) {
        $libraries += $m.Groups[1].Value -replace "\\\\", "\"
    }
}

$installs = @()
foreach ($appId in $apps.Keys) {
    foreach ($lib in $libraries | Select-Object -Unique) {
        $manifest = Join-Path $lib "steamapps\appmanifest_$appId.acf"
        if (-not (Test-Path $manifest)) { continue }
        $dir = [regex]::Match((Get-Content $manifest -Raw), '"installdir"\s+"([^"]+)"').Groups[1].Value
        $game = Join-Path $lib "steamapps\common\$dir"
        if (Test-Path (Join-Path $game $apps[$appId])) {
            $installs += [pscustomobject]@{ AppId = $appId; Folder = $game; Exe = $apps[$appId] }
            break
        }
    }
}
if (-not $installs) { Fail "Could not find Stronghold Crusader HD or Crusader Extreme HD in your Steam library." }

if (Get-Process Stronghold_Crusader_Extreme, "Stronghold Crusader" -ErrorAction SilentlyContinue) {
    Fail "Close Stronghold Crusader first, then run this again."
}

foreach ($install in $installs) {
    $game = $install.Folder
    Say "Installing into $game"
    if (-not (Test-Path (Join-Path $game "binkw32_real.dll"))) {
        Copy-Item (Join-Path $game "binkw32.dll") (Join-Path $game "binkw32_real.dll")
    }
    Copy-Item (Join-Path $payload "*") $game -Recurse -Force
    Copy-Item (Join-Path $payload "binkw32_ucp.dll") (Join-Path $game "binkw32.dll") -Force
    New-Item -ItemType Directory (Join-Path $game "ucp\plugins") -Force | Out-Null
}

# DirectPlay is an optional Windows feature; the game cannot do multiplayer without it.
if (-not (Test-Path (Join-Path $env:WINDIR "SysWOW64\dplayx.dll"))) {
    Say ""
    Say "Turning on the Windows DirectPlay feature (Windows will ask for permission)..." Yellow
    try {
        Start-Process dism.exe "/Online /Enable-Feature /FeatureName:DirectPlay /All /NoRestart" -Verb RunAs -Wait
    } catch {
        Say "DirectPlay was not enabled. Multiplayer needs it: search Windows for 'Turn Windows features on or off' > Legacy Components > DirectPlay." Red
    }
}

# The launcher has to be set as the Steam launch option. Steam rewrites its config on exit, so it must be closed while we edit.
$steamWasRunning = [bool](Get-Process steam -ErrorAction SilentlyContinue)
if ($steamWasRunning) {
    Say ""
    Say "Restarting Steam to apply the launch option..." Yellow
    Start-Process $steamExe "-shutdown"
    for ($i = 0; $i -lt 60 -and (Get-Process steam -ErrorAction SilentlyContinue); $i++) { Start-Sleep -Milliseconds 500 }
    if (Get-Process steam -ErrorAction SilentlyContinue) { Fail "Steam did not close. Exit Steam yourself, then run this again." }
}

function Set-LaunchOption($configPath, $appId, $launcher) {
    $value = '\"' + ($launcher -replace '\\', '\\') + '\" %command%'
    $text = [IO.File]::ReadAllText($configPath)
    $apps = [regex]::Match($text, '(?m)^(\t+)"apps"\r?\n\1\{')
    if (-not $apps.Success) { return }
    $indent = $apps.Groups[1].Value + "`t"
    $line = "$indent`t`"LaunchOptions`"`t`t`"$value`""
    $app = [regex]::Match($text.Substring($apps.Index), "(?m)^$indent`"$appId`"\r?\n$indent\{")
    if ($app.Success) {
        $start = $apps.Index + $app.Index + $app.Length
        $end = $text.IndexOf("`n$indent}", $start)
        $block = $text.Substring($start, $end - $start)
        $existing = [regex]::Match($block, "(?m)^$indent`t`"LaunchOptions`"`t`t`"(.*)`"\r?$")
        if ($existing.Success) {
            $old = $existing.Groups[1].Value
            if ($old -and $old -notmatch 'CrusaderLauncher|%command%') { $line = $line.Substring(0, $line.Length - 1) + " $old`"" }
            $block = $block.Remove($existing.Index, $existing.Length).Insert($existing.Index, $line)
        } else {
            $block = "`n$line" + $block
        }
        $text = $text.Substring(0, $start) + $block + $text.Substring($end)
    } else {
        $text = $text.Insert($apps.Index + $apps.Length, "`n$indent`"$appId`"`n$indent{`n$line`n$indent}")
    }
    [IO.File]::WriteAllText($configPath, $text)
}

$configs = Get-ChildItem (Join-Path $steam "userdata\*\config\localconfig.vdf") -ErrorAction SilentlyContinue
if (-not $configs) { Say "No Steam user config found; log into Steam once, then run this again." Red }
foreach ($config in $configs) {
    foreach ($install in $installs) {
        Set-LaunchOption $config.FullName $install.AppId (Join-Path $install.Folder "CrusaderLauncher.exe")
    }
}

if ($steamWasRunning) { Start-Process $steamExe }

Say ""
Say "Done!" Green
Say ""
Say "Play: launch the game from Steam as usual."
Say "Host: Multiplayer > Steamworks Connection > Host. Your friends can then use 'Join Game' on you in Steam, or you can right-click them > Invite to Game."
Say "Join: with the game closed, accept the Steam invite (or right-click the host > Join Game) and it starts straight into their lobby."
Say "      If the game is already open: Multiplayer > Steamworks Connection > Join and pick the [Friend] game."
Say "Custom maps: the host picks it in the lobby and the game sends it to everyone."
Say ""
Read-Host "Press Enter to close"
