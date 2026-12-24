namespace System.Threading
{
    public class Thread
    {
        public static void Sleep(int delayMs)
        {
            // The clock is incremented 300 times per second
            var delay = (uint)((delayMs / 10 * 3) + (((delayMs % 10 * 3) + 9) / 10));

            var start = Environment.GetTime();
            while (Environment.GetTime() - start < delay)
            {
            }
        }
    }
}
