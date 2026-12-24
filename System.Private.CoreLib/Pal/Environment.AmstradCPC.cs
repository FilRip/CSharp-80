using System.Runtime.InteropServices;

namespace System
{
    public static partial class Environment
    {
        /// <summary>
        /// Clock of the CPC firmware, incremented 300 times per second
        /// </summary>
        [DllImport(Libraries.Runtime, EntryPoint = "TICKS")]
        internal static extern uint GetTime();

        /// <summary>
        /// Milliseconds since the program was started, cycles back to 0 after roughly 16 days.
        /// </summary>
        public static int TickCount => (int)(GetTime() * 10 / 3);

        // PRINTCHR also returns to the start of the line
        public static string NewLine => "\n";
    }
}
