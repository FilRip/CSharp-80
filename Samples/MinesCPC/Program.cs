using System;

namespace Mines
{
    public static class Program
    {
        public static void Main()
        {
            Console.WriteLine("Beginner (1), Intermediate (2), or Expert (3)?");
            int level = int.Parse(Console.ReadLine());

            if (level == 1)
            {
                Game game = new(8, 8, 10);
                game.Play();
            } 
            else if (level == 2)
            {
                Game game = new(11, 11, 24);
                game.Play();
            }
            else if (level == 3)
            {
                Game game = new(14, 14, 45);
                game.Play();
            }
        }
    }
}
