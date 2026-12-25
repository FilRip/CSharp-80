; Sprites, in all screen modes
;
; The data of a sprite are the bytes of the video memory, from left to right then from top to bottom.
; Each line starts with a new byte.

SPRITECOUNT	EQU 64

; Define a sprite
; Arguments: number, address, width, height
SPRITEDEF:
	POP BC		; return address
	POP HL
	LD (SPRHEIGHT), HL
	POP HL
	LD (SPRWIDTH), HL
	POP HL
	LD (SPRSOURCE), HL
	POP HL
	PUSH BC

	CALL SPRITEENTRY
	EX DE, HL
	LD HL, SPRSOURCE
	LD BC, 6
	LDIR
	RET

; Returns in HL the definition of the sprite number L
SPRITEENTRY:
	LD A, L
	AND SPRITECOUNT - 1
	ADD A, A
	LD L, A
	LD H, 0
	LD D, H
	LD E, L
	ADD HL, HL
	ADD HL, DE
	LD DE, SPRITETABLE
	ADD HL, DE
	RET

; Get arguments x and y, then the number of a sprite and its definition
SPRITEARGS:
	POP BC		; return address of this routine
	POP HL
	LD (SPRY), HL
	POP HL
	LD (SPRX), HL
	POP HL
	POP DE		; return address of the caller
	PUSH DE
	PUSH BC

	CALL SPRITEENTRY
	LD DE, SPRSOURCE
	LD BC, 6
	LDIR
	RET

; Draw a sprite that was defined
; Arguments: number, x, y, transparent
SPRITEDRAW:
	POP HL		; return address
	POP DE
	LD A, E
	LD (SPRTRANSP), A
	POP BC		; y
	POP DE		; x
	EX (SP), HL	; number, return address is now under the arguments
	PUSH HL
	PUSH DE
	PUSH BC
	CALL SPRITEARGS
	JP SPRITE

; Draw a sprite
; Arguments: width, height, x, y, address, transparent
SPRITEDRAWAT:
	POP BC		; return address
	POP DE
	LD A, E
	LD (SPRTRANSP), A
	POP HL
	LD (SPRSOURCE), HL
	POP HL
	LD (SPRY), HL
	POP HL
	LD (SPRX), HL
	POP HL
	LD (SPRHEIGHT), HL
	POP HL
	LD (SPRWIDTH), HL
	PUSH BC

SPRITE:
	CALL SPRITEPREPARE
	RET C

	; Horizontal clipping. The sprite has an additional byte when it is not aligned on a byte
	LD A, (SPRSHIFT)
	CALL SPRITESHIFT
	LD A, (SPRSHIFT)
	ADD A, 0FFH
	LD A, (SPRBYTES)
	ADC A, 0
	LD C, A		; C = end of the visible part
	LD B, 0		; B = start of the visible part

	LD A, (SPRCOLUMN)
	OR A
	JP M, SPRITE1
	LD E, A
	LD A, (SCRBYTES)
	SUB E
	RET C
	RET Z
	JR SPRITE2
SPRITE1:
	NEG
	LD B, A
	CP C
	RET NC
	LD E, A
	LD A, (SCRBYTES)
	ADD A, E
SPRITE2:
	CP C		; A = space up to the right of the screen
	JR NC, SPRITE3
	LD C, A
SPRITE3:
	LD A, B
	LD (SPRSKIP), A
	LD A, (SPRCOLUMN)
	ADD A, B
	LD (SPRCOLUMN), A

	LD A, (SPRBYTES)	; Is the additional byte visible
	CP C
	LD A, 0
	JR NC, SPRITE4
	DEC C
	INC A
SPRITE4:
	LD (SPRTAIL), A
	LD A, C
	SUB B
	LD (SPRITE8 + 1), A
	LD B, A
	LD A, (SPRBYTES)	; Bytes to skip between two lines
	SUB B
	LD L, A
	LD H, 0
	LD (SPRITE10 + 1), HL

	; Choose the routine to draw a line
	LD A, (SPRTRANSP)
	OR A
	JR Z, SPRITE5
	CALL SPRITEMASKS
	LD HL, LINETRANSP
	LD A, (SPRSHIFT)
	OR A
	JR Z, SPRITE6
	LD HL, LINETRANSPTABLE
	CALL PIXCOUNT
	CP 8
	JR NZ, SPRITE6
	LD HL, LINETRANSPSHIFT
	JR SPRITE6
SPRITE5:
	LD HL, LINEOPAQUE
	LD A, (SPRSHIFT)
	OR A
	JR Z, SPRITE6
	LD HL, LINEOPAQUETABLE
	CALL PIXCOUNT
	CP 8
	JR NZ, SPRITE6
	LD HL, LINEOPAQUESHIFT
SPRITE6:
	LD (SPRITE9 + 1), HL

	LD A, (SPRCOLUMN)
	CALL LINEADDR		; DE = address on the screen
	LD HL, (SPRSOURCE)
	LD A, (SPRSKIP)
	LD C, A
	LD B, 0
	ADD HL, BC			; HL = address in the sprite
	LD IY, (SPRLINES)

SPRITE7:
	PUSH DE
SPRITE8:
	LD B, 0				; Number of bytes, set above
SPRITE9:
	CALL 0				; Address set above
	POP DE
SPRITE10:
	LD BC, 0			; Set above
	ADD HL, BC

	LD A, D				; Next line
	ADD A, 8
	LD D, A
	AND 38H
	CALL Z, SPRITEROW

	DEC IY
	LD A, IYH
	OR IYL
	JP NZ, SPRITE7
	RET

; Go to the next row of characters
; On Entry: DE = address on the screen, 8 lines below the first one of the current row
; On Exit: DE = address on the screen
; Uses: AF, BC
SPRITEROW:
	PUSH HL
	LD A, D
	AND 0F8H
	SUB 40H
	LD (LINEBLOCK), A
	LD HL, (LINEOFFSET)
	LD DE, (SCRBYTES)
	ADD HL, DE
	LD A, H
	AND 7
	LD H, A
	LD (LINEOFFSET), HL
	LD A, (SPRCOLUMN)
	CALL LINEADDR
	POP HL
	RET

; Lines aligned on a byte
; On Entry: HL = sprite, DE = screen, B = number of bytes
LINEOPAQUE:
	LD A, D				; Quick copy unless the end of a 2 KB block is reached
	AND 7
	CP 7
	JR NZ, LINEOPAQUE1
	LD A, E
	ADD A, B
	JR C, LINEOPAQUE2
LINEOPAQUE1:
	LD C, B
	LD B, 0
	LDIR
	RET
LINEOPAQUE2:
	LD A, (HL)
	LD (DE), A
	INC HL
	INC E
	CALL Z, NEXTBLOCK
	DJNZ LINEOPAQUE2
	RET

LINETRANSP:
	LD A, (HL)
	OR A
	JR Z, LINETRANSP1
	PUSH HL
	LD L, A
LINETRANSP2:
	LD H, 0				; Table of the pixels to keep
	LD A, (DE)
	AND (HL)
	OR L
	LD (DE), A
	POP HL
LINETRANSP1:
	INC HL
	INC E
	CALL Z, NEXTBLOCK
	DJNZ LINETRANSP
	RET

; Lines that are not aligned on a byte
; On Entry: HL = sprite, DE = screen, B = number of bytes without the additional one, may be 0
LINEOPAQUESHIFT:
	CALL SHIFTSTART
	LD A, B
	OR A
	JR Z, LINEOPAQUESHIFT3
	LD A, (SPRSKIP)
	OR A
	JR NZ, LINEOPAQUESHIFT1

	LD A, (HL)			; The first byte keeps the pixels on the left of the sprite
	INC HL
	CALL SHIFT
	PUSH BC
	LD C, A
	LD A, (SHIFTREST)
	LD B, A
	LD A, (DE)
	AND B
	OR C
	LD (DE), A
	POP BC
	JR LINEOPAQUESHIFT2

LINEOPAQUESHIFT1:
	LD A, (HL)
	INC HL
	CALL SHIFT
	LD (DE), A
LINEOPAQUESHIFT2:
	INC E
	CALL Z, NEXTBLOCK
	DJNZ LINEOPAQUESHIFT1

LINEOPAQUESHIFT3:
	LD A, (SPRTAIL)
	OR A
	RET Z
	LD A, (SHIFTMASK)	; The additional byte keeps the pixels on the right
	LD B, A
	LD A, (DE)
	AND B
	OR C
	LD (DE), A
	RET

; The same in modes 0 and 1, with a table of the rotated bytes
; HL' = table, E' = mask of the pixels for this byte, D' = mask of the pixels for the next byte
LINEOPAQUETABLE:
	CALL SHIFTSTART
	LD A, B
	OR A
	JP Z, LINEOPAQUESHIFT3
	LD A, (SPRSKIP)
	OR A
	JR NZ, LINEOPAQUETABLE1

	LD A, (HL)			; The first byte keeps the pixels on the left of the sprite
	INC HL
	CALL SHIFT
	PUSH BC
	LD C, A
	LD A, (SHIFTREST)
	LD B, A
	LD A, (DE)
	AND B
	OR C
	LD (DE), A
	POP BC
	JR LINEOPAQUETABLE2

LINEOPAQUETABLE1:
	LD A, (HL)
	INC HL
	EXX
	LD L, A
	LD A, (HL)
	AND E
	EXX
	OR C
	LD (DE), A
	EXX
	LD A, (HL)
	AND D
	EXX
	LD C, A
LINEOPAQUETABLE2:
	INC E
	CALL Z, NEXTBLOCK
	DJNZ LINEOPAQUETABLE1
	JP LINEOPAQUESHIFT3

LINETRANSPTABLE:
	CALL SHIFTSTART
	LD A, B
	OR A
	JP Z, LINETRANSPSHIFT3
LINETRANSPTABLE1:
	LD A, (HL)
	INC HL
	EXX
	LD L, A
	LD A, (HL)
	AND E
	EXX
	OR C
	JR Z, LINETRANSPTABLE2
	PUSH HL
	LD L, A
LINETRANSPTABLE3:
	LD H, 0				; Table of the pixels to keep
	LD A, (DE)
	AND (HL)
	OR L
	LD (DE), A
	POP HL
LINETRANSPTABLE2:
	EXX
	LD A, (HL)
	AND D
	EXX
	LD C, A
	INC E
	CALL Z, NEXTBLOCK
	DJNZ LINETRANSPTABLE1
	JP LINETRANSPSHIFT3

LINETRANSPSHIFT:
	CALL SHIFTSTART
	LD A, B
	OR A
	JR Z, LINETRANSPSHIFT3
LINETRANSPSHIFT1:
	LD A, (HL)
	INC HL
	CALL SHIFT
	OR A
	CALL NZ, PUTTRANSP
	INC E
	CALL Z, NEXTBLOCK
	DJNZ LINETRANSPSHIFT1
LINETRANSPSHIFT3:
	LD A, (SPRTAIL)
	OR A
	RET Z
	LD A, C
PUTTRANSP:
	PUSH HL
	LD L, A
PUTTRANSP1:
	LD H, 0				; Table of the pixels to keep
	LD A, (DE)
	AND (HL)
	OR L
	LD (DE), A
	POP HL
	RET

; Copy a part of the screen into the data of a sprite
; Arguments: number, x, y
SPRITEGRAB:
	POP HL		; return address
	POP BC		; y
	POP DE		; x
	EX (SP), HL	; number, return address is now under the arguments
	PUSH HL
	PUSH DE
	PUSH BC
	CALL SPRITEARGS

	CALL SPRITEPREPARE
	RET C

	; Pixels have to be moved to the left, which is the same as to the right by the rest of a byte
	LD A, (SPRSHIFT)
	OR A
	JR Z, SPRITEGRAB1
	LD B, A
	CALL PIXCOUNT
	SUB B
	CALL SPRITESHIFT

SPRITEGRAB1:
	LD A, (SPRCOLUMN)
	CALL LINEADDR
	LD HL, (SPRSOURCE)
	LD IY, (SPRLINES)

SPRITEGRAB2:
	PUSH DE
	LD A, (SPRBYTES)
	LD B, A
	LD A, (SPRSHIFT)
	OR A
	JR NZ, SPRITEGRAB4

SPRITEGRAB3:
	LD A, (DE)
	LD (HL), A
	INC HL
	INC E
	CALL Z, NEXTBLOCK
	DJNZ SPRITEGRAB3
	JR SPRITEGRAB6

SPRITEGRAB4:
	LD C, 0
	LD A, (DE)
	CALL SHIFT
SPRITEGRAB5:
	INC E
	CALL Z, NEXTBLOCK
	LD A, (DE)
	CALL SHIFT
	LD (HL), A
	INC HL
	DJNZ SPRITEGRAB5

SPRITEGRAB6:
	POP DE
	LD A, D				; Next line
	ADD A, 8
	LD D, A
	AND 38H
	CALL Z, SPRITEROW

	DEC IY
	LD A, IYH
	OR IYL
	JR NZ, SPRITEGRAB2
	RET

; Get memory for the tables, the first time
; Uses: AF, HL, DE
SPRITEPAGES:
	LD A, (SPRITEPAGE)
	OR A
	RET NZ
	LD HL, (HEAPNEXT)
	LD DE, 255
	ADD HL, DE
	LD L, 0
	LD A, H
	LD (SPRITEPAGE), A
	LD (LINETRANSP2 + 1), A
	LD (LINETRANSPTABLE3 + 1), A
	LD (PUTTRANSP1 + 1), A
	LD DE, 1024
	ADD HL, DE
	LD (HEAPNEXT), HL
	RET

; Convert a width in pixels to a number of bytes
; On Entry: HL = width
; On Exit: HL = bytes
; Uses: AF, BC
SPRITEWIDTH:
	CALL PIXCOL
	LD A, C
	OR A
	RET Z
	INC HL
	RET

; Compute the position of a sprite, and remove the lines that are out of the screen
; On Exit: Carry set if there is nothing to draw
SPRITEPREPARE:
	CALL SPRITEPAGES
	LD HL, (SPRX)
	CALL PIXCOL
	LD A, C
	LD (SPRSHIFT), A
	LD A, L
	LD (SPRCOLUMN), A
	ADD A, A			; Far from the screen if this doesn't fit in a signed byte
	SBC A, A
	CP H
	JR NZ, SPRITENONE

	LD HL, (SPRWIDTH)
	CALL SPRITEWIDTH
	LD A, H
	OR A
	JR NZ, SPRITENONE
	LD A, L
	OR A
	JR Z, SPRITENONE
	CP 101
	JR NC, SPRITENONE
	LD (SPRBYTES), A

	LD DE, (SPRY)
	LD BC, (SPRHEIGHT)
	LD A, B
	OR C
	JR Z, SPRITENONE

SPRITEPREPARE2:
	BIT 7, D			; Lines above the screen
	JR Z, SPRITEPREPARE3
	PUSH DE
	LD A, (SPRBYTES)
	LD E, A
	LD D, 0
	LD HL, (SPRSOURCE)
	ADD HL, DE
	LD (SPRSOURCE), HL
	POP DE
	INC DE
	DEC BC
	LD A, B
	OR C
	JR NZ, SPRITEPREPARE2
SPRITENONE:
	SCF
	RET

SPRITEPREPARE3:
	LD HL, (SCRHEIGHT)
	OR A
	SBC HL, DE
	JR C, SPRITENONE
	JR Z, SPRITENONE
	PUSH HL				; Lines below the screen
	OR A
	SBC HL, BC
	POP HL
	JR C, SPRITEPREPARE4
	LD H, B
	LD L, C
SPRITEPREPARE4:
	LD (SPRLINES), HL
	CALL FIRSTLINE
	OR A
	RET

; Prepare to move pixels to the right, on entry A = number of pixels
; Uses: AF, HL, DE, C, and prepares the alternate registers in modes 0 and 1
SPRITESHIFT:
	OR A
	RET Z
	LD E, A
	CALL PIXMASK
	LD (SHIFTMASK), A
	LD (SHIFT2 + 1), A
	CPL
	LD (SHIFTREST), A
	LD (SHIFT3 + 1), A

	LD A, (CPCFWBC)
	AND 3
	CP 2
	JR Z, SPRITESHIFT4

	; Modes 0 and 1: get the table for this number of pixels, there are 3 of them
	ADD A, A
	ADD A, A
	OR E
	LD C, A				; C = value identifying the content of the table
	LD D, 0
	DEC E
	LD HL, SPRITETABLES
	ADD HL, DE
	LD A, (SPRITEPAGE)
	INC A
	ADD A, E
	LD D, A				; D = high byte of the address of the table
	LD A, (HL)
	CP C
	LD (HL), C
	JR Z, SPRITESHIFT3	; This table is ready

	LD HL, ROTATE0_1
	LD A, C
	CP 4
	JR C, SPRITESHIFT1
	PUSH DE
	LD D, 0
	LD HL, ROTATES1
	ADD HL, DE
	ADD HL, DE
	LD A, (HL)
	INC HL
	LD H, (HL)
	LD L, A
	POP DE
SPRITESHIFT1:
	LD (SPRITESHIFT2 + 2), HL
	LD H, D
	LD L, 0
SPRITESHIFT2:
	LD A, L
	CALL 0				; Address set above
	LD (HL), A
	INC L
	JR NZ, SPRITESHIFT2

SPRITESHIFT3:
	PUSH DE
	EXX
	POP HL				; H = table
	LD A, (SHIFTMASK)
	LD E, A
	CPL
	LD D, A
	EXX
	LD HL, ROTATETABLE
	LD (SHIFT1 + 1), HL
	RET

SPRITESHIFT4:
	LD D, 0
	DEC E
	LD HL, ROTATES2
	ADD HL, DE
	ADD HL, DE
	LD A, (HL)
	INC HL
	LD H, (HL)
	LD L, A
	LD (SHIFT1 + 1), HL
	RET

ROTATES1:	DW ROTATE1_1, ROTATE1_2, ROTATE1_3
ROTATES2:	DW ROTATE2_1, ROTATE2_2, ROTATE2_3, ROTATE2_4, ROTATE2_5, ROTATE2_6, ROTATE2_7

; Get the pixels coming from the byte before the first visible one
; On Entry: HL = sprite
; On Exit: C = pixels
SHIFTSTART:
	LD C, 0
	LD A, (SPRSKIP)
	OR A
	RET Z
	DEC HL
	LD A, (HL)
	INC HL

; Move the pixels of a byte to the right
; On Entry: A = byte, C = pixels coming from the previous byte
; On Exit: A = result, C = pixels for the next byte
; Uses: AF', B', C', L'
SHIFT:
SHIFT1:
	CALL 0				; Address set by SPRITESHIFT
	EXX
	LD B, A
SHIFT2:
	AND 0				; Mask set by SPRITESHIFT
	EXX
	OR C
	EX AF, AF'
	EXX
	LD A, B
	EXX
SHIFT3:
	AND 0				; Mask set by SPRITESHIFT
	LD C, A
	EX AF, AF'
	RET

ROTATETABLE:
	EXX
	LD L, A
	LD A, (HL)
	EXX
	RET

; Rotate the pixels of a byte to the right, for each mode and number of pixels
ROTATE0_1:
	EXX
	LD C, A
	RRCA
	AND 55H
	LD B, A
	LD A, C
	RLCA
	AND 0AAH
	OR B
	EXX
	RET

ROTATE1_3:
	CALL ROTATE1_1
ROTATE1_2:
	CALL ROTATE1_1
ROTATE1_1:
	RRCA
	EXX
	LD C, A
	AND 88H				; These 2 bits have to be exchanged
	LD A, C
	JP PE, ROTATE1_0
	XOR 88H
ROTATE1_0:
	EXX
	RET

ROTATE2_7:
	RRCA
ROTATE2_6:
	RRCA
ROTATE2_5:
	RRCA
ROTATE2_4:
	RRCA
ROTATE2_3:
	RRCA
ROTATE2_2:
	RRCA
ROTATE2_1:
	RRCA
	RET

; Prepare the table of the pixels to keep on the screen for each byte of a transparent sprite
SPRITEMASKS:
	LD A, (CPCFWBC)
	AND 3
	LD HL, SPRITEKEEPMODE
	CP (HL)
	RET Z				; Already done for this mode
	LD (HL), A

	LD A, (SPRITEPAGE)
	LD H, A
	LD L, 0
SPRITEMASKS1:
	CALL PIXCOUNT
	LD E, A
	CALL PIXLEFT
	LD D, A
	LD C, 0FFH
SPRITEMASKS2:
	LD A, L
	AND D
	JR Z, SPRITEMASKS3
	LD A, D
	CPL
	AND C
	LD C, A
SPRITEMASKS3:
	SRL D
	DEC E
	JR NZ, SPRITEMASKS2
	LD (HL), C
	INC L
	JR NZ, SPRITEMASKS1
	RET

SPRSOURCE:	DW 0		; These 3 are copied from the definition of the sprite
SPRWIDTH:	DW 0
SPRHEIGHT:	DW 0
SPRX:		DW 0
SPRY:		DW 0
SPRLINES:	DW 0
SPRTRANSP:	DB 0
SPRSHIFT:	DB 0
SPRCOLUMN:	DB 0
SPRBYTES:	DB 0
SPRSKIP:	DB 0
SPRTAIL:	DB 0
SHIFTMASK:	DB 0
SHIFTREST:	DB 0
SPRITEKEEPMODE:	DB 0FFH
SPRITETABLES:	DB 0, 0, 0	; Mode * 4 + number of pixels, for each table of rotated bytes

SPRITETABLE:
	DC SPRITECOUNT * 6, 0

; High byte of the address of 4 tables of 256 bytes: pixels to keep for each byte of a transparent
; sprite, then bytes rotated by 1, 2 and 3 pixels
SPRITEPAGE:	DB 0
