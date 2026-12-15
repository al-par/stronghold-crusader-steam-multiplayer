# Downloads everything build.bat and package.ps1 need into deps/ (needs git and python on PATH, no admin).
$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$deps = Join-Path $root "deps"
$external = Join-Path $root "redirectplay-src\External"
New-Item -ItemType Directory $deps -Force | Out-Null
$ProgressPreference = "SilentlyContinue"

if (-not (Test-Path "$deps\msvc\setup_x86.bat")) {
    Push-Location $deps
    python portable-msvc.py --accept-license --host x64 --target x86 --vs 2022
    Pop-Location
}

if (-not (Test-Path "$deps\directplay")) {
    git clone --depth 1 https://github.com/Olde-Skuul/directplay.git "$deps\directplay"
}
New-Item -ItemType Directory "$external\DirectX" -Force | Out-Null
Copy-Item "$deps\directplay\Include\*" "$external\DirectX" -Force

if (-not (Test-Path "$deps\steamworks")) {
    git clone --depth 1 --filter=blob:none --sparse https://github.com/julianxhokaxhiu/SteamworksSDKCI.git "$deps\steamworks"
    git -C "$deps\steamworks" sparse-checkout set steamworks_sdk/public steamworks_sdk/redistributable_bin
}
Copy-Item "$deps\steamworks\steamworks_sdk\public\steam\*" "$external\Steam" -Recurse -Force
Copy-Item "$deps\steamworks\steamworks_sdk\redistributable_bin\steam_api.dll", "$deps\steamworks\steamworks_sdk\redistributable_bin\steam_api.lib" "$external\Steam\redistributable_bin" -Force

if (-not (Test-Path "$deps\ucp3\x\ucp.dll")) {
    New-Item -ItemType Directory "$deps\ucp3" -Force | Out-Null
    Invoke-WebRequest https://github.com/UnofficialCrusaderPatch/UnofficialCrusaderPatch3/releases/download/v3.0.8/UCP3-3.0.8-284b396b82.zip -OutFile "$deps\ucp3\ucp3.zip"
    Expand-Archive "$deps\ucp3\ucp3.zip" "$deps\ucp3\x" -Force
}

Write-Host "Dependencies ready. Build with .\package.ps1"
