SETXY:
	POP BC	; return address

	POP HL	 ; y
	POP DE	 ; x

	PUSH BC

	LD H, E
	INC H		; Firmware positions start from 1
	INC L

	LD IY, 0BB75H		; TXT SET CURSOR
	JP FWCALL
