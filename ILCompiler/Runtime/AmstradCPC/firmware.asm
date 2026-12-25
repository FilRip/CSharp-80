; Amstrad CPC support code: start up, interrupts, firmware calls and exit.
;
; The firmware keeps the state of the Gate Array (screen mode, ROMs) in BC' and uses the
; carry of AF' to know if an interrupt is nested. Compiled code uses the alternate registers
; freely, so these have to be put back every time the firmware runs, that is:
;   - around each firmware call, see FWCALL
;   - on each interrupt (300 per second), see CPCISR

; Called once at start up, as soon as the stack is in place
CPCINIT:
	DI
	EXX
	LD (CPCFWBC), BC	; Gate Array state expected by the firmware
	EXX

	LD HL, (0039H)		; Interrupt routine of the firmware (differs between 464 and 664/6128)
	LD (CPCFWISR + 1), HL
	LD HL, CPCISR
	LD (0039H), HL

	LD BC, 0FA7EH		; Stop the disc drive motor, AMSDOS is no longer there to do so
	XOR A
	OUT (C), A

	EI

	LD HL, 72 * 256 + 240	; The directions of the joystick give the same characters as the
CPCINIT1:					; cursor keys: up, down, left and right are 72 to 75, and 240 to 243
	PUSH HL
	LD A, H
	LD B, L
	LD IY, 0BB27H		; KM SET TRANSLATE
	CALL FWCALL
	POP HL
	INC L
	INC H
	LD A, H
	CP 76
	JR NZ, CPCINIT1
	RET

; Call a firmware routine
;
; On Entry: IY = address of the routine, other registers as documented for the routine
; On Exit: IY unchanged, other registers as documented for the routine
; Uses: AF', BC', DE', HL'
FWCALL:
	DI
	EX AF, AF'
	OR A				; Carry clear = not in an interrupt
	EX AF, AF'
	EXX
	LD BC, (CPCFWBC)
	EXX
	PUSH AF
	LD A, 1
	LD (CPCINFW), A
	POP AF

	CALL FWJUMP

	DI
	EXX
	LD (CPCFWBC), BC	; May have changed, for example with a new screen mode
	EXX
	PUSH AF
	XOR A
	LD (CPCINFW), A
	POP AF
	EI
	RET

FWJUMP:
	EI
	JP (IY)

; Interrupt routine. It is reached only when the lower ROM is disabled.
CPCISR:
	PUSH AF
	LD A, (CPCINFW)
	OR A
	JR NZ, CPCISRFW		; The firmware is running: the alternate registers are its own

	INC A
	LD (CPCINFW), A

	EX AF, AF'			; Save alternate registers of the program
	PUSH AF
	OR A				; Carry clear = not in an interrupt
	EX AF, AF'
	EXX
	PUSH BC
	PUSH DE
	PUSH HL
	LD BC, (CPCFWBC)
	EXX

	CALL CPCFWISR

	DI
	EXX					; Restore alternate registers of the program
	POP HL
	POP DE
	POP BC
	EXX
	EX AF, AF'
	POP AF
	EX AF, AF'

	XOR A
	LD (CPCINFW), A
	POP AF
	EI
	RET

CPCISRFW:
	POP AF
CPCFWISR:
	JP 0				; Address set by CPCINIT

; End of the program: leave the screen as it is until a key is pressed, then reset the CPC
CPCEXIT:
	LD IY, 0BB09H		; KM READ CHAR: forget the keys already pressed
	CALL FWCALL
	JR C, CPCEXIT

	LD IY, 0BB06H		; KM WAIT CHAR
	CALL FWCALL

	RST 0

CPCFWBC:	DW 7F8DH
CPCINFW:	DB 0
