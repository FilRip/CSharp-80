using Amstrad;
using System;

namespace DemoCPC
{
    /// <summary>
    /// Shows the features of the Amstrad.Cpc class, press a key to go to the next screen
    /// </summary>
    public static class Program
    {
        private const char Ship = Cpc.FirstDefinableCharacter;
        private const char Star = (char)(Cpc.FirstDefinableCharacter + 1);

        public static void Main()
        {
            ShowColors();
            ShowWindows();
            ShowGame();
        }

        // Mode 0: 16 pens among 27 colors
        private static void ShowColors()
        {
            Cpc.Mode = 0;
            Cpc.SetBorder(CpcColor.Black);
            Cpc.SetInk(0, CpcColor.Black);
            for (int pen = 1; pen < 16; pen++)
            {
                Cpc.SetInk(pen, (CpcColor)(pen + 11));
                Cpc.FillRectangle(pen * 10 - 10, 40, 10, 100, pen);
            }

            Cpc.SetPen(15);
            Console.SetCursorPosition(2, 1);
            Console.Write("C# on a CPC");
            Console.Write(Cpc.Model);

            Cpc.SetTransparent(true);
            Cpc.SetPen(0);
            Console.SetCursorPosition(6, 10);
            Console.Write("16 PENS");
            Cpc.SetTransparent(false);

            // Rotate the colors, in step with the screen
            int shift = 0;
            Cpc.ClearKeys();
            while (!Console.KeyAvailable)
            {
                for (int i = 0; i < 5; i++)
                {
                    Cpc.WaitVSync();
                }

                shift = (shift + 1) % 15;
                for (int pen = 1; pen < 16; pen++)
                {
                    Cpc.SetInk(pen, (CpcColor)(12 + ((pen + shift) % 15)));
                }
            }
        }

        // Mode 2: 80 columns, with text windows
        private static void ShowWindows()
        {
            Cpc.Mode = 2;
            Cpc.SetBorder(CpcColor.Blue);
            Cpc.SetInk(0, CpcColor.Blue);
            Cpc.SetInk(1, CpcColor.BrightWhite);
            Cpc.SetPen(1);

            Console.Write("Mode 2: ");
            Console.Write(Console.WindowWidth);
            Console.Write(" columns, ");
            Console.Write(Cpc.ScreenWidth);
            Console.WriteLine(" pixels");

            Cpc.FillRectangle(76, 36, 248, 136, 1);
            Cpc.SetWindow(10, 5, 30, 16);
            Console.Clear();
            for (int line = 1; line <= 30; line++)
            {
                Console.WriteLine();
                Console.Write("This window scrolls, line ");
                Console.Write(line);
            }

            Cpc.SetWindow(45, 5, 30, 16);
            Cpc.SetPaper(1);
            Cpc.SetPen(0);
            Console.Clear();
            Console.Write("Reversed text");

            WaitKey();
        }

        // Mode 1: characters, keys, joystick and sounds
        private static void ShowGame()
        {
            const int StarCount = 12;

            Cpc.Mode = 1;
            Cpc.SetWindow(0, 0, 40, 25);
            Cpc.SetPaper(0);
            Cpc.SetBorder(CpcColor.Black);
            Cpc.SetInk(0, CpcColor.Black);
            Cpc.SetInk(1, CpcColor.BrightWhite);
            Cpc.SetInk(2, CpcColor.BrightYellow, CpcColor.Orange);
            Cpc.SetInk(3, CpcColor.BrightCyan);
            Cpc.SetFlashing(5, 5);
            Console.Clear();

            Cpc.DefineCharacter(Ship, 0x18, 0x18, 0x3C, 0x3C, 0x7E, 0xFF, 0xDB, 0x81);
            Cpc.DefineCharacter(Star, 0x00, 0x10, 0x10, 0x7C, 0x38, 0x6C, 0x44, 0x00);

            // The volume decreases, and the tone goes up
            Cpc.DefineVolumeEnvelope(1, 15, -1, 2);
            Cpc.DefineToneEnvelope(1, 30, -4, 1);

            Cpc.SetPen(1);
            Console.Write("Catch the stars: arrows or joystick, ESC");

            Cpc.SetPen(2);
            uint random = (uint)Environment.TickCount;
            for (int i = 0; i < StarCount; i++)
            {
                random = random * 1103515245 + 12345;
                int starX = (int)((random >> 16) % 38) + 1;
                int starY = 3 + (i * 7 % 20);
                WriteAt(starX, starY, Star);
            }

            int x = 20;
            int y = 12;
            int score = 0;
            Cpc.SetPen(3);
            WriteAt(x, y, Ship);

            while (!Cpc.IsKeyDown(CpcKey.Esc) && score < StarCount)
            {
                CpcJoystick joystick = Cpc.Joystick1;
                int newX = x;
                int newY = y;
                if ((joystick & CpcJoystick.Left) != 0 || Cpc.IsKeyDown(CpcKey.Left))
                    newX--;
                if ((joystick & CpcJoystick.Right) != 0 || Cpc.IsKeyDown(CpcKey.Right))
                    newX++;
                if ((joystick & CpcJoystick.Up) != 0 || Cpc.IsKeyDown(CpcKey.Up))
                    newY--;
                if ((joystick & CpcJoystick.Down) != 0 || Cpc.IsKeyDown(CpcKey.Down))
                    newY++;

                if (newX < 0 || newX > 39)
                    newX = x;
                if (newY < 1 || newY > 24)
                    newY = y;

                Cpc.WaitVSync();
                if (newX != x || newY != y)
                {
                    // The middle of a star is the only thing drawn with pen 2
                    if (Cpc.GetPixel(newX * 8 + 3, newY * 8 + 3) == 2)
                    {
                        score++;
                        Cpc.PlaySound(1, 200, 30, 15, 0, 1, 1);
                    }

                    WriteAt(x, y, ' ');
                    x = newX;
                    y = newY;
                    WriteAt(x, y, Ship);
                }
                Cpc.WaitVSync();
                Cpc.WaitVSync();
            }

            Cpc.SetPen(1);
            Console.SetCursorPosition(0, 0);
            Console.Write("Stars: ");
            Console.Write(score);
            Console.Write("                                ");

            // Explosion: noise only
            Cpc.PlaySound(2, 0, 30, 15, 20, 1);
            Cpc.ClearKeys();
        }

        private static void WriteAt(int x, int y, char character)
        {
            Console.SetCursorPosition(x, y);
            Console.Write(character);
        }

        private static void WaitKey()
        {
            Cpc.ClearKeys();
            Console.ReadKey(true);
        }
    }
}
