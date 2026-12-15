// One-file installer: unpacks the embedded kit (install.ps1 + payload) to a temp
// folder and runs install.ps1 in a console window.

#define WIN32_LEAN_AND_MEAN
#include <Windows.h>

#include <string>

int WINAPI wWinMain(HINSTANCE hInstance, HINSTANCE, LPWSTR, int)
{
	HRSRC hResource = FindResourceW(hInstance, L"KIT", RT_RCDATA);
	HGLOBAL hData = hResource ? LoadResource(hInstance, hResource) : NULL;
	void const* pData = hData ? LockResource(hData) : nullptr;
	DWORD const size = hResource ? SizeofResource(hInstance, hResource) : 0;
	if (!pData || !size)
	{
		MessageBoxW(NULL, L"The installer is damaged. Download it again.", L"Crusader Steam Setup", MB_ICONERROR);
		return 1;
	}

	wchar_t szTemp[MAX_PATH]{};
	GetTempPathW(MAX_PATH, szTemp);
	std::wstring const dir = std::wstring(szTemp) + L"CrusaderSteamSetup";
	std::wstring const zip = dir + L".zip";

	HANDLE hFile = CreateFileW(zip.c_str(), GENERIC_WRITE, 0, nullptr, CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, NULL);
	DWORD written = 0;
	bool const ok = hFile != INVALID_HANDLE_VALUE && WriteFile(hFile, pData, size, &written, nullptr) && written == size;
	if (hFile != INVALID_HANDLE_VALUE)
	{
		CloseHandle(hFile);
	}
	if (!ok)
	{
		MessageBoxW(NULL, L"Could not write to the temp folder.", L"Crusader Steam Setup", MB_ICONERROR);
		return 1;
	}

	std::wstring commandLine =
		L"powershell.exe -NoProfile -ExecutionPolicy Bypass -Command \""
		L"$ProgressPreference='SilentlyContinue'; "
		L"Remove-Item -LiteralPath '" + dir + L"' -Recurse -Force -ErrorAction SilentlyContinue; "
		L"Expand-Archive -LiteralPath '" + zip + L"' -DestinationPath '" + dir + L"' -Force; "
		L"& '" + dir + L"\\install.ps1'\"";

	STARTUPINFOW startupInfo{ sizeof(startupInfo) };
	PROCESS_INFORMATION processInfo{};
	if (!CreateProcessW(nullptr, commandLine.data(), nullptr, nullptr, FALSE, CREATE_NEW_CONSOLE, nullptr, nullptr, &startupInfo, &processInfo))
	{
		MessageBoxW(NULL, L"Could not start PowerShell.", L"Crusader Steam Setup", MB_ICONERROR);
		return 1;
	}
	WaitForSingleObject(processInfo.hProcess, INFINITE);
	CloseHandle(processInfo.hThread);
	CloseHandle(processInfo.hProcess);
	DeleteFileW(zip.c_str());
	return 0;
}
