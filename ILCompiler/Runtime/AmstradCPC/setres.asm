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

	; Spread the bits of the pen as for the leftmost pixel of a byte in mode 0,
	; the other modes use the first ones of these bits
	LD A, C
	LD C, 0
	RRCA
	JR NC, SETRES1
	SET 7, C
SETRES1:
	RRCA
	JR NC, SETRES2
	SET 3, C
SETRES2:
	RRCA
	JR NC, SETRES3
	SET 5, C
SETRES3:
	RRCA
	JR NC, SETRES4
	SET 1, C
SETRES4:
	LD A, C
	AND D
	LD C, A		; C = colour of the leftmost pixel, D = its mask

	INC E
	JR SETRES6
SETRES5:
	SRL D
	SRL C
SETRES6:
	DEC E
	JR NZ, SETRES5

	LD A, D
	CPL
	AND (HL)
	OR C
	LD (HL), A
	RET
