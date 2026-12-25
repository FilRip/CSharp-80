Amstrad CPC
===========

Programs run on the CPC 464 (with a disc drive), 664 and 6128, whatever the language of the machine.

Building and running
--------------------

```sh
dotnet build -r z80-amstradcpc
```

or, for all the samples of this repo, build the solution for this platform:

```sh
dotnet build -p:TargetPlatform=AmstradCPC
```

and for a single one, from the root of the repo in a Windows command prompt:

```sh
dotnet build Samples/Hello/Hello.csproj -p:TargetPlatform=AmstradCPC "-p:SolutionDir=%CD%/"
```

The samples whose name ends with CPC are written for the Amstrad CPC and need no option:

```sh
dotnet build Samples/SnakeCPC/SnakeCPC.csproj
```

[Demo.slnx](../Samples/Demo.slnx) contains these samples and a few of the common ones, all built for the Amstrad CPC.

Two files are created next to the assembly:

File | Content
---- | -------
Hello.dsk | Disc image containing `HELLO.BIN`, for emulators
Hello.ams | The same program with its AMSDOS header, to be copied to a real disc as `HELLO.BIN`

Insert the disc image in drive A and type `RUN"HELLO"`. The name is made of the first 8 letters and digits of the name of the project.

When the program ends the screen is left as it is until a key is pressed, then the CPC is reset.

What is supported
-----------------

Class | Notes
----- | -----
`Console` | 40 x 25 characters in mode 1, which is the default mode. Other control codes than `\n` are sent as is to the firmware
`Console.ReadKey` | Waits for a key. Cursor keys (and the directions of the first joystick), DEL (`Backspace`), ESC and CLR have a `ConsoleKey`
`Console.Beep` | Channel A of the sound chip, returns at the end of the tone
`Graphics` | In mode 1, 320 x 200 pixels, 4 colors: `Black` (the blue background), `White` (the yellow text), `Cyan` and `Red`
`Environment.TickCount`, `Thread.Sleep` | Accurate to 1/300 s
`DateTime.Now` | Time since the start of the program, there is no real time clock
`File` | Not supported

The Amstrad.Cpc class
---------------------

This static class gives access to what is specific to the CPC:

```csharp
using Amstrad;

Cpc.Mode = 0;
Cpc.SetInk(1, CpcColor.BrightYellow);
Cpc.SetBorder(CpcColor.Black);
Cpc.FillRectangle(10, 20, 50, 30, 1);
```

Members | Use
------- | ---
`Mode`, `ScreenWidth`, `Columns` | Screen mode 0, 1 or 2 and its size
`SetInk`, `SetBorder`, `SetFlashing` | Colors, among the 27 of `CpcColor`, that can flash
`WaitVSync` | Wait for the next frame
`Scroll` | Scroll the whole screen by a line of characters
`SetPixel`, `GetPixel`, `FillRectangle` | Graphics with pens instead of `Color`. The methods of `Graphics` also work in all modes
`DefineSprite`, `DrawSprite`, `GrabSprite`, `EncodeSprite`, `SpritesCollide` | Sprites, see below
`SetScreen`, `SetCrtc` | Address and size of the screen, see below
`SetPen`, `SetPaper`, `SetTransparent`, `SetWindow` | Text of the `Console`
`DefineCharacter` | Change the shape of the characters 240 to 255
`IsKeyDown`, `ClearKeys`, `Joystick1`, `Joystick2` | State of the keys and joysticks at this moment
`PlaySound`, `StopSounds`, `DefineVolumeEnvelope`, `DefineToneEnvelope` | Sounds on 3 channels, played while the program continues
`Model` | 464, 664 or 6128
`CallFirmware`, `In`, `Out` | Direct access to the firmware and the hardware

`IsKeyDown` does not remove the key from the ones that `Console.ReadKey` returns, use `ClearKeys` before it.

See the [DemoCPC](../Samples/DemoCPC/Program.cs) sample.

### Sprites

```csharp
// The same drawing at any address, then with a number
Cpc.DrawSprite(16, 16, x, y, address);
Cpc.DefineSprite(address, 16, 16, 0);
Cpc.DrawSprite(0, x, y);
```

- The data of a sprite are the bytes of the video memory for the current mode, line by line from the top, without the usual interlacing of the CPC.
- They can be anywhere in memory, or in an array of bytes. `EncodeSprite` creates this array from a drawing made of characters.
- Pixels of pen 0 are transparent, unless the last argument of `DrawSprite` is false.
- Positions are in pixels, and the parts out of the screen are not drawn.
- It is about twice as fast when x is a multiple of 2, 4 or 8 in modes 0, 1 and 2.
- To move a sprite over a background, copy what is under it with `GrabSprite` before drawing it, and draw this copy to erase it.

`SpritesCollide` tells if two sprites touch each other at the given positions:

```csharp
if (Cpc.SpritesCollide(ship, shipX, shipY, ball, ballX, ballY))
{
    // At least one visible pixel of the ship is at the same place as one of the ball
}
```

Transparent pixels are ignored. Add a last argument `false` to compare only the rectangles of the sprites.

See the [SpritesCPC](../Samples/SpritesCPC/Program.cs) sample.

### Address and size of the screen

```csharp
Cpc.SetScreen(0xC000, 256, 256);            // Display a screen of 256 x 256 pixels
Cpc.SetScreen(0x4000, recreate: false);     // Draw on another screen, without displaying it
Cpc.SetScreen(0x4000);                      // Display it
Cpc.SetScreen();                            // Back to the standard screen
```

- When `recreate` is true, the CRTC is programmed to display the screen. Otherwise only the drawings are changed.
- All graphics and sprites use this screen. The `Console` always uses the displayed one and needs the standard width.
- A screen is in the bank C000 or 4000 and has at most 16 KB, which excludes full overscan.
- Drawing on a screen while the other one is displayed avoids flicker, but the program must end below 4000 (16 KB). The first use of this screen has to be at the start of the program: new objects are then created from 8000.
- The content of the screen is not erased, use `FillRectangle`.

Memory
------

Address | Use
------- | ---
0000 - 003F | Firmware, the address at 0039 is replaced
0100 | Program, followed by the heap
B07F | Stack, growing down. Can be changed with `--stackStart`, it must stay between 4000 and BFFF
B080 - B0FF | Shape of the characters changed with `Cpc.DefineCharacter`
B100 - BFFF | Firmware
C000 - FFFF | Screen

A program must end below A67B to be loaded from disc, a warning is displayed otherwise.

Calling the firmware
--------------------

The firmware and compiled code both need the alternate registers (BC' and AF' for the firmware), so assembly code must not call the firmware directly.
It has to load the address of the routine in IY and call FWCALL, other registers are passed and returned as documented for the routine:

```asm
	LD A, 2
	LD IY, 0BC0EH	; SCR SET MODE
	CALL FWCALL
```

See [firmware.asm](../ILCompiler/Runtime/AmstradCPC/firmware.asm) for the details.
