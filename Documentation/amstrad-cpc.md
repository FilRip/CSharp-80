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
`Console` | 40 x 25 characters (mode 1). Other control codes than `\n` are sent as is to the firmware
`Console.ReadKey` | Waits for a key. Cursor keys, DEL (`Backspace`), ESC and CLR have a `ConsoleKey`
`Console.Beep` | Channel A of the sound chip, returns at the end of the tone
`Graphics` | 320 x 200 pixels, 4 colors: `Black` (the blue background), `White` (the yellow text), `Cyan` and `Red`
`Environment.TickCount`, `Thread.Sleep` | Accurate to 1/300 s
`DateTime.Now` | Time since the start of the program, there is no real time clock
`File` | Not supported

Memory
------

Address | Use
------- | ---
0000 - 003F | Firmware, the address at 0039 is replaced
0100 | Program, followed by the heap
B0FF | Stack, growing down. Can be changed with `--stackStart`, it must stay between 4000 and BFFF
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
