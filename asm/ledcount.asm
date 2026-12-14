; RC2040 four-LED latch demo
; Assemble as a CP/M .COM program and run with: LEDCOUNT
;
; Port 30H bits 0-3 drive GPIO2-GPIO5 (GP2-GP5):
;   bit 0 -> GP2, bit 1 -> GP3, bit 2 -> GP4, bit 3 -> GP5
; The counter displays 0 through 15, pausing about one second per value,
; then repeats. The delay is approximate and depends on emulator speed.

        ORG     0100H

START:  XOR     A

COUNT:  OUT     (30H),A         ; show the current four-bit count
        CALL    DELAY
        INC     A
        CP      10H
        JR      NZ,COUNT
        XOR     A               ; wrap from 15 back to 0
        JR      COUNT

; About 3.16 million Z80 T-states with DELAY_PASSES=3. This is roughly
; 0.9 seconds at a nominal 3.64 MHz emulated CPU rate.
DELAY:                          ; increase D to 4 for a longer pause
        LD      D,3
DELAY_D:
        LD      B,0             ; DJNZ with B=0 iterates 256 times
DELAY_B:
        LD      C,0             ; DEC C with C=0 iterates 256 times
DELAY_C:
        DEC     C
        JR      NZ,DELAY_C
        DJNZ    DELAY_B
        DEC     D
        JR      NZ,DELAY_D
        RET

