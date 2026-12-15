param([string]$AppId, [string]$Launcher)
# Steam must not be running: it rewrites localconfig.vdf on exit.
$steam = ((Get-ItemProperty HKCU:\Software\Valve\Steam).SteamPath) -replace "/", "\"
$value = '\"' + ($Launcher -replace '\\', '\\') + '\" %command%'
foreach ($cfg in Get-ChildItem "$steam\userdata\*\config\localconfig.vdf") {
    $text = [IO.File]::ReadAllText($cfg.FullName)
    $apps = [regex]::Match($text, '(?m)^(\t+)"apps"\r?\n\1\{')
    if (-not $apps.Success) { continue }
    $indent = $apps.Groups[1].Value + "`t"
    $app = [regex]::Match($text.Substring($apps.Index), "(?m)^$indent`"$AppId`"\r?\n$indent\{")
    $line = "$indent`t`"LaunchOptions`"`t`t`"$value`""
    if ($app.Success) {
        $start = $apps.Index + $app.Index + $app.Length
        $end = $text.IndexOf("`n$indent}", $start)
        $block = $text.Substring($start, $end - $start)
        $existing = [regex]::Match($block, "(?m)^$indent`t`"LaunchOptions`"`t`t`"(.*)`"\r?$")
        if ($existing.Success) {
            $block = $block.Remove($existing.Index, $existing.Length).Insert($existing.Index, $line)
        } else {
            $block = "`n$line" + $block
        }
        $text = $text.Substring(0, $start) + $block + $text.Substring($end)
    } else {
        $insert = $apps.Index + $apps.Length
        $text = $text.Insert($insert, "`n$indent`"$AppId`"`n$indent{`n$line`n$indent}")
    }
    [IO.File]::WriteAllText($cfg.FullName, $text)
    "Set launch options for $AppId in $($cfg.FullName)"
}
