using ILCompiler.Compiler.Z80Assembler;
using NUnit.Framework;
using System;
using System.Linq;
using System.Text;

namespace ILCompiler.UnitTests
{
    [TestFixture]
    internal class AmstradDiskImageTests
    {
        private const int TrackSize = 0x1300;

        private static byte[] CreateProgram(int length)
        {
            var program = new byte[128 + length];
            program[21] = 0x00;     // Load address 0100h
            program[22] = 0x01;
            for (var i = 0; i < length; i++)
            {
                program[128 + i] = (byte)(i * 7);
            }
            return program;
        }

        private static byte[] ReadSector(byte[] image, int track, int sectorId)
        {
            var trackOffset = 256 + (track * TrackSize);
            for (var i = 0; i < 9; i++)
            {
                if (image[trackOffset + 0x18 + (i * 8) + 2] == sectorId)
                {
                    return image.AsSpan(trackOffset + 256 + (i * 512), 512).ToArray();
                }
            }
            throw new ArgumentException($"Sector {sectorId:X2} not found on track {track}");
        }

        // Read a 1 KB block as AMSDOS does
        private static byte[] ReadBlock(byte[] image, int block)
        {
            var sector = block * 2;
            return ReadSector(image, sector / 9, 0xC1 + (sector % 9))
                .Concat(ReadSector(image, (sector + 1) / 9, 0xC1 + ((sector + 1) % 9))).ToArray();
        }

        [TestCase("Hello.dasm", "HELLO")]
        [TestCase("My.Long-Program.dasm", "MYLONGPR")]
        [TestCase("___.dasm", "PROGRAM")]
        public void GetProgramName(string fileName, string expected)
        {
            Assert.That(AmstradDiskImage.GetProgramName(fileName), Is.EqualTo(expected));
        }

        [TestCase(100)]
        [TestCase(16 * 1024)]
        [TestCase(40000)]
        public void FileCanBeReadBack(int length)
        {
            var program = CreateProgram(length);

            var image = AmstradDiskImage.Create("HELLO", program);

            Assert.That(image, Has.Length.EqualTo(256 + (40 * TrackSize)));

            var directory = ReadBlock(image, 0);
            var content = Enumerable.Empty<byte>();
            var records = 0;
            for (var entry = 0; directory[entry * 32] != 0xE5; entry++)
            {
                var data = directory.AsSpan(entry * 32, 32).ToArray();
                Assert.That(Encoding.ASCII.GetString(data, 1, 11), Is.EqualTo("HELLO   BIN"));
                Assert.That(data[12], Is.EqualTo(entry));
                records += data[15];
                content = content.Concat(data.Skip(16).Where(block => block != 0).SelectMany(block => ReadBlock(image, block)));
            }

            Assert.That(records, Is.EqualTo((program.Length + 127) / 128));

            var file = content.Take(program.Length).ToArray();
            Assert.That(Encoding.ASCII.GetString(file, 1, 11), Is.EqualTo("HELLO   BIN"));
            Assert.That(file[67] + (file[68] << 8), Is.EqualTo(file.Take(67).Sum(b => b)));
            Assert.That(file.Skip(128), Is.EqualTo(program.Skip(128)));
        }

        [Test]
        public void TooLargeProgramIsRejected()
        {
            Assert.That(() => AmstradDiskImage.Create("HELLO", CreateProgram(180 * 1024)), Throws.ArgumentException);
        }

        [Test]
        public void GetEndAddress()
        {
            Assert.That(AmstradDiskImage.GetEndAddress(CreateProgram(0x200)), Is.EqualTo(0x300));
        }
    }
}
