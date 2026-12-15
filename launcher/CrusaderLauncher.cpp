// Steam launch option: "<game folder>\CrusaderLauncher.exe" %command%
//
// Steam's signed install script sets Windows XP compatibility mode on the game
// before every launch, which makes Windows run it as administrator (UAC prompt,
// no overlay). Steam has already written that flag by the time it starts this
// launcher, so we strip it and then start the game with Steam's arguments.

#define WIN32_LEAN_AND_MEAN
#include <Windows.h>
#include <shellapi.h>

#include <string>

namespace
{

void RemoveElevatingLayers(std::wstring const& exePath)
{
	HKEY hKey = NULL;
	if (RegOpenKeyExW(HKEY_CURRENT_USER, L"Software\\Microsoft\\Windows NT\\CurrentVersion\\AppCompatFlags\\Layers",
		0, KEY_QUERY_VALUE | KEY_SET_VALUE, &hKey) != ERROR_SUCCESS)
	{
		return;
	}

	wchar_t szValue[512]{};
	DWORD size = sizeof(szValue) - sizeof(wchar_t);
	DWORD type = 0;
	if (RegQueryValueExW(hKey, exePath.c_str(), nullptr, &type, reinterpret_cast<LPBYTE>(szValue), &size) == ERROR_SUCCESS && type == REG_SZ)
	{
		std::wstring layers = std::wstring(L" ") + szValue + L" ";
		bool changed = false;
		for (wchar_t const* szLayer : { L"WINXPSP3", L"WINXPSP2", L"RUNASADMIN" })
		{
			std::wstring const token = std::wstring(L" ") + szLayer + L" ";
			for (size_t pos; (pos = layers.find(token)) != std::wstring::npos;)
			{
				layers.erase(pos, token.size() - 1);
				changed = true;
			}
		}
		if (changed)
		{
			size_t const first = layers.find_first_not_of(L' ');
			size_t const last = layers.find_last_not_of(L' ');
			layers = first == std::wstring::npos ? std::wstring() : layers.substr(first, last - first + 1);
			RegSetValueExW(hKey, exePath.c_str(), 0, REG_SZ, reinterpret_cast<BYTE const*>(layers.c_str()),
				static_cast<DWORD>((layers.size() + 1) * sizeof(wchar_t)));
		}
	}
	RegCloseKey(hKey);
}

// The raw command line after our own executable, with Steam's quoting intact.
std::wstring ArgumentsAfterSelf(wchar_t const* szCommandLine)
{
	wchar_t const* p = szCommandLine;
	if (*p == L'"')
	{
		p = wcschr(p + 1, L'"');
		p = p ? p + 1 : szCommandLine + wcslen(szCommandLine);
	}
	else
	{
		while (*p && *p != L' ' && *p != L'\t')
		{
			++p;
		}
	}
	while (*p == L' ' || *p == L'\t')
	{
		++p;
	}
	return p;
}

std::wstring Directory(std::wstring const& path)
{
	size_t const slash = path.find_last_of(L"\\/");
	return slash == std::wstring::npos ? std::wstring() : path.substr(0, slash);
}

std::wstring FullPath(std::wstring const& path)
{
	wchar_t szFull[MAX_PATH]{};
	DWORD const length = GetFullPathNameW(path.c_str(), MAX_PATH, szFull, nullptr);
	return length > 0 && length < MAX_PATH ? std::wstring(szFull) : path;
}

}

int WINAPI wWinMain(HINSTANCE, HINSTANCE, LPWSTR, int)
{
	wchar_t szSelf[MAX_PATH]{};
	GetModuleFileNameW(NULL, szSelf, MAX_PATH);
	std::wstring const selfDir = Directory(szSelf);

	std::wstring gameExe;
	std::wstring commandLine = ArgumentsAfterSelf(GetCommandLineW());

	int argc = 0;
	LPWSTR* argv = CommandLineToArgvW(GetCommandLineW(), &argc);
	if (argv && argc > 1 && lstrlenW(argv[1]) > 4 && lstrcmpiW(argv[1] + lstrlenW(argv[1]) - 4, L".exe") == 0)
	{
		gameExe = FullPath(argv[1]);
	}
	if (argv)
	{
		LocalFree(argv);
	}

	// Started without %command% (by hand, or launch options missing it).
	if (gameExe.empty())
	{
		for (wchar_t const* szName : { L"Stronghold_Crusader_Extreme.exe", L"Stronghold Crusader.exe" })
		{
			std::wstring const candidate = selfDir + L"\\" + szName;
			if (GetFileAttributesW(candidate.c_str()) != INVALID_FILE_ATTRIBUTES)
			{
				gameExe = candidate;
				break;
			}
		}
		if (gameExe.empty())
		{
			MessageBoxW(NULL, L"Could not find Stronghold Crusader next to CrusaderLauncher.exe.", L"Crusader Launcher", MB_ICONERROR);
			return 1;
		}
		commandLine = L"\"" + gameExe + L"\" " + commandLine;
	}

	// Accepted lobby invites arrive as "+connect_lobby <id>"; the game only knows
	// "+connect <address>", which RedirectPlay resolves to the Steam lobby.
	for (size_t pos; (pos = commandLine.find(L"+connect_lobby")) != std::wstring::npos;)
	{
		commandLine.replace(pos, wcslen(L"+connect_lobby"), L"+connect");
	}

	RemoveElevatingLayers(gameExe);

	std::wstring const gameDir = Directory(gameExe);
	STARTUPINFOW startupInfo{ sizeof(startupInfo) };
	PROCESS_INFORMATION processInfo{};
	if (!CreateProcessW(gameExe.c_str(), commandLine.data(), nullptr, nullptr, FALSE, 0, nullptr,
		gameDir.empty() ? nullptr : gameDir.c_str(), &startupInfo, &processInfo))
	{
		wchar_t szMessage[512];
		wsprintfW(szMessage, L"Could not start the game (error %lu).", GetLastError());
		MessageBoxW(NULL, szMessage, L"Crusader Launcher", MB_ICONERROR);
		return 1;
	}

	// Stay alive while the game runs so Steam keeps showing it as in-game.
	WaitForSingleObject(processInfo.hProcess, INFINITE);
	DWORD exitCode = 0;
	GetExitCodeProcess(processInfo.hProcess, &exitCode);
	CloseHandle(processInfo.hThread);
	CloseHandle(processInfo.hProcess);
	return static_cast<int>(exitCode);
}
