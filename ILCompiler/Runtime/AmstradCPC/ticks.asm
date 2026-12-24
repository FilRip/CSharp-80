; Returns the 32 bit clock of the firmware, incremented 300 times per second
TICKS:
	LD IY, 0BD0DH		; KL TIME PLEASE
	CALL FWCALL

	POP BC	; return address

	PUSH DE
	PUSH HL

	PUSH BC
	RET
