param([string[]]$Layers, [string]$EnvLayer)
$k = "HKCU:\Software\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers"
$exe = "D:\SteamLibrary\steamapps\common\Stronghold Crusader Extreme\Stronghold_Crusader_Extreme.exe"
foreach ($l in $Layers) {
    Set-ItemProperty $k -Name $exe -Value $l
    $psi = New-Object Diagnostics.ProcessStartInfo $exe
    $psi.UseShellExecute = $false
    $psi.WorkingDirectory = Split-Path $exe
    if ($EnvLayer) { $psi.EnvironmentVariables["__COMPAT_LAYER"] = $EnvLayer }
    try {
        $p = [Diagnostics.Process]::Start($psi)
        Start-Sleep -Milliseconds 1500
        $p.Kill()
        "OK (no elevation)  : $l  env=$EnvLayer"
    } catch {
        "NEEDS ELEVATION    : $l  env=$EnvLayer  ($($_.Exception.InnerException.Message))"
    }
}
