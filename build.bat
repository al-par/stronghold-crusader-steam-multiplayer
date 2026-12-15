@echo off
setlocal
call "%~dp0deps\msvc\setup_x86.bat"

set SRC=%~dp0redirectplay-src\RedirectPlay
set EXT=%~dp0redirectplay-src\External
set OUT=%~dp0build
if not exist "%OUT%\obj" mkdir "%OUT%\obj"

pushd "%SRC%"

rc /nologo /fo "%OUT%\obj\RedirectPlay.res" RedirectPlay.rc || goto :fail

cl /nologo /c /O2 /MT /EHsc /GR- /std:c++20 /permissive- /W3 /utf-8 /wd4828 /I"%EXT%\DirectX" ^
  /DINITGUID /D_CRT_SECURE_NO_WARNINGS /DWIN32 /DNDEBUG /D_WINDOWS /D_USRDLL /DUNICODE /D_UNICODE ^
  /I"%EXT%" /I. /Fo"%OUT%\obj\\" ^
  "%EXT%\MinHook\src\buffer.c" "%EXT%\MinHook\src\hde\hde32.c" "%EXT%\MinHook\src\hook.c" "%EXT%\MinHook\src\trampoline.c" ^
  COM\ClassFactory.cpp COM\ComObject.cpp ^
  DirectPlay\CompoundAddress.cpp DirectPlay\DirectPlay.cpp DirectPlay\DirectPlayLobby.cpp DirectPlay\Utils.cpp ^
  dllmain.cpp dplay.cpp dplobby.cpp LibRelay\LibRelay.cpp Log.cpp ServiceProviders\Registration.cpp ^
  ServiceProviders\Steamworks\Client\Dialogs.cpp ServiceProviders\Steamworks\Client\SteamPlayClient.cpp ^
  ServiceProviders\Steamworks\Messages\MessageSender.cpp ^
  ServiceProviders\Steamworks\Server\SteamLobbyServer.cpp ServiceProviders\Steamworks\Server\SteamPlayServer.cpp ^
  ServiceProviders\Steamworks\SessionList\SteamLobbiesRequest.cpp ServiceProviders\Steamworks\SessionList\SteamServersRequest.cpp ^
  ServiceProviders\Steamworks\SteamPlayProvider.cpp ServiceProviders\Steamworks\SteamPlayUtilities.cpp ^
  || goto :fail

link /nologo /DLL /OUT:"%OUT%\dplayx.dll" /DEF:dplayx.def /OPT:REF /OPT:ICF ^
  "%OUT%\obj\*.obj" "%OUT%\obj\RedirectPlay.res" ^
  "%EXT%\Steam\redistributable_bin\steam_api.lib" user32.lib ole32.lib advapi32.lib shell32.lib ^
  || goto :fail

copy /y "%EXT%\Steam\redistributable_bin\steam_api.dll" "%OUT%\steam_api.dll" >nul
popd
if not exist "%OUT%\launcher-obj" mkdir "%OUT%\launcher-obj"
cl /nologo /O2 /MT /EHsc /std:c++20 /W3 /DUNICODE /D_UNICODE /Fo"%OUT%\launcher-obj\\" /Fe"%OUT%\CrusaderLauncher.exe" ^
  "%~dp0launcher\CrusaderLauncher.cpp" /link /SUBSYSTEM:WINDOWS /MANIFEST:EMBED "/MANIFESTUAC:level='asInvoker' uiAccess='false'" user32.lib advapi32.lib shell32.lib ^
  || goto :fail
echo BUILD OK
exit /b 0

:fail
popd
echo BUILD FAILED
exit /b 1
