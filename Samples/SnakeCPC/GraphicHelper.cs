using System.Drawing;

namespace Snake
{
    public static class GraphicHelper
    {
        // The game is played on a grid of 64 x 45 cells, whatever the resolution of the screen
        public const int MaxX = 63;
        public const int MaxY = 44;

        // Size of a cell in pixels, the bottom of the screen shows the score
        public const int CellWidth = (Graphics.ScreenWidth + 1) / 64;
        public const int CellHeight = (Graphics.ScreenHeight + 1) / 48;

        public static int WrapAround(int coordinate, int max)
        {
            coordinate %= max + 1;
            return (coordinate < 0) ? max : coordinate;
        }
    }
}
