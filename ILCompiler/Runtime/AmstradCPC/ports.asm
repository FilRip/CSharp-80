; Write a byte to an I/O port
PORTOUT:
	POP HL		; return address
	POP DE		; value
	POP BC		; port
	OUT (C), E
	JP (HL)

; Read a byte from an I/O port, returned as an int32
PORTIN:
	POP HL		; return address
	POP BC		; port
	IN E, (C)
	LD D, 0
	LD B, D
	LD C, D
	PUSH BC
	PUSH DE
	JP (HL)
