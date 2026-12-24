using System;
using System.Drawing;
using System.Runtime.InteropServices;

namespace Amstrad
{
    /// <summary>
    /// Features of the Amstrad CPC that have no equivalent on other platforms
    /// </summary>
    public static unsafe class Cpc
    {
        [DllImport(Libraries.Runtime, EntryPoint = "FWREGS")]
        private static extern uint Firmware(ushort address, ushort af, ushort bc, ushort de, ushort hl);

        [DllImport(Libraries.Runtime, EntryPoint = "FWREGSPTR")]
        private static extern void Firmware(ushort address, CpcRegisters* registers);

        [DllImport(Libraries.Runtime, EntryPoint = "PORTOUT")]
        private static extern void PortOut(ushort port, ushort value);

        [DllImport(Libraries.Runtime, EntryPoint = "PORTIN")]
        private static extern int PortIn(ushort port);

        [DllImport(Libraries.Runtime, EntryPoint = "GETRES")]
        private static extern int GetRes(int x, int y);

        // Call a routine that only needs A
        private static uint Firmware(ushort address, int a) => Firmware(address, (ushort)(a << 8), 0, 0, 0);

        // Call a routine that needs a pair of bytes in H and L
        private static void FirmwareHL(ushort address, int h, int l) => Firmware(address, 0, 0, 0, (ushort)((h << 8) | l));

        #region Screen

        public const int ScreenHeight = 200;

        /// <summary>
        /// Width of the screen in pixels: 160, 320 or 640
        /// </summary>
        public static int ScreenWidth => 160 << Mode;

        /// <summary>
        /// Number of characters per line: 20, 40 or 80
        /// </summary>
        public static int Columns => 20 << Mode;

        /// <summary>
        /// Screen mode. Changing it clears the screen.
        /// 0: 160 x 200, 16 pens. 1: 320 x 200, 4 pens. 2: 640 x 200, 2 pens.
        /// </summary>
        public static int Mode
        {
            get => (int)((Firmware(0xBC11, 0) >> 8) & 0xFF);    // SCR GET MODE
            set => Firmware(0xBC0E, value);                     // SCR SET MODE
        }

        /// <summary>
        /// Set the color of a pen, from the next frame
        /// </summary>
        public static void SetInk(int pen, CpcColor color) => SetInk(pen, color, color);

        /// <summary>
        /// Set the color of a pen, flashing between two colors
        /// </summary>
        public static void SetInk(int pen, CpcColor color1, CpcColor color2) =>
            Firmware(0xBC32, (ushort)(pen << 8), (ushort)(((int)color1 << 8) | (int)color2), 0, 0);     // SCR SET INK

        /// <summary>
        /// Set the color of the border, from the next frame
        /// </summary>
        public static void SetBorder(CpcColor color) => SetBorder(color, color);

        /// <summary>
        /// Set the color of the border, flashing between two colors
        /// </summary>
        public static void SetBorder(CpcColor color1, CpcColor color2) =>
            Firmware(0xBC38, 0, (ushort)(((int)color1 << 8) | (int)color2), 0, 0);      // SCR SET BORDER

        /// <summary>
        /// Set how long each color of flashing inks is displayed, in 1/50 s
        /// </summary>
        public static void SetFlashing(int period1, int period2) => FirmwareHL(0xBC3E, period1, period2);   // SCR SET FLASHING

        /// <summary>
        /// Wait for the vertical retrace (50 per second), to draw without flicker
        /// </summary>
        public static void WaitVSync() => Firmware(0xBD19, 0);      // MC WAIT FLYBACK

        /// <summary>
        /// Scroll the whole screen by a line of characters, very quickly as the hardware does it
        /// </summary>
        /// <param name="up">Direction of the scrolling</param>
        /// <param name="pen">Color of the new line</param>
        public static void Scroll(bool up, int pen = 0) =>
            Firmware(0xBC4D, (ushort)(EncodePen(pen) << 8), (ushort)(up ? 0x100 : 0), 0, 0);    // SCR HW ROLL

        private static int EncodePen(int pen) => (int)((Firmware(0xBC2C, pen) >> 8) & 0xFF);    // SCR INK ENCODE

        #endregion

        #region Graphics

        /// <summary>
        /// Draw a pixel, (0, 0) is top left. The other methods of Graphics also work in all modes.
        /// </summary>
        public static void SetPixel(int x, int y, int pen) => Graphics.SetPixel(x, y, (Color)pen);

        /// <summary>
        /// Pen of a pixel, or -1 if it is out of the screen
        /// </summary>
        public static int GetPixel(int x, int y) => GetRes(x, y);

        /// <summary>
        /// Fill a rectangle, much quicker than pixel by pixel
        /// </summary>
        public static void FillRectangle(int x, int y, int width, int height, int pen)
        {
            var right = x + width;
            var bottom = y + height;
            var screenWidth = ScreenWidth;

            if (x < 0) x = 0;
            if (y < 0) y = 0;
            if (right > screenWidth) right = screenWidth;
            if (bottom > ScreenHeight) bottom = ScreenHeight;
            if (x >= right) return;

            var af = (ushort)(EncodePen(pen) << 8);
            var start = (ushort)x;
            var end = (ushort)(right - 1);
            for (; y < bottom; y++)
            {
                // Lines start from the bottom for the firmware
                Firmware(0xBC5F, af, end, start, (ushort)(ScreenHeight - 1 - y));   // SCR HORIZONTAL
            }
        }

        #endregion

        #region Text

        // Characters whose shape can be changed, their matrices are just above the stack
        public const char FirstDefinableCharacter = (char)240;
        private const ushort MatrixTable = 0xB080;

        /// <summary>
        /// Pen used to display text
        /// </summary>
        public static void SetPen(int pen) => Firmware(0xBB90, pen);        // TXT SET PEN

        /// <summary>
        /// Pen used for the background of text, and to clear the window
        /// </summary>
        public static void SetPaper(int pen) => Firmware(0xBB96, pen);      // TXT SET PAPER

        /// <summary>
        /// Display text without erasing its background
        /// </summary>
        public static void SetTransparent(bool transparent) => Firmware(0xBB9F, transparent ? 1 : 0);  // TXT SET BACK

        /// <summary>
        /// Limit text to a part of the screen, in characters. Console positions are then relative to it.
        /// </summary>
        public static void SetWindow(int left, int top, int width, int height) =>
            Firmware(0xBB66, 0, 0, (ushort)(((left + width - 1) << 8) | (top + height - 1)), (ushort)((left << 8) | top));  // TXT WIN ENABLE

        /// <summary>
        /// Change the shape of a character, like SYMBOL in BASIC
        /// </summary>
        /// <param name="character">240 to 255</param>
        /// <param name="row0">Top row, the most significant bit is the leftmost pixel</param>
        public static void DefineCharacter(char character, byte row0, byte row1, byte row2, byte row3, byte row4, byte row5, byte row6, byte row7)
        {
            if (character < FirstDefinableCharacter || character > 255) return;

            // Without a table for them, all characters are read from ROM
            if ((Firmware(0xBBAE, 0) & 1) == 0)     // TXT GET M TABLE
            {
                Firmware(0xBBAB, 0, 0, FirstDefinableCharacter, MatrixTable);   // TXT SET M TABLE
            }

            var matrix = (byte*)(MatrixTable + ((character - FirstDefinableCharacter) * 8));
            matrix[0] = row0;
            matrix[1] = row1;
            matrix[2] = row2;
            matrix[3] = row3;
            matrix[4] = row4;
            matrix[5] = row5;
            matrix[6] = row6;
            matrix[7] = row7;
        }

        #endregion

        #region Keyboard and joysticks

        /// <summary>
        /// Is a key pressed at this moment. Any number of keys can be tested, unlike with Console.ReadKey
        /// </summary>
        public static bool IsKeyDown(CpcKey key) => (Firmware(0xBB1E, (int)key) & 0x40) == 0;   // KM TEST KEY

        /// <summary>
        /// State of the first joystick
        /// </summary>
        public static CpcJoystick Joystick1 => (CpcJoystick)((Firmware(0xBB24, 0) >> 24) & 0x3F);   // KM GET JOYSTICK

        /// <summary>
        /// State of the second joystick
        /// </summary>
        public static CpcJoystick Joystick2 => (CpcJoystick)((Firmware(0xBB24, 0) >> 16) & 0x3F);

        /// <summary>
        /// Forget the keys that were pressed but not read yet
        /// </summary>
        public static void ClearKeys()
        {
            while (Console.KeyAvailable)
            {
                Console.ReadKey(true);
            }
        }

        #endregion

        #region Sound

        /// <summary>
        /// Play a sound without waiting for its end. Up to 5 sounds can be waiting for each channel.
        /// </summary>
        /// <param name="channels">Sum of 1 (A), 2 (B) and 4 (C)</param>
        /// <param name="tonePeriod">62500 / frequency in Hz, 0 for no tone</param>
        /// <param name="duration">In 1/100 s</param>
        /// <param name="volume">0 to 15</param>
        /// <param name="noise">Period of the noise, 1 to 31, or 0 for no noise</param>
        /// <param name="volumeEnvelope">Number given to DefineVolumeEnvelope, or 0</param>
        /// <param name="toneEnvelope">Number given to DefineToneEnvelope, or 0</param>
        /// <returns>false if the queue of a channel is full</returns>
        public static bool PlaySound(int channels, int tonePeriod, int duration, int volume = 15, int noise = 0, int volumeEnvelope = 0, int toneEnvelope = 0)
        {
            byte* sound = stackalloc byte[9];
            sound[0] = (byte)channels;
            sound[1] = (byte)volumeEnvelope;
            sound[2] = (byte)toneEnvelope;
            sound[3] = (byte)tonePeriod;
            sound[4] = (byte)(tonePeriod >> 8);
            sound[5] = (byte)noise;
            sound[6] = (byte)volume;
            sound[7] = (byte)duration;
            sound[8] = (byte)(duration >> 8);

            return (Firmware(0xBCAA, 0, 0, 0, (ushort)sound) & 1) != 0;     // SOUND QUEUE
        }

        /// <summary>
        /// Stop all sounds
        /// </summary>
        public static void StopSounds() => Firmware(0xBCA7, 0);     // SOUND RESET

        /// <summary>
        /// Define how the volume of a sound changes
        /// </summary>
        /// <param name="number">1 to 15</param>
        /// <param name="steps">Number of changes, 1 to 127</param>
        /// <param name="change">Added to the volume at each step, can be negative</param>
        /// <param name="pause">Time between steps in 1/100 s</param>
        public static void DefineVolumeEnvelope(int number, int steps, int change, int pause) =>
            DefineEnvelope(0xBCBC, number, steps, change, pause);       // SOUND AMPL ENVELOPE

        /// <summary>
        /// Define how the tone period of a sound changes
        /// </summary>
        /// <param name="number">1 to 15</param>
        /// <param name="steps">Number of changes, 1 to 239</param>
        /// <param name="change">Added to the tone period at each step, can be negative</param>
        /// <param name="pause">Time between steps in 1/100 s</param>
        public static void DefineToneEnvelope(int number, int steps, int change, int pause) =>
            DefineEnvelope(0xBCBF, number, steps, change, pause);       // SOUND TONE ENVELOPE

        private static void DefineEnvelope(ushort routine, int number, int steps, int change, int pause)
        {
            byte* envelope = stackalloc byte[4];
            envelope[0] = 1;    // Number of sections
            envelope[1] = (byte)steps;
            envelope[2] = (byte)change;
            envelope[3] = (byte)pause;

            Firmware(routine, (ushort)(number << 8), 0, 0, (ushort)envelope);
        }

        #endregion

        #region Machine

        /// <summary>
        /// Model of the CPC: 464, 664 or 6128
        /// </summary>
        public static int Model
        {
            get
            {
                // KL PROBE ROM returns the version of BASIC in H
                var version = Firmware(0xB915, 0) >> 24;
                return version == 0 ? 464 : version == 1 ? 664 : 6128;
            }
        }

        /// <summary>
        /// Call any routine of the firmware. Memory given to it must be between 4000h and BFFFh,
        /// which is the case of local variables but not of the start of the heap.
        /// </summary>
        public static void CallFirmware(ushort address, ref CpcRegisters registers)
        {
            fixed (CpcRegisters* pointer = &registers)
            {
                Firmware(address, pointer);
            }
        }

        /// <summary>
        /// Write to a port, for direct access to the Gate Array (7Fxxh), the CRTC (BCxxh, BDxxh), ...
        /// </summary>
        public static void Out(ushort port, byte value) => PortOut(port, value);

        /// <summary>
        /// Read from a port
        /// </summary>
        public static byte In(ushort port) => (byte)PortIn(port);

        #endregion
    }
}
