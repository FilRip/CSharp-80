using Microsoft.Win32;

namespace System.IO
{
    public static partial class RandomAccess
    {
        internal static unsafe int ReadAtOffset(SafeFileHandle handle, Span<byte> buffer, int fileOffset)
        {
            throw new PlatformNotSupportedException();
        }
    }
}
