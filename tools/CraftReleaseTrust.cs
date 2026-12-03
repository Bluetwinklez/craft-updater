using System;
using System.Runtime.InteropServices;

public static class CraftReleaseTrust
{
    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    private struct FileInfo
    {
        public uint Size;
        [MarshalAs(UnmanagedType.LPWStr)]
        public string Path;
        public IntPtr FileHandle;
        public IntPtr KnownSubject;
    }

    [StructLayout(LayoutKind.Sequential)]
    private struct TrustData
    {
        public uint Size;
        public IntPtr PolicyCallbackData;
        public IntPtr SipClientData;
        public uint UiChoice;
        public uint RevocationChecks;
        public uint UnionChoice;
        public IntPtr FileInfo;
        public uint StateAction;
        public IntPtr StateData;
        public IntPtr UrlReference;
        public uint ProviderFlags;
        public uint UiContext;
        public IntPtr SignatureSettings;
    }

    [DllImport("wintrust.dll", ExactSpelling = true)]
    private static extern uint WinVerifyTrust(IntPtr window, ref Guid action, ref TrustData data);

    public static bool HasUntrustedRoot(string path)
    {
        var verifyAuthenticode = new Guid("00AAC56B-CD44-11D0-8CC2-00C04FC295EE");
        var file = new FileInfo { Size = (uint)Marshal.SizeOf(typeof(FileInfo)), Path = path };
        var buffer = Marshal.AllocHGlobal((int)file.Size);
        try
        {
            Marshal.StructureToPtr(file, buffer, false);
            try
            {
                var data = new TrustData
                {
                    Size = (uint)Marshal.SizeOf(typeof(TrustData)),
                    UiChoice = 2, // WTD_UI_NONE
                    UnionChoice = 1, // WTD_CHOICE_FILE
                    ProviderFlags = 0x1000 // WTD_CACHE_ONLY_URL_RETRIEVAL
                };
                data.FileInfo = buffer;
                return WinVerifyTrust(new IntPtr(-1), ref verifyAuthenticode, ref data) == 0x800B0109u;
            }
            finally
            {
                Marshal.DestroyStructure(buffer, typeof(FileInfo));
            }
        }
        finally
        {
            Marshal.FreeHGlobal(buffer);
        }
    }
}
