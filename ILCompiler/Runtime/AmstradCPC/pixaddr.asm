; Find a pixel in the video memory, whatever the screen mode
;
; On Entry: HL = x, DE = y, (0, 0) is top left
; On Exit: Carry clear if the pixel is out of the screen, otherwise carry set and
;          HL = address of the byte
;          E = position of the pixel in this byte, from the left
;          D = mask of the leftmost pixel of a byte
; Uses: AF, BC, IY
PIXADDR:
	LD A, D		; 0 <= y < 200
	OR A
	JR NZ, PIXOUT
	LD A, E
	CP 200
	JR NC, PIXOUT

	LD A, H		; 0 <= x < 768, the exact limit is checked below
	CP 3
	JR NC, PIXOUT

	LD A, (CPCFWBC)	; The state of the Gate Array has the screen mode in bits 0 and 1
	AND 3
	LD B, A
	INC B		; A byte has 2, 4 or 8 pixels: 1, 2 or 3 bits of x

	PUSH HL
	XOR A
PIXADDR1:
	SCF
	RLA
	SRL H
	RR L
	DJNZ PIXADDR1
	EX (SP), HL
	AND L
	LD C, A		; C = pixel in the byte
	POP HL		; HL = byte in the line

	LD A, H
	OR A
	JR NZ, PIXOUT
	LD A, L
	CP 80
	JR NC, PIXOUT

	LD A, E		; Line in the character row * 0800H
	AND 7
	RLCA
	RLCA
	RLCA
	LD B, A

	LD A, E		; DE = (y / 8) * 80 + byte in the line
	AND 0F8H
	LD E, A
	LD D, 0
	EX DE, HL
	ADD HL, HL
	PUSH HL
	ADD HL, HL
	ADD HL, HL
	ADD HL, DE
	POP DE
	ADD HL, DE
	EX DE, HL

	LD IY, 0BC0BH		; SCR GET LOCATION: A = screen base, HL = offset due to scrolling
	CALL FWCALL

	ADD HL, DE
	LD D, A
	LD A, H
	AND 7
	OR D
	ADD A, B
	LD H, A		; HL = address of the byte

	LD E, C

	LD D, 0AAH
	LD A, (CPCFWBC)
	AND 3
	JR Z, PIXIN
	LD D, 88H
	DEC A
	JR Z, PIXIN
	LD D, 80H
PIXIN:
	SCF
	RET

PIXOUT:
	OR A
	RET
