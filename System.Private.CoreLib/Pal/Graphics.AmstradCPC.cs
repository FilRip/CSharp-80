using System.Runtime.InteropServices;

namespace System.Drawing
{
    /// <summary>
    /// The 4 pens of screen mode 1, named after the default inks of the CPC
    /// except that the background (blue) is Black and the text (yellow) is White as on other platforms
    /// </summary>
    public enum Color
    {
        Black = 0,
        White = 1,
        Cyan = 2,
        Red = 3,
    }

    public partial class Graphics
    {
        [DllImport(Libraries.Runtime, EntryPoint = "SETRES")]
        public static extern void SetPixel(int x, int y, Color color = Color.White);

        // For screen mode 1, see Amstrad.Cpc for the other modes
        // TODO: These are not part of standard MS Graphics class
        public const int ScreenWidth = 319;
        public const int ScreenHeight = 199;
    }
}
