; Set the pen of a pixel, (0, 0) is top left.
; Works in all screen modes. Pixels out of the screen are ignored.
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

	PUSH BC
	CALL PIXADDR
	POP BC
	RET NC

	CALL PIXPEN		; C = colour of the leftmost pixel, D = its mask

	INC E
	JR SETRES2
SETRES1:
	SRL D
	SRL C
SETRES2:
	DEC E
	JR NZ, SETRES1

	LD A, D
	CPL
	AND (HL)
	OR C
	LD (HL), A
	RET
