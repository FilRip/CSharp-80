using Amstrad;

namespace SpritesCPC
{
    /// <summary>
    /// A sprite that moves over a background, on two screens displayed in turn
    /// </summary>
    public class MovingSprite
    {
        // Part of the screen hidden by a sprite
        private struct Background
        {
            public int Number;
            public int X;
            public int Y;
        }

        private readonly int _number;
        private int _x;
        private int _y;

        private Background _background1;
        private Background _background2;

        public int SpeedX;
        public int SpeedY;

        /// <param name="number">Number of the sprite</param>
        /// <param name="background">Number of the first of two sprites that keep what is under this one</param>
        public MovingSprite(int number, int background, int x, int y, int speedX, int speedY)
        {
            _number = number;
            _background1.Number = background;
            _background2.Number = background + 1;
            _x = x;
            _y = y;
            SpeedX = speedX;
            SpeedY = speedY;
        }

        /// <summary>
        /// Move the sprite, that bounces when half of it is out of the screen
        /// </summary>
        public void Move()
        {
            int x = _x + SpeedX;
            int y = _y + SpeedY;

            if (x < -8 || x > 152)
            {
                SpeedX = -SpeedX;
                x = _x;
            }
            if (y < -8 || y > 192)
            {
                SpeedY = -SpeedY;
                y = _y;
            }

            _x = x;
            _y = y;
        }

        public bool Touches(MovingSprite other) => Cpc.SpritesCollide(_number, _x, _y, other._number, other._x, other._y);

        public void Draw(bool second)
        {
            if (second)
            {
                Draw(ref _background2);
            }
            else
            {
                Draw(ref _background1);
            }
        }

        public void Erase(bool second)
        {
            if (second)
            {
                Erase(ref _background2);
            }
            else
            {
                Erase(ref _background1);
            }
        }

        private void Draw(ref Background background)
        {
            background.X = _x;
            background.Y = _y;
            Cpc.GrabSprite(background.Number, _x, _y);
            Cpc.DrawSprite(_number, _x, _y);
        }

        private static void Erase(ref Background background) =>
            Cpc.DrawSprite(background.Number, background.X, background.Y, false);
    }
}
