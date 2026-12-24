using System.Reflection;
using System.Runtime.CompilerServices;
using Xunit;

[assembly: AssemblyVersion("1.0.0.0")]
namespace Regression
{
    public static class RightShift
    {
        [MethodImpl(MethodImplOptions.NoInlining)]
        private static uint Value(uint value) => value;

        [MethodImpl(MethodImplOptions.NoInlining)]
        private static int Value(int value) => value;

        [Fact]
        public static void UnsignedByConstant()
        {
            Assert.Equal(0x40000000, (int)(Value(0x80000001) >> 1));
            Assert.Equal(0x08000000, (int)(Value(0x80000001) >> 4));
            Assert.Equal(0x00800000, (int)(Value(0x80000001) >> 8));
            Assert.Equal(0x00008000, (int)(Value(0x80000001) >> 16));
            Assert.Equal(0x00000080, (int)(Value(0x80000001) >> 24));
        }

        [Fact]
        public static void UnsignedByVariable()
        {
            Assert.Equal(0x7FFFFFFF, (int)(Value(0xFFFFFFFE) >> Value(1)));
            Assert.Equal(0x00FFFFFF, (int)(Value(0xFFFFFFFE) >> Value(8)));
            Assert.Equal(1, (int)(Value(0xFFFFFFFE) >> Value(31)));
            Assert.Equal(5, (int)(Value(5u) >> Value(0)));
        }

        [Fact]
        public static void SignedByConstant()
        {
            Assert.Equal(-256, Value(-512) >> 1);
            Assert.Equal(-1, Value(-256) >> 8);
            Assert.Equal(-2, Value(-131072) >> 16);
            Assert.Equal(0x123456, Value(0x12345678) >> 8);
            Assert.Equal(0x1234, Value(0x12345678) >> 16);
        }

        [Fact]
        public static void UnsignedDivisionByPowerOf2()
        {
            Assert.Equal(0x40000000, (int)(Value(0x80000000) / 2));
            Assert.Equal(0x00FFFFFF, (int)(Value(0xFFFFFFFF) / 256));
        }
    }
}
