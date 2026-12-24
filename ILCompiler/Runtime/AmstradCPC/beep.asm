; Play a tone on channel A, without waiting for its end
BEEP:
	POP BC		; return address

	POP DE		; Duration in 1/100 s
	POP HL

	POP HL		; Tone period
	POP AF

	PUSH BC
	PUSH IX		; Changed by SOUND QUEUE

	; Build the sound block on the stack as it must not be under the ROMs
	PUSH DE				; +7 duration
	LD DE, 0F00H
	PUSH DE				; +5 noise period, +6 volume
	PUSH HL				; +3 tone period
	LD DE, 0
	PUSH DE				; +1 volume envelope, +2 tone envelope
	LD DE, 0100H
	PUSH DE				; +0 channel A (preceded by an unused byte)

BEEP1:
	LD HL, 1
	ADD HL, SP
	LD IY, 0BCAAH		; SOUND QUEUE
	CALL FWCALL
	JR NC, BEEP1		; Queue is full

	LD HL, 10			; Remove the sound block
	ADD HL, SP
	LD SP, HL

	POP IX
	RET
