using Amstrad;
using System;

namespace SpritesCPC
{
    /// <summary>
    /// Sprites moving over a background without flicker, as they are drawn on a hidden screen: arrows or joystick to move the ship, ESC to stop.
    /// The border becomes red when a ball touches the ship
    /// </summary>
    public static class Program
    {
        private const int Size = 16;
        private const int BallCount = 3;

        // Numbers of the sprites
        private const int ShipSprite = 0;
        private const int BallSprite = 1;
        private const int Backgrounds = 2;          // Two for the ship, then two for each ball: one per screen

        public static void Main()
        {
            Cpc.Mode = 0;

            // To be done first, as this reserves the memory of the second screen
            Cpc.SetScreen(0x4000, recreate: false);
            Cpc.SetScreen(0xC000);

            Cpc.SetBorder(CpcColor.Black);
            Cpc.SetInk(0, CpcColor.Black);
            Cpc.SetInk(1, CpcColor.BrightWhite);
            Cpc.SetInk(2, CpcColor.BrightRed);
            Cpc.SetInk(3, CpcColor.Orange);
            Cpc.SetInk(4, CpcColor.BrightYellow);
            Cpc.SetInk(5, CpcColor.BrightCyan);
            Cpc.SetInk(6, CpcColor.SkyBlue);
            Cpc.SetInk(7, CpcColor.Blue);
            Cpc.SetInk(8, CpcColor.Green);
            Cpc.SetInk(9, CpcColor.BrightGreen);

            DefineSprites();
            DrawBackground();
            Cpc.SetScreen(0x4000);
            DrawBackground();
            Play();
        }

        private static void DefineSprites()
        {
            // Each digit is the pen of a pixel, dots are transparent
            byte[] ship = Cpc.EncodeSprite(Size,
                ".......11......." +
                ".......11......." +
                "......1551......" +
                "......1551......" +
                "......1551......" +
                ".....115511....." +
                ".....111111....." +
                ".2...116611...2." +
                ".2..11166111..2." +
                ".1.1111661111.1." +
                ".11111166111111." +
                "1111111661111111" +
                "11.1111111111.11" +
                "1...22....22...1" +
                "....33....33...." +
                "....44....44....");

            byte[] ball = Cpc.EncodeSprite(Size,
                ".....222222....." +
                "...2222222222..." +
                "..222112222222.." +
                ".22211122222223." +
                ".22111222222223." +
                "2221122222222233" +
                "2222222222222233" +
                "2222222222222233" +
                "2222222222222333" +
                "2222222222222333" +
                "2222222222223333" +
                ".22222222222333." +
                ".32222222223333." +
                "..322222233333.." +
                "...3333333333..." +
                ".....333333.....");

            Cpc.DefineSprite(ship, Size, Size, ShipSprite);
            Cpc.DefineSprite(ball, Size, Size, BallSprite);

            // Memory to keep what is under each sprite
            for (int i = 0; i < (BallCount + 1) * 2; i++)
            {
                Cpc.DefineSprite(new byte[Cpc.GetSpriteSize(Size, Size)], Size, Size, Backgrounds + i);
            }
        }

        private static void DrawBackground()
        {
            Cpc.FillRectangle(0, 0, 160, 60, 7);
            Cpc.FillRectangle(0, 60, 160, 50, 6);
            Cpc.FillRectangle(0, 110, 160, 90, 8);
            for (int i = 0; i < 8; i++)
            {
                Cpc.FillRectangle(i * 21, 100 - (i * 13 % 30), 12, 40, 9);
                Cpc.FillRectangle(i * 19, 150 + (i * 17 % 40), 9, 4, 9);
            }
            Cpc.FillRectangle(125, 15, 14, 24, 4);

            Cpc.SetTransparent(true);
            Cpc.SetPen(1);
            Console.SetCursorPosition(3, 1);
            Console.Write("C# SPRITES");
            Cpc.SetTransparent(false);
        }

        private static void Play()
        {
            MovingSprite ship = new(ShipSprite, Backgrounds, 72, 160, 0, 0);
            MovingSprite[] balls = new MovingSprite[BallCount];
            for (int i = 0; i < BallCount; i++)
            {
                balls[i] = new(BallSprite, Backgrounds + 2 + (i * 2), 10 + (i * 50), 20 + (i * 40), (i & 1) == 0 ? 2 : -2, 3 + i);
            }

            // The volume of the sound decreases
            Cpc.DefineVolumeEnvelope(1, 15, -1, 2);
            bool wasHit = false;

            for (int frame = 0; !Cpc.IsKeyDown(CpcKey.Esc); frame++)
            {
                bool isHit = false;
                ship.SpeedX = GetSpeed(CpcKey.Left, CpcKey.Right, CpcKey.JoystickLeft, CpcKey.JoystickRight, 2);
                ship.SpeedY = GetSpeed(CpcKey.Up, CpcKey.Down, CpcKey.JoystickUp, CpcKey.JoystickDown, 4);
                ship.Move();
                foreach (MovingSprite ball in balls)
                {
                    ball.Move();
                    if (ball.Touches(ship)) isHit = true;
                }

                // Draw on the screen that is not displayed
                bool second = (frame & 1) != 0;
                ushort screen = second ? (ushort)0x4000 : (ushort)0xC000;
                Cpc.SetScreen(screen, recreate: false);

                // Restore the background, in the reverse order of the drawing as sprites can overlap
                if (frame >= 2)
                {
                    for (int i = BallCount - 1; i >= 0; i--)
                    {
                        balls[i].Erase(second);
                    }
                    ship.Erase(second);
                }

                ship.Draw(second);
                foreach (MovingSprite ball in balls)
                {
                    ball.Draw(second);
                }

                Cpc.SetScreen(screen);

                if (isHit != wasHit)
                {
                    Cpc.SetBorder(isHit ? CpcColor.BrightRed : CpcColor.Black);
                    if (isHit) Cpc.PlaySound(1, 0, 30, 15, 15, 1);
                    wasHit = isHit;
                }
            }

            Cpc.ClearKeys();
        }

        private static int GetSpeed(CpcKey less, CpcKey more, CpcKey joystickLess, CpcKey joystickMore, int speed)
        {
            if (Cpc.IsKeyDown(less) || Cpc.IsKeyDown(joystickLess)) return -speed;
            if (Cpc.IsKeyDown(more) || Cpc.IsKeyDown(joystickMore)) return speed;
            return 0;
        }
    }
}
