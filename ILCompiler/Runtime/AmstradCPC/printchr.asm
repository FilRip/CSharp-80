; Display the character in A, line feed moves to the start of the next line
;
; Uses: AF, IY
PRINTCHR:
	CP 10
	JR NZ, CPCPUTC
	LD A, 13
	CALL CPCPUTC
	LD A, 10
CPCPUTC:
	LD IY, 0BB5AH		; TXT OUTPUT
	JP FWCALL
