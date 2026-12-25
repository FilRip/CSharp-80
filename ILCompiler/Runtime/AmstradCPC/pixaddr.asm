; Layout of the video memory, shared by all graphics routines
;
; The drawing screen is the one displayed by the firmware, so that hardware scrolling is
; taken into account, unless another address is given to SCREENSET.

; Set the drawing screen
; Arguments: address (0 for the displayed screen), bytes per line, number of lines
SCREENSET:
	POP BC		; return address
	POP HL
	LD (SCRHEIGHT), HL
	POP HL
	LD (SCRBYTES), HL
	POP HL
	LD (SCRFIXED), HL
	PUSH BC
	RET

; Reserve the memory from 4000H to 7FFFH for a screen: new objects will be created after it.
; Returns non-zero int32, or 0 if the program or its objects are already there
SCREENRESERVE:
	LD HL, (SCRRESERVED)
	LD A, L
	OR A
	JR NZ, SCREENRESERVE1

	LD HL, (HEAPNEXT)
	LD DE, 4001H
	OR A
	SBC HL, DE
	LD HL, 0
	JR NC, SCREENRESERVE1

	LD HL, 8000H
	LD (HEAPNEXT), HL
	LD HL, 1
	LD (SCRRESERVED), HL

SCREENRESERVE1:
	POP BC		; return address
	LD DE, 0
	PUSH DE
	PUSH HL
	PUSH BC
	RET

; Find a pixel in the video memory, whatever the screen mode
;
; On Entry: HL = x, DE = y, (0, 0) is top left
; On Exit: Carry clear if the pixel is out of the screen, otherwise carry set and
;          HL = address of the byte
;          E = position of the pixel in this byte, from the left
;          D = mask of the leftmost pixel of a byte
; Uses: AF, BC, IY
PIXADDR:
	LD A, D		; 0 <= y < 512, the exact limit is checked below
	CP 2
	JR NC, PIXOUT
	LD A, H		; 0 <= x < 1024
	CP 4
	JR NC, PIXOUT

	PUSH HL		; y < height
	LD HL, (SCRHEIGHT)
	DEC HL
	OR A
	SBC HL, DE
	POP HL
	JR C, PIXOUT

	CALL PIXCOL
	LD A, H		; x < width
	OR A
	JR NZ, PIXOUT
	LD A, (SCRBYTES)
	DEC A
	CP L
	JR C, PIXOUT

	PUSH BC
	PUSH HL
	CALL ROWADDR
	POP BC
	ADD HL, BC
	LD A, H
	AND 7
	ADD A, D
	LD H, A		; HL = address of the byte
	POP BC
	LD E, C
	CALL PIXLEFT
	LD D, A
	SCF
	RET

PIXOUT:
	OR A
	RET

; Convert a x-coordinate (signed)
; On Entry: HL = x
; On Exit: HL = byte in the line, C = pixel in this byte
; Uses: AF, B
PIXCOL:
	LD A, (CPCFWBC)	; The state of the Gate Array has the screen mode in bits 0 and 1
	AND 3
	LD B, A
	INC B		; A byte has 2, 4 or 8 pixels: 1, 2 or 3 bits of x

	PUSH HL
	XOR A
PIXCOL1:
	SCF
	RLA
	SRA H
	RR L
	DJNZ PIXCOL1
	EX (SP), HL
	AND L
	LD C, A
	POP HL
	RET

; Returns in A the mask of the leftmost pixel of a byte
PIXLEFT:
	XOR A
	JR PIXMASK1

; Returns in A the mask of the pixels of a byte from the one in A, up to the rightmost one
PIXMASK:
	ADD A, 3
PIXMASK1:
	PUSH HL
	PUSH DE
	LD E, A
	LD D, 0
	LD A, (CPCFWBC)
	AND 3
	LD HL, PIXMASKS0
	JR Z, PIXMASK2
	LD HL, PIXMASKS1
	DEC A
	JR Z, PIXMASK2
	LD HL, PIXMASKS2
PIXMASK2:
	ADD HL, DE
	LD A, (HL)
	POP DE
	POP HL
	RET

; For each mode: leftmost pixel, number of pixels, unused, then pixels from 0, 1, ...
PIXMASKS0:	DB 0AAH, 2, 0, 0FFH, 55H, 0
PIXMASKS1:	DB 88H, 4, 0, 0FFH, 77H, 33H, 11H, 0
PIXMASKS2:	DB 80H, 8, 0, 0FFH, 7FH, 3FH, 1FH, 0FH, 7, 3, 1, 0

; Returns in A the number of pixels of a byte
PIXCOUNT:
	LD A, 1
	JR PIXMASK1

; Convert a pen
; On Entry: C = pen, D = mask of the leftmost pixel
; On Exit: C = colour of the leftmost pixel
; Uses: AF
PIXPEN:
	; Spread the bits of the pen as for the leftmost pixel of a byte in mode 0,
	; the other modes use the first ones of these bits
	LD A, C
	LD C, 0
	RRCA
	JR NC, PIXPEN1
	SET 7, C
PIXPEN1:
	RRCA
	JR NC, PIXPEN2
	SET 3, C
PIXPEN2:
	RRCA
	JR NC, PIXPEN3
	SET 5, C
PIXPEN3:
	RRCA
	JR NC, PIXPEN4
	SET 1, C
PIXPEN4:
	LD A, C
	AND D
	LD C, A
	RET

; Find a line in the video memory
; On Entry: DE = y
; On Exit: HL = offset of the first byte in the 2 KB block of the line
;          D = high byte of the address of this block
; Uses: AF, B, IY
ROWADDR:
	PUSH DE
	LD A, E		; A = y / 8
	SRL D
	RRA
	SRL D
	RRA
	SRL D
	RRA

	LD DE, (SCRBYTES)	; HL = A * bytes per line
	LD HL, 0
	ADD A, A
	ADD A, A
	LD B, 6
ROWADDR1:
	ADD HL, HL
	ADD A, A
	JR NC, ROWADDR2
	ADD HL, DE
ROWADDR2:
	DJNZ ROWADDR1

	EX DE, HL
	CALL SCRLOC
	ADD HL, DE
	LD B, A
	LD A, H
	AND 7
	LD H, A

	POP DE
	LD A, E		; Line in the character row * 0800H
	AND 7
	ADD A, A
	ADD A, A
	ADD A, A
	ADD A, B
	LD D, A
	RET

; Returns in A the high byte of the drawing screen, in HL the offset of its first byte
; Uses: AF, IY
SCRLOC:
	LD HL, (SCRFIXED)
	LD A, H
	OR L
	JR Z, SCRLOC1

	LD A, H
	PUSH AF
	AND 7
	LD H, A
	POP AF
	AND 0C0H
	RET

SCRLOC1:
	LD IY, 0BC0BH		; SCR GET LOCATION
	JP FWCALL

; Start drawing several lines, on entry DE = y
; Uses: AF, HL, B, IY
FIRSTLINE:
	CALL ROWADDR
	LD (LINEOFFSET), HL
	LD A, D
	LD (LINEBLOCK), A
	RET

; Go to the next line
; Uses: AF, HL, DE
NEXTLINE:
	LD A, (LINEBLOCK)
	ADD A, 8
	LD (LINEBLOCK), A
	AND 38H
	RET NZ

	LD A, (LINEBLOCK)	; Next row of characters
	SUB 40H
	LD (LINEBLOCK), A
	LD HL, (LINEOFFSET)
	LD DE, (SCRBYTES)
	ADD HL, DE
	LD A, H
	AND 7
	LD H, A
	LD (LINEOFFSET), HL
	RET

; Returns in DE the address of a byte of the current line, on entry A = position in the line (signed)
; Uses: AF, HL
LINEADDR:
	LD E, A
	ADD A, A
	SBC A, A
	LD D, A
	LD HL, (LINEOFFSET)
	ADD HL, DE
	LD A, H
	AND 7
	LD D, A
	LD A, (LINEBLOCK)
	ADD A, D
	LD D, A
	LD E, L
	RET

; Go to the next byte of a line, to be called when INC E gives 0
; On Entry: DE = address
; Uses: AF
NEXTBLOCK:
	INC D
	LD A, D
	AND 7
	RET NZ
	LD A, D		; The 2 KB blocks are circular
	SUB 8
	LD D, A
	RET

SCRFIXED:	DW 0
SCRRESERVED:	DW 0
SCRBYTES:	DW 80
SCRHEIGHT:	DW 200
LINEOFFSET:	DW 0
LINEBLOCK:	DB 0
