namespace Snake
{
    public struct Random(uint seed)
    {
        public uint _val = seed;

        public uint Next() => _val = (1103515245 * _val + 12345) % 2147483648;
    }
}
