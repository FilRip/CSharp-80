; Set the pen (0 to 3) of a pixel of the 320 x 200 mode 1 screen, (0, 0) is top left.
; Pixels out of the screen are ignored.
SETRES:
	EXX
	POP HL		; SAVE RETURN ADDRESS
	EXX

	POP BC		; Pen
	POP AF		; Ignore msw

	POP DE		; Get y-coordinate into DE
	POP AF		; Ignore msw

	POP HL		; get x-coordinate into HL
	POP AF		; Ignore msw

	EXX
	PUSH HL		; push return address
	EXX

	LD A, D		; 0 <= y < 200
	OR A
	RET NZ
	LD A, E
	CP 200
	RET NC

	LD A, H		; 0 <= x < 320
	CP 2
	RET NC
	OR A
	JR Z, SETRES1
	LD A, L
	CP 64
	RET NC
SETRES1:

	LD A, L
	AND 3
	LD B, A		; B = pixel in the byte

	SRL H
	RR L
	SRL L		; HL = x / 4

	LD A, E		; Line in the character row * 0800H
	AND 7
	RLCA
	RLCA
	RLCA
	PUSH AF

	LD A, E		; DE = (y / 8) * 80 + x / 4
	AND 0F8H
	LD E, A
	LD D, 0
	EX DE, HL
	ADD HL, HL
	PUSH HL
	ADD HL, HL
	ADD HL, HL
	ADD HL, DE
	POP DE
	ADD HL, DE
	EX DE, HL

	LD IY, 0BC0BH		; SCR GET LOCATION: A = screen base, HL = offset due to scrolling
	CALL FWCALL

	ADD HL, DE
	LD D, A
	LD A, H
	AND 7
	OR D
	LD H, A
	POP AF
	ADD A, H
	LD H, A		; HL = address of the byte

	LD DE, 8800H		; D = mask of the pixel, E = its colour
	BIT 0, C
	JR Z, SETRES2
	SET 7, E
SETRES2:
	BIT 1, C
	JR Z, SETRES3
	SET 3, E
SETRES3:
	INC B
	JR SETRES5
SETRES4:
	SRL D
	SRL E
SETRES5:
	DJNZ SETRES4

	LD A, D
	CPL
	AND (HL)
	OR E
	LD (HL), A
	RET
