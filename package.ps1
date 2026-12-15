$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$build = Join-Path $root "build"
$ucp = Join-Path $root "deps\ucp3\x"
$kit = Join-Path $build "kit"
$payload = Join-Path $kit "payload"

cmd /c "`"$root\build.bat`""
if ($LASTEXITCODE -ne 0) { throw "build.bat failed" }

Remove-Item $kit -Recurse -Force -ErrorAction SilentlyContinue
New-Item -ItemType Directory "$payload\ucp\modules" -Force | Out-Null
Copy-Item "$root\friend-kit\install.ps1" $kit
Copy-Item "$build\dplayx.dll", "$build\steam_api.dll", "$build\CrusaderLauncher.exe", "$root\friend-kit\ucp-config.yml" $payload
Copy-Item "$ucp\ucp.dll", "$ucp\lua.dll", "$ucp\RPS.dll", "$ucp\binkw32_ucp.dll" $payload
Copy-Item "$ucp\ucp\code.zip", "$ucp\ucp\ucp-version.yml", "$ucp\ucp\extension-store.yml", "$ucp\ucp\extension-store.yml.sig" "$payload\ucp"
Copy-Item "$ucp\ucp\modules\winProcHandler-0.2.0.zip*", "$ucp\ucp\modules\graphicsApiReplacer-1.3.0.zip*" "$payload\ucp\modules"

Remove-Item "$build\kit.zip" -ErrorAction SilentlyContinue
Compress-Archive "$kit\*" "$build\kit.zip"

$dist = Join-Path $root "dist"
New-Item -ItemType Directory $dist -Force | Out-Null
Set-Content "$build\setup.rc" "KIT RCDATA `"$($build -replace '\\', '\\')\\kit.zip`""
$setup = Join-Path $root "friend-kit\setup\CrusaderSteamSetup.cpp"
cmd /c "call `"$root\deps\msvc\setup_x86.bat`" && rc /nologo /fo `"$build\setup.res`" `"$build\setup.rc`" && cl /nologo /O2 /MT /EHsc /std:c++20 /W3 /DUNICODE /D_UNICODE /Fo`"$build\launcher-obj\\`" /Fe`"$dist\CrusaderSteamSetup.exe`" `"$setup`" `"$build\setup.res`" /link /SUBSYSTEM:WINDOWS /MANIFEST:EMBED `"/MANIFESTUAC:level='asInvoker' uiAccess='false'`" user32.lib"
if ($LASTEXITCODE -ne 0) { throw "setup build failed" }
Get-Item "$dist\CrusaderSteamSetup.exe" | Select-Object FullName, Length
