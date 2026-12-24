; Returns non-zero int32 on stack if a character is waiting in the keyboard buffer
KEYAVAIL:
	LD IY, 0BB09H		; KM READ CHAR
	CALL FWCALL
	LD HL, 0
	JR NC, KEYAVAIL1

	LD IY, 0BB0CH		; KM CHAR RETURN: leave it for the next read
	CALL FWCALL
	LD HL, 1

KEYAVAIL1:
	POP BC	; return address

	LD DE, 0
	PUSH DE
	PUSH HL

	PUSH BC
	RET
