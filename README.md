# Stronghold Crusader: Steam multiplayer + borderless

Play **Stronghold Crusader HD** and **Crusader Extreme HD** online with Steam friends: Steam invites and "Join Game", no GameRanger, no Flash, no port forwarding. Also makes the game borderless fullscreen.

**[Download CrusaderSteamSetup.exe](https://github.com/al-par/stronghold-crusader-steam-multiplayer/releases/latest/download/CrusaderSteamSetup.exe)** and run it once. Everyone who plays needs it. Then launch the game from Steam as usual.

## Playing
1. Host: **Multiplayer > Steamworks Connection > Host**.
2. In Steam, right-click a friend > **Invite to Game**.
3. Your friend accepts with the game closed and lands in your lobby. With the game already open: **Multiplayer > Steamworks Connection > Join** and pick the `[Friend]` game.

Connections go through Steam's networking (direct when possible, otherwise Valve's relays), so strict NAT and carrier-grade NAT work.

## How it works
1. **[RedirectPlay](https://github.com/gynt/RedirectPlay)** (`redirectplay-src/`): a `dplayx.dll` proxy that adds a "Steamworks Connection" DirectPlay service provider backed by Steam lobbies, a Steam game server, and Steam networking sockets. Changes here: updated for the current Steamworks SDK, and hosting skips the settings dialog (hold **Shift** while clicking Host to show it).
2. **Invites**: RedirectPlay sets Steam's rich presence `connect` to `+connect <lobby id>`. The game has a leftover GameRanger switch `+connect <address>`, and RedirectPlay resolves a lobby id given there to the Steam lobby, so an invite launches the game straight into the lobby.
3. **`CrusaderLauncher.exe`** (`launcher/`), set as the Steam launch option `"...\CrusaderLauncher.exe" %command%`. Steam's signed install script puts the game in Windows XP compatibility mode before every launch, which forces it to run as administrator (UAC prompt). The launcher removes that flag, rewrites `+connect_lobby` to `+connect`, and starts the game.
4. **Borderless**: [UCP3](https://github.com/UnofficialCrusaderPatch/UnofficialCrusaderPatch3) with only the `graphicsApiReplacer` module (DirectX 11 output) enabled.
5. **Installer** (`friend-kit/`): finds the game in any Steam library, copies the files, sets the launch option for apps 16700 and 40970 (restarts Steam), and enables Windows DirectPlay if needed.

## Building
Needs git and Python; no admin or Visual Studio install.
1. `.\setup-deps.ps1` downloads a portable MSVC, the DirectPlay and Steamworks headers, and UCP3 into `deps/`.
2. `.\package.ps1` builds `build\dplayx.dll`, `build\CrusaderLauncher.exe`, and `dist\CrusaderSteamSetup.exe`.

## Contributing
This project is community-run. Pull requests and new maintainers are welcome; see [GOVERNANCE.md](GOVERNANCE.md) for how decisions are made and how to become a maintainer.

## License
MIT; see [LICENSE](LICENSE). Third-party components keep their own licenses: [THIRD_PARTY_NOTICES](THIRD_PARTY_NOTICES).
