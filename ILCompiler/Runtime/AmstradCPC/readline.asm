; read a line (upto 240 characters) of text
READLINE:
	LD IY, 0BB81H		; TXT CUR ON
	CALL FWCALL

	LD HL, INPUTBUF
	LD B, 0				; Number of characters entered

READNEXTKEY:
	LD IY, 0BB06H		; KM WAIT CHAR
	CALL FWCALL

	CP 13
	JR Z, READOVER
	CP 127
	JR Z, READDEL

	CP 32				; Ignore control codes, cursor keys, ...
	JR C, READNEXTKEY
	CP 224
	JR NC, READNEXTKEY

	LD C, A
	LD A, B
	CP 240
	JR NC, READNEXTKEY	; Buffer is full

	LD A, C
	LD (HL), A
	INC HL
	INC B
	CALL CPCPUTC
	JR READNEXTKEY

READDEL:
	LD A, B
	OR A
	JR Z, READNEXTKEY

	DEC HL
	DEC B
	LD A, 8
	CALL CPCPUTC
	LD A, 32
	CALL CPCPUTC
	LD A, 8
	CALL CPCPUTC
	JR READNEXTKEY

READOVER:
	LD IY, 0BB84H		; TXT CUR OFF
	CALL FWCALL
	LD A, 10
	CALL PRINTCHR

	; Now need to heap alloc a proper dotnet string and copy characters
	; String has 2 bytes for length, followed by characters which are utf-16 so 2 bytes per character

	POP HL		; Ret Address
	POP DE		; EETypePtr
	PUSH HL		; Ret Address

	; Put actual entered string length into HL
	LD H, 0
	LD L, B

	PUSH HL		; Save string length

	PUSH DE
	CALL NewString
	POP HL		; HL = allocated string

	POP BC		; BC = string length

	PUSH HL		; Save allocated string

	LD A, C
	OR A
	JR Z, READEND

	; Skip EEPtr and String Length
	LD DE, 4
	ADD HL, DE

	; Copy characters from input buffer to heap allocated string object
	LD DE, INPUTBUF
COPYCHAR:
	LD A, (DE)
	LD (HL), A		; Character from input buffer goes first
	INC HL
	LD (HL), 0		; Extra byte as dotnet chars as utf-16
	INC HL

	INC DE			; Move to next char in input buffer
	DEC C
	JR NZ, COPYCHAR	; Continue copying till all chars done

READEND:
	POP HL		; Pointer to heap allocated string
	POP DE		; Return address

	PUSH HL		; address of heap allocated string object

	PUSH DE		; Restore return address
	RET

INPUTBUF:	DEFS 240
