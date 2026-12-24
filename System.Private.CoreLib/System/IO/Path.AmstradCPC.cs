namespace System.IO
{
    public static partial class Path
    {
        // Expands the given path to a fully qualified path.
        public static string GetFullPath(string path)
        {
            throw new PlatformNotSupportedException();
        }

        private unsafe static bool ExistsCore(string fullPath)
        {
            throw new PlatformNotSupportedException();
        }
    }
}
