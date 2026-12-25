using System;
using System.Drawing;

[module: System.Runtime.CompilerServices.SkipLocalsInit]

namespace Paint
{
    public static class Program
    {
        public static void Main()
        {
            Console.Clear();

            int currentX = Graphics.ScreenWidth / 2;
            int currentY = Graphics.ScreenHeight / 2;

            Graphics.SetPixel(currentX, currentY, Color.White);

            Color color = Color.White;
            Color cursorColor = Color.White;
            while (true)
            {
                if (Console.KeyAvailable)
                {
                    ConsoleKeyInfo cki = Console.ReadKey(true);

                    int keyChar = cki.Key switch
                    {
                        // Cursor keys and Q on platforms whose codes differ from the TRS-80 ones
                        ConsoleKey.DownArrow => 10,
                        ConsoleKey.UpArrow => 91,
                        ConsoleKey.LeftArrow => 8,
                        ConsoleKey.RightArrow => 9,
                        ConsoleKey.Q => 81,
                        _ => cki.KeyChar,
                    };

                    if (keyChar != 0)
                    {
                        Graphics.SetPixel(currentX, currentY, color);

                        if (keyChar == 10)
                        {
                            currentY++;
                        }
                        else if (keyChar == 91)
                        {
                            currentY--;
                        }
                        else if (keyChar == 8)
                        {
                            currentX--;
                        }
                        else if (keyChar == 9)
                        {
                            currentX++;
                        }
                        else if (keyChar == 32)
                        {
                            color = color == Color.Black ? Color.White : Color.Black;
                        }
                        else if (keyChar == 81)
                        {
                            // Press Q to quit
                            break;
                        }

                        if (currentX < 0) currentX = Graphics.ScreenWidth;
                        if (currentY < 0) currentY = Graphics.ScreenHeight;
                        if (currentY > Graphics.ScreenHeight) currentY = 0;
                        if (currentX > Graphics.ScreenWidth) currentX = 0;

                        Graphics.SetPixel(currentX, currentY, cursorColor);
                    }
                }

                cursorColor = (Environment.TickCount & 256) != 0 ? Color.Black : Color.White;
                Graphics.SetPixel(currentX, currentY, cursorColor);
            }
        }
    }
}
