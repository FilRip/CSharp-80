namespace System
{
    public partial struct DateTime
    {
        // There is no real time clock, this is the time since the program was started
        private static DateTime GetDateTime()
        {
            var seconds = (int)(Environment.GetTime() / 300);
            return new DateTime(seconds / 86400, (seconds / 3600) % 24, (seconds / 60) % 60, seconds % 60);
        }
    }
}
