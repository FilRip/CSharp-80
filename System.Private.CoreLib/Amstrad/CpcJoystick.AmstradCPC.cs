using System;

namespace Amstrad
{
    /// <summary>
    /// State of a joystick
    /// </summary>
    [Flags]
    public enum CpcJoystick
    {
        None = 0,
        Up = 1,
        Down = 2,
        Left = 4,
        Right = 8,
        Fire2 = 16,
        Fire1 = 32,
    }
}
