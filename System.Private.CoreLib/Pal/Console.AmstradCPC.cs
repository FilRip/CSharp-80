using Internal.Runtime;
using System.Runtime.InteropServices;
using System.Threading;

namespace System
{
    public static partial class Console
    {
        [DllImport(Libraries.Runtime, EntryPoint = "READLINE")]
        private static unsafe extern string InternalReadLine(EEType* stringEEType);

        public static unsafe string ReadLine()
        {
            return InternalReadLine(EEType.Of<string>());
        }

        [DllImport(Libraries.Runtime, EntryPoint = "SetXY")]
        private static unsafe extern void SetConsoleCursorPosition(sbyte x, sbyte y);

        public static unsafe void SetCursorPosition(int x, int y)
        {
            SetConsoleCursorPosition((sbyte)x, (sbyte)y);
        }

        [DllImport(Libraries.Runtime, EntryPoint = "KeyAvail")]
        private static unsafe extern bool KeyAvail();

        // Waits for a key and returns its firmware character
        [DllImport(Libraries.Runtime, EntryPoint = "WaitKey")]
        private static unsafe extern int WaitKey();

        public static bool KeyAvailable => KeyAvail();
        public static ConsoleKeyInfo ReadKey() => ReadKey(false);
        public static ConsoleKeyInfo ReadKey(bool intercept)
        {
            var c = WaitKey();
            var key = c;

            if (c >= 'a' && c <= 'z')
            {
                key = c - 32;
            }
            else if (c >= 240 && c <= 243)
            {
                // Cursor keys: up, down, left, right
                key = c switch
                {
                    240 => (int)ConsoleKey.UpArrow,
                    241 => (int)ConsoleKey.DownArrow,
                    242 => (int)ConsoleKey.LeftArrow,
                    _ => (int)ConsoleKey.RightArrow,
                };
                c = 0;
            }
            else if (c == 127)
            {
                // DEL
                c = key = (int)ConsoleKey.Backspace;
            }
            else if (c == 252)
            {
                // ESC
                c = key = (int)ConsoleKey.Escape;
            }
            else if (c == 16)
            {
                // CLR
                key = (int)ConsoleKey.Clear;
            }
            else if (c > 32 && (c < '0' || c > '9') && (c < 'A' || c > 'Z'))
            {
                // Punctuation, whose codes would be mistaken for the ones of other keys
                key = (int)ConsoleKey.None;
            }

            // display key if required
            if (!intercept && c >= 32)
            {
                Write((char)c);
            }

            return new ConsoleKeyInfo((char)c, (ConsoleKey)key, false, false, false);
        }

        // Screen mode 1
        public static int WindowHeight { get { return 25; } }
        public static int WindowWidth { get { return 40; } }

        [DllImport(Libraries.Runtime, EntryPoint = "Beep")]
        private static extern void InternalBeep(int tonePeriod, int durationInHundredths);

        public static void Beep()
        {
            const int BeepFrequencyInHz = 800;
            const int BeepDurationInMs = 200;
            Beep(BeepFrequencyInHz, BeepDurationInMs);
        }

        public static void Beep(int frequencyInHertz, int durationInMilliseconds)
        {
            // The sound chip runs at 1 MHz and divides its clock by 16
            const int SoundClockInHertz = 62500;
            const int MaxTonePeriod = 4095;

            var tonePeriod = SoundClockInHertz / frequencyInHertz;
            if (tonePeriod > MaxTonePeriod) tonePeriod = MaxTonePeriod;

            var durationInHundredths = durationInMilliseconds / 10;
            if (durationInHundredths > 0)
            {
                InternalBeep(tonePeriod, durationInHundredths);
            }

            Thread.Sleep(durationInMilliseconds);
        }
    }
}
