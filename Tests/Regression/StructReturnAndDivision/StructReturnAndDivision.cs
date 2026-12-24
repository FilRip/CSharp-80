using System;
using System.Reflection;
using System.Runtime.CompilerServices;
using Xunit;

[assembly: AssemblyVersion("1.0.0.0")]
namespace Regression
{
    public static class StructReturnAndDivision
    {
        private struct Triple
        {
            public int A;
            public int B;
            public int C;
        }

        [MethodImpl(MethodImplOptions.NoInlining)]
        private static Triple Create(int a)
        {
            Triple result;
            result.A = a;
            result.B = a * 2;
            result.C = a * 3;
            return result;
        }

        // The result is used several times, which is compiled to dup
        [Fact]
        public static void DupOfStructReturn()
        {
            var t = Create(5);
            Assert.Equal(30, t.A + t.B + t.C);
        }

        // The result is not used, which is compiled to pop
        [Fact]
        public static void PopOfStructReturn()
        {
            int before = 1234;
            for (int i = 0; i < 10; i++)
            {
                Create(i);
            }
            Assert.Equal(1234, before);
        }

        [MethodImpl(MethodImplOptions.NoInlining)]
        private static int Select(bool first, int a)
        {
            var t = first ? Create(a) : Create(a + 1);
            return t.A + t.B + t.C;
        }

        // The result is on the stack at the end of a basic block
        [Fact]
        public static void SpillOfStructReturn()
        {
            Assert.Equal(12, Select(true, 2));
            Assert.Equal(18, Select(false, 2));
        }

        [MethodImpl(MethodImplOptions.NoInlining)]
        private static int Inverse(int value) => 1 / value;

        [MethodImpl(MethodImplOptions.NoInlining)]
        private static int DivideByOne(int value) => value / 1;

        [Fact]
        public static void DivideOne()
        {
            Assert.Equal(0, Inverse(7));
            Assert.Equal(1, Inverse(1));
            Assert.Equal(-1, Inverse(-1));
            Assert.Equal(7, DivideByOne(7));
        }
    }
}
