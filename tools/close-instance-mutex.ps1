param([int]$ProcessId, [string]$NameLike = "*FireflyStronghold*")
# Test helper: closes the game's single-instance mutex in a running copy so a second copy can start.
Add-Type @"
using System;
using System.Runtime.InteropServices;
public static class HandleCloser {
    [StructLayout(LayoutKind.Sequential)]
    struct Entry { public IntPtr Object; public IntPtr Pid; public IntPtr Handle; public uint Access; public ushort Creator; public ushort Type; public uint Attributes; public uint Reserved; }
    [DllImport("ntdll.dll")] static extern int NtQuerySystemInformation(int c, IntPtr b, int l, out int r);
    [DllImport("ntdll.dll")] static extern int NtQueryObject(IntPtr h, int c, IntPtr b, int l, out int r);
    [DllImport("kernel32.dll")] static extern IntPtr OpenProcess(uint a, bool i, int p);
    [DllImport("kernel32.dll")] static extern IntPtr GetCurrentProcess();
    [DllImport("kernel32.dll")] static extern bool CloseHandle(IntPtr h);
    [DllImport("kernel32.dll")] static extern bool DuplicateHandle(IntPtr sp, IntPtr sh, IntPtr tp, out IntPtr th, uint a, bool i, uint o);
    static string Query(IntPtr h, int cls) {
        IntPtr buf = Marshal.AllocHGlobal(4096); int r;
        try { if (NtQueryObject(h, cls, buf, 4096, out r) != 0) return null; return Marshal.PtrToStringUni(Marshal.ReadIntPtr(buf, IntPtr.Size)); }
        finally { Marshal.FreeHGlobal(buf); }
    }
    public static string Close(int pid, string pattern) {
        int size = 1 << 22; IntPtr buf; int r;
        while (true) { buf = Marshal.AllocHGlobal(size); if (NtQuerySystemInformation(64, buf, size, out r) == 0) break; Marshal.FreeHGlobal(buf); size *= 2; }
        IntPtr proc = OpenProcess(0x40, false, pid);
        string result = "not found";
        long count = Marshal.ReadIntPtr(buf).ToInt64();
        int esize = Marshal.SizeOf(typeof(Entry));
        for (long i = 0; i < count; i++) {
            Entry e = (Entry)Marshal.PtrToStructure(new IntPtr(buf.ToInt64() + IntPtr.Size * 2 + i * esize), typeof(Entry));
            if (e.Pid.ToInt64() != pid) continue;
            IntPtr dup;
            if (!DuplicateHandle(proc, e.Handle, GetCurrentProcess(), out dup, 0, false, 2)) continue;
            string type = Query(dup, 2);
            string name = type == "Mutant" ? Query(dup, 1) : null;
            CloseHandle(dup);
            if (name != null && System.Management.Automation.WildcardPattern.Get(pattern, System.Management.Automation.WildcardOptions.IgnoreCase).IsMatch(name)) {
                DuplicateHandle(proc, e.Handle, IntPtr.Zero, out dup, 0, false, 1);
                result = "closed " + name;
            }
        }
        Marshal.FreeHGlobal(buf); CloseHandle(proc);
        return result;
    }
}
"@ -ReferencedAssemblies System.Management.Automation
[HandleCloser]::Close($ProcessId, $NameLike)
