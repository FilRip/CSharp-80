; Check if two sprites touch each other. They don't have to be on the screen.
; Arguments: number, x and y of the first sprite, then of the second one,
;            0 to compare only the rectangles or 1 to compare pixels
; Returns non-zero int32 if they do
SPRITECOLLIDE:
	POP HL
	LD (COLRET), HL		; return address
	POP HL
	LD (COLPIXELS), HL
	LD DE, COLSPRITE2
	CALL COLLIDEARGS
	LD DE, COLSPRITE1
	CALL COLLIDEARGS

	; The first sprite has to be the one on the left
	LD HL, (COLX2)
	LD DE, (COLX1)
	OR A
	SBC HL, DE
	JP P, COLLIDE2
	LD HL, COLSPRITE1
	LD DE, COLSPRITE2
	LD B, 10
COLLIDE1:
	LD C, (HL)
	LD A, (DE)
	LD (HL), A
	LD A, C
	LD (DE), A
	INC HL
	INC DE
	DJNZ COLLIDE1
	LD HL, (COLX2)
	LD DE, (COLX1)
	OR A
	SBC HL, DE
COLLIDE2:

	LD (COLDISTANCE), HL	; Horizontal distance, must be less than the width of the first one
	LD DE, (COLWIDTH1)
	OR A
	SBC HL, DE
	JP NC, COLLIDENO
	LD HL, (COLWIDTH2)
	LD A, H
	OR L
	JP Z, COLLIDENO

	; Find the common lines: HL = first line in the first sprite, DE = in the second one
	LD HL, (COLY2)
	LD DE, (COLY1)
	OR A
	SBC HL, DE
	LD DE, 0
	JP P, COLLIDE3
	EX DE, HL
	OR A
	SBC HL, DE
	EX DE, HL
	LD HL, 0
COLLIDE3:
	PUSH HL
	PUSH DE

	EX DE, HL			; BC = lines of the first one from there
	LD HL, (COLHEIGHT1)
	OR A
	SBC HL, DE
	LD B, H
	LD C, L
	POP DE
	PUSH DE
	JR C, COLLIDENO2
	LD HL, (COLHEIGHT2)	; HL = lines of the second one
	OR A
	SBC HL, DE
	JR C, COLLIDENO2
	PUSH HL				; Keep the smallest
	OR A
	SBC HL, BC
	POP HL
	JR C, COLLIDE4
	LD H, B
	LD L, C
COLLIDE4:
	LD A, H
	OR L
	JR Z, COLLIDENO2
	LD (COLLINES), HL

	LD A, (COLPIXELS)
	OR A
	JR NZ, COLLIDE5
	POP DE
	POP HL
	JP COLLIDEYES

COLLIDENO2:
	POP DE
	POP HL
COLLIDENO:
	LD DE, 0
COLLIDEEND:
	LD HL, 0
	PUSH HL
	PUSH DE
	LD HL, (COLRET)
	JP (HL)
COLLIDEYES:
	LD DE, 1
	JR COLLIDEEND

COLLIDE5:
	CALL SPRITEPAGES
	LD A, (SPRITEPAGE)
	LD (COLLIDEPAGE + 1), A
	CALL SPRITEMASKS

	; Get the address of the first common line of each sprite
	LD HL, (COLWIDTH2)
	CALL SPRITEWIDTH
	LD (COLBYTES2), HL
	POP DE
	LD BC, (COLSPRITE2)
	CALL COLLIDELINE
	LD (COLSPRITE2), HL

	LD HL, (COLWIDTH1)
	CALL SPRITEWIDTH
	LD (COLBYTES1), HL
	POP DE
	LD BC, (COLSPRITE1)
	CALL COLLIDELINE
	EX DE, HL			; DE = line of the first sprite

	; Pixels of the second sprite are moved to be compared with the ones of the first one
	LD HL, (COLDISTANCE)
	CALL PIXCOL
	LD A, C
	LD (COLTAIL), A
	EX DE, HL
	ADD HL, DE
	PUSH HL
	PUSH DE
	LD HL, COLLIDENOSHIFT
	OR A
	JR Z, COLLIDE6
	CALL SPRITESHIFT
	LD HL, SHIFT
COLLIDE6:
	LD (COLLIDESHIFT + 1), HL
	POP DE

	LD HL, (COLBYTES1)	; Bytes to compare: up to the right of the narrowest one
	OR A
	SBC HL, DE
	LD B, L
	LD A, (COLBYTES2)
	CP B
	JR C, COLLIDE7
	LD A, B
	LD HL, COLTAIL		; Without the additional byte due to the shift
	LD (HL), 0
COLLIDE7:
	LD (COLLIDECOUNT + 1), A

	POP DE
	LD HL, (COLSPRITE2)
	LD IY, (COLLINES)

COLLIDELINES:
	PUSH HL
	PUSH DE
	LD C, 0
COLLIDECOUNT:
	LD B, 0				; Set above
COLLIDEBYTES:
	LD A, (HL)
	INC HL
COLLIDESHIFT:
	CALL 0				; Address set above
	OR A
	CALL NZ, COLLIDEBYTE
	JR NZ, COLLIDEFOUND
	INC DE
	DJNZ COLLIDEBYTES
	LD A, (COLTAIL)
	OR A
	JR Z, COLLIDE8
	LD A, C
	OR A
	CALL NZ, COLLIDEBYTE
	JR NZ, COLLIDEFOUND
COLLIDE8:
	POP DE
	LD HL, (COLBYTES1)
	ADD HL, DE
	EX DE, HL
	POP HL
	LD BC, (COLBYTES2)
	ADD HL, BC

	DEC IY
	LD A, IYH
	OR IYL
	JR NZ, COLLIDELINES
	JP COLLIDENO

COLLIDEFOUND:
	POP DE
	POP HL
	JP COLLIDEYES

COLLIDENOSHIFT:
	RET

; Compare the pixels in A with the ones at DE, on exit Z is reset if some are visible in both
; Uses: AF, AF'
COLLIDEBYTE:
	PUSH HL
	LD L, A
COLLIDEPAGE:
	LD H, 0				; Table of the transparent pixels
	LD A, (HL)
	EX AF, AF'
	LD A, (DE)
	LD L, A
	EX AF, AF'
	OR (HL)
	INC A
	POP HL
	RET

; Returns in HL the address of line DE of a sprite, on entry HL = bytes per line, BC = address
; Uses: AF, DE, BC
COLLIDELINE:
	PUSH BC
	LD B, H
	LD C, L
	POP HL
COLLIDELINE1:
	LD A, D
	OR E
	RET Z
	ADD HL, BC
	DEC DE
	JR COLLIDELINE1

; Get arguments number, x and y, on entry DE = address of the description of the sprite
COLLIDEARGS:
	POP IY				; return address
	POP BC				; y
	POP HL				; x
	EX (SP), HL			; number
	PUSH BC
	PUSH DE
	CALL SPRITEENTRY
	POP DE
	LD BC, 6
	LDIR
	POP BC
	POP HL
	EX DE, HL
	LD (HL), E			; x
	INC HL
	LD (HL), D
	INC HL
	LD (HL), C			; y
	INC HL
	LD (HL), B
	JP (IY)

COLSPRITE1:	DW 0		; Address, then what follows
COLWIDTH1:	DW 0
COLHEIGHT1:	DW 0
COLX1:		DW 0
COLY1:		DW 0
COLSPRITE2:	DW 0
COLWIDTH2:	DW 0
COLHEIGHT2:	DW 0
COLX2:		DW 0
COLY2:		DW 0
COLRET:		DW 0
COLPIXELS:	DW 0
COLDISTANCE:	DW 0
COLLINES:	DW 0
COLBYTES1:	DW 0
COLBYTES2:	DW 0
COLTAIL:	DB 0
