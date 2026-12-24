namespace Amstrad
{
    /// <summary>
    /// Registers given to and returned by a firmware routine
    /// </summary>
    public struct CpcRegisters
    {
        // This layout is used by FWREGSPTR
        public ushort AF;
        public ushort BC;
        public ushort DE;
        public ushort HL;

        public byte A
        {
            get => (byte)(AF >> 8);
            set => AF = (ushort)((value << 8) | (AF & 0xFF));
        }

        public bool Carry => (AF & 0x01) != 0;
        public bool Zero => (AF & 0x40) != 0;
    }
}
