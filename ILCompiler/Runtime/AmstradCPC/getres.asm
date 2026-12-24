; Returns the pen of a pixel as an int32, -1 if it is out of the screen
GETRES:
	POP BC		; return address

	POP DE		; Get y-coordinate into DE
	POP AF		; Ignore msw

	POP HL		; get x-coordinate into HL
	POP AF		; Ignore msw

	PUSH BC

	CALL PIXADDR
	LD BC, 0FFFFH
	JR NC, GETRES6

	LD A, (HL)
	INC E
	JR GETRES2
GETRES1:
	ADD A, A	; Move the pixel to the left
GETRES2:
	DEC E
	JR NZ, GETRES1

	AND D
	LD BC, 0
	RLCA		; Bit 7 = bit 0 of the pen
	JR NC, GETRES3
	SET 0, C
GETRES3:
	BIT 4, A	; Bit 3 = bit 1 of the pen (all are moved by one bit)
	JR Z, GETRES4
	SET 1, C
GETRES4:
	BIT 6, A	; Bit 5 = bit 2 of the pen
	JR Z, GETRES5
	SET 2, C
GETRES5:
	BIT 2, A	; Bit 1 = bit 3 of the pen
	JR Z, GETRES6
	SET 3, C

GETRES6:
	POP HL		; return address

	LD D, B		; msw = 0 or FFFFH
	LD E, B
	PUSH DE
	PUSH BC

	JP (HL)
