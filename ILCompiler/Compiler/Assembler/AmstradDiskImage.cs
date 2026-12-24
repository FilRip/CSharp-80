namespace ILCompiler.Compiler.Z80Assembler
{
    /// <summary>
    /// Creates Amstrad CPC disc images (.dsk) in the standard "DATA" format:
    /// 40 tracks of 9 sectors of 512 bytes, 178 KB available for files
    /// </summary>
    public static class AmstradDiskImage
    {
        private const int Tracks = 40;
        private const int SectorsPerTrack = 9;
        private const int SectorSize = 512;
        private const int TrackHeaderSize = 256;
        private const int TrackSize = TrackHeaderSize + (SectorsPerTrack * SectorSize);
        private const byte FirstSectorId = 0xC1;
        private const byte Filler = 0xE5;

        private const int BlockSize = 1024;
        private const int DirectoryBlocks = 2;
        private const int RecordSize = 128;
        private const int RecordsPerExtent = 128;
        private const int BlocksPerExtent = 16;

        private const int AmsdosHeaderSize = 128;
        private const int ChecksummedHeaderSize = 67;

        // Sectors are interleaved so that AMSDOS can read a whole track quickly
        private static readonly int[] SectorOrder = [0, 5, 1, 6, 2, 7, 3, 8, 4];

        /// <summary>
        /// AMSDOS name of a program: up to 8 upper case letters and digits
        /// </summary>
        public static string GetProgramName(string fileName)
        {
            var name = new string(Path.GetFileNameWithoutExtension(fileName).ToUpperInvariant().Where(char.IsAsciiLetterOrDigit).Take(8).ToArray());
            return name.Length > 0 ? name : "PROGRAM";
        }

        /// <summary>
        /// Create a disc image containing a single binary program
        /// </summary>
        /// <param name="programName">AMSDOS name, without extension</param>
        /// <param name="amsdosFile">Program preceded by its AMSDOS header</param>
        public static byte[] Create(string programName, byte[] amsdosFile)
        {
            var fullName = System.Text.Encoding.ASCII.GetBytes(programName.PadRight(8) + "BIN");
            var file = (byte[])amsdosFile.Clone();
            SetHeaderName(file, fullName);

            var sectors = new byte[Tracks * SectorsPerTrack * SectorSize];
            Array.Fill(sectors, Filler);

            var dataOffset = DirectoryBlocks * BlockSize;
            if (dataOffset + file.Length > sectors.Length)
            {
                throw new ArgumentException($"Program is too large for a disc: {file.Length} bytes", nameof(amsdosFile));
            }
            file.CopyTo(sectors, dataOffset);
            WriteDirectory(sectors, fullName, file.Length);

            return BuildImage(sectors);
        }

        private static void SetHeaderName(byte[] file, byte[] fullName)
        {
            fullName.CopyTo(file, 1);

            var checksum = file.Take(ChecksummedHeaderSize).Sum(b => b);
            file[ChecksummedHeaderSize] = (byte)checksum;
            file[ChecksummedHeaderSize + 1] = (byte)(checksum >> 8);
        }

        private static void WriteDirectory(byte[] sectors, byte[] fullName, int fileLength)
        {
            var records = (fileLength + RecordSize - 1) / RecordSize;
            var blocks = (fileLength + BlockSize - 1) / BlockSize;

            // One directory entry for every 16 KB
            for (var extent = 0; extent * RecordsPerExtent < records; extent++)
            {
                var entry = sectors.AsSpan(extent * 32, 32);
                entry.Clear();
                fullName.CopyTo(entry[1..]);
                entry[12] = (byte)extent;
                entry[15] = (byte)Math.Min(records - (extent * RecordsPerExtent), RecordsPerExtent);

                var firstBlock = extent * BlocksPerExtent;
                for (var i = 0; i < BlocksPerExtent && firstBlock + i < blocks; i++)
                {
                    entry[16 + i] = (byte)(DirectoryBlocks + firstBlock + i);
                }
            }
        }

        private static byte[] BuildImage(byte[] sectors)
        {
            var image = new byte[256 + (Tracks * TrackSize)];
            "MV - CPCEMU Disk-File\r\nDisk-Info\r\n"u8.CopyTo(image);
            "CSharp-80"u8.CopyTo(image.AsSpan(0x22));
            image[0x30] = Tracks;
            image[0x31] = 1;    // Sides
            image[0x32] = TrackSize & 0xFF;
            image[0x33] = TrackSize >> 8;

            for (var track = 0; track < Tracks; track++)
            {
                var trackData = image.AsSpan(256 + (track * TrackSize), TrackSize);
                "Track-Info\r\n"u8.CopyTo(trackData);
                trackData[0x10] = (byte)track;
                trackData[0x14] = 2;        // Sector size: 512 bytes
                trackData[0x15] = SectorsPerTrack;
                trackData[0x16] = 0x4E;     // Gap
                trackData[0x17] = Filler;

                for (var i = 0; i < SectorsPerTrack; i++)
                {
                    var sector = SectorOrder[i];

                    var sectorInfo = trackData.Slice(0x18 + (i * 8), 8);
                    sectorInfo[0] = (byte)track;
                    sectorInfo[2] = (byte)(FirstSectorId + sector);
                    sectorInfo[3] = 2;      // Sector size: 512 bytes

                    sectors.AsSpan(((track * SectorsPerTrack) + sector) * SectorSize, SectorSize)
                           .CopyTo(trackData[(TrackHeaderSize + (i * SectorSize))..]);
                }
            }

            return image;
        }

        /// <summary>
        /// Address following the last byte of a program, from its AMSDOS header
        /// </summary>
        public static int GetEndAddress(byte[] amsdosFile) =>
            amsdosFile[21] + (amsdosFile[22] << 8) + amsdosFile.Length - AmsdosHeaderSize;
    }
}
