; Call a firmware routine with the given registers
; Arguments: address, AF, BC, DE, HL
; Returns HL and AF as a uint32, HL is the msw
FWREGS:
	POP HL
	LD (FWREGSRET), HL	; return address

	POP HL
	POP DE
	POP BC
	POP AF
	POP IY

	PUSH IX				; Some routines change it
	CALL FWCALL
	POP IX

	PUSH HL
	PUSH AF

	LD HL, (FWREGSRET)
	JP (HL)

FWREGSRET:	DW 0
