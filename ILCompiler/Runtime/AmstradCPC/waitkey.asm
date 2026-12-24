; Waits for a character from the keyboard and returns it as an int32 on the stack
WAITKEY:
	LD IY, 0BB06H		; KM WAIT CHAR
	CALL FWCALL

	POP BC	; return address

	LD HL, 0
	PUSH HL
	LD L, A
	PUSH HL

	PUSH BC
	RET
