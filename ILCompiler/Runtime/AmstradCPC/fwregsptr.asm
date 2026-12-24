; Call a firmware routine with registers read from memory, and store them back
; Arguments: address, pointer to AF, BC, DE, HL
FWREGSPTR:
	POP BC		; return address
	POP HL		; pointer to registers
	POP IY		; routine
	PUSH BC

	LD (FWPTR), HL
	LD DE, 8
	ADD HL, DE
	LD (FWPTREND), HL

	PUSH IX				; Some routines change it

	DI					; No interrupt while the stack pointer is borrowed
	LD (FWPTRSP), SP
	LD SP, (FWPTR)
	POP AF
	POP BC
	POP DE
	POP HL
	LD SP, (FWPTRSP)

	CALL FWCALL			; Enables interrupts

	DI
	LD SP, (FWPTREND)
	PUSH HL
	PUSH DE
	PUSH BC
	PUSH AF
	LD SP, (FWPTRSP)
	EI

	POP IX
	RET

FWPTR:		DW 0
FWPTREND:	DW 0
FWPTRSP:	DW 0
