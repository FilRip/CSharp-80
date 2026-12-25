; Convert a drawing made of characters to the data of a sprite
; Arguments: address of the characters (UTF-16), number of characters, width, address of the data
ENCODESPRITE:
	POP BC
	LD (ENCRET), BC		; return address
	POP DE				; DE = data
	POP HL
	LD (ENCWIDTH), HL
	POP HL
	LD (ENCCOUNT), HL
	LD A, H
	OR L
	POP HL				; HL = characters
	JR Z, ENCODEEND

ENCODELINE:
	LD BC, (ENCWIDTH)
	LD (ENCX), BC

ENCODEBYTE:
	XOR A
	LD (DE), A
	LD (ENCPIXEL), A

ENCODEPIXEL:
	LD A, (HL)			; Get the pen
	INC HL
	INC HL
	SUB '0'
	JR C, ENCODE1
	CP 10
	JR C, ENCODE2
	SUB 'A' - '0'
	JR C, ENCODE1
	CP 6
	JR NC, ENCODE1
	ADD A, 10
	JR ENCODE2
ENCODE1:
	XOR A
ENCODE2:

	PUSH DE				; Put it at its place in the byte
	LD C, A
	CALL PIXLEFT
	LD D, A
	CALL PIXPEN
	POP DE
	LD A, (ENCPIXEL)
	LD B, A
	INC B
	JR ENCODE4
ENCODE3:
	SRL C
ENCODE4:
	DJNZ ENCODE3
	LD A, (DE)
	OR C
	LD (DE), A

	LD BC, (ENCCOUNT)
	DEC BC
	LD (ENCCOUNT), BC
	LD A, B
	OR C
	JR Z, ENCODEEND

	LD BC, (ENCX)
	DEC BC
	LD (ENCX), BC
	LD A, B
	OR C
	JR NZ, ENCODE5
	INC DE				; Each line starts with a new byte
	JR ENCODELINE

ENCODE5:
	LD A, (ENCPIXEL)
	INC A
	LD (ENCPIXEL), A
	LD B, A
	CALL PIXCOUNT
	CP B
	JR NZ, ENCODEPIXEL
	INC DE
	JR ENCODEBYTE

ENCODEEND:
	LD HL, (ENCRET)
	JP (HL)

ENCRET:		DW 0
ENCWIDTH:	DW 0
ENCCOUNT:	DW 0
ENCX:		DW 0
ENCPIXEL:	DB 0
