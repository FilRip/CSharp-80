; Display a screen
; Arguments: address, bytes per line, number of lines
SCREENSHOW:
	POP BC		; return address
	POP HL
	SRL H
	RR L
	SRL L
	SRL L
	LD D, L		; D = rows of characters, up to 34
	POP HL
	LD E, L
	SRL E		; E = characters of the CRTC per line
	POP HL
	PUSH BC
	PUSH DE
	PUSH HL

	LD IY, 0BD19H		; MC WAIT FLYBACK
	CALL FWCALL

	POP HL
	PUSH HL
	LD A, H
	AND 0C0H
	LD IY, 0BC08H		; SCR SET BASE
	CALL FWCALL
	POP HL
	LD A, H
	AND 7
	LD H, A
	LD IY, 0BC05H		; SCR SET OFFSET
	CALL FWCALL

	POP DE
	LD A, E
	LD L, 1				; Characters per line
	CALL CRTCSET
	ADD A, 52
	SRL A
	LD L, 2				; Horizontal position, to keep it in the center of the monitor
	CALL CRTCSET
	LD A, D
	LD L, 6				; Number of rows
	CALL CRTCSET
	ADD A, 36
	SRL A
	LD L, 7				; Vertical position

; Write A to the register L of the CRTC
; Uses: BC
CRTCSET:
	LD BC, 0BC00H
	OUT (C), L
	INC B
	OUT (C), A
	RET
