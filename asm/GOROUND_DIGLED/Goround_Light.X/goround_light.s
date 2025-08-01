#include <xc.inc>

# define ROLL_CNT_RESET_VALUE 499    // 1Hz
# define ROLL_NUM 0x02                   // roll play num = ROLLNUM + 4

    psect   init, class=CODE, delta=2
    psect   end_init, class=CODE, delta=2
    psect   powerup, class=CODE, delta=2
    psect   cinit,class=CODE,delta=2
    psect   functab,class=ENTRY,delta=2
    psect   idloc,class=IDLOC,delta=2,noexec
    psect   eeprom_data,class=EEDATA,delta=2,space=3,noexec
    psect   intentry, class=CODE, delta=2
    psect   reset_vec, class=CODE, delta=2

    global _main, reset_vec, start_initialization

psect config, class=CONFIG, delta=2
    dw	0xDFEC
    dw	0xF7FF
    dw	0xFFBF
    dw	0xEFFE
    dw	0xFFFF

    psect	reset_vec
reset_vec:
    ljmp	_main

    psect cinit
start_initialization:

    psect	CommonVar, class=COMMON, space=1, delta=1
charcase: ds 1h
bit_select: ds 1h
offset: ds 1h
cnt_L: ds 1h
cnt_H: ds 1h

    psect intentry
intentry:   // Timer 0 IT : 500 Hz
    BANKSEL PIR0
    BTFSS PIR0,5	// if timer0 IT, skip
    goto NOT_TMR0

    BCF PIR0,5		// clear interrupt flag
    banksel TMR0H
    movlw HIGHBYTE
    movwf TMR0H
    banksel TMR0L
    movlw LOWBYTE
    movwf TMR0L

    /* bit_select decrement */
    BANKSEL bit_select
    DECF bit_select,f

    MOVF bit_select,W
    XORLW 0xff
    BTFSS STATUS,2	// if bit_select < 0, skip
    goto skip_bit_select_reset

    BANKSEL bit_select
    MOVLW 0x3
    MOVWF bit_select	// reset bit_select

skip_bit_select_reset:
    CALL REFRESH

    /* roll cnt increment */
    BANKSEL cnt_L
    MOVF cnt_L,w
    ADDLW 0x01
    MOVWF cnt_L
    BTFSS STATUS,0  // if cnt_L 0xff -> 0x00, skip
    goto check_equ_max
    BANKSEL cnt_H
    INCF cnt_H,f

check_equ_max:
    BANKSEL cnt_L
    MOVF cnt_L,w
    XORLW CNT_L_MAX
    BTFSS STATUS,2  // if cnt_L = CNT_L_MAX, skip
    goto skip_cnt_reset

    BANKSEL cnt_H
    MOVF cnt_H,w
    XORLW CNT_H_MAX
    BTFSS STATUS,2  // if cnt_H = CNT_H_MAX, skip
    goto skip_cnt_reset

    BANKSEL cnt_L
    CLRF cnt_L
    BANKSEL cnt_H
    CLRF cnt_H	    // reset cnt
    CALL ROLL

skip_cnt_reset:    

    retfie

NOT_TMR0:
    retfie

psect   main,class=CODE,delta=2 ; PIC10/12/16

 global _main
_main:

;write code here
init:
    /* PORTC init */
    BANKSEL PORTC
    CLRF PORTC
    BANKSEL LATC
    CLRF LATC
    BANKSEL ANSELC
    CLRF ANSELC

    BANKSEL TRISC
    MOVLW 0x00	// RC output
    MOVWF TRISC

    /* PORTA init */
    BANKSEL PORTA   
    CLRF PORTA
    BANKSEL LATA
    CLRF LATA
    BANKSEL ANSELA
    CLRF ANSELA

    BANKSEL TRISA   
    MOVLW 0x00	// RA output
    MOVWF TRISA	

    /* interrupt init */
    BANKSEL INTCON
    MOVLW 0xC1	    // 1100 0001 : enable global IT + enable peripheral IT
    MOVWF INTCON

    BANKSEL PIE0
    MOVLW 0x20	    // 0010 0000 : enable TIMER0 IT
    MOVWF PIE0 

    /* Timer 0 init */
    banksel T0CON0
    movlw 0x90	    // 1001 0000 : 16 bit + 1 postscale 
    movwf T0CON0

    banksel T0CON1
    movlw 0x50	    // 0101 0000 : 1 prscale
    movwf T0CON1

    HIGHBYTE equ 0xfe
    LOWBYTE  equ 0x0c	// preload 65036
    banksel TMR0H
    movlw HIGHBYTE
    movwf TMR0H
    banksel TMR0L
    movlw LOWBYTE
    movwf TMR0L

    /* variables init */
    BANKSEL bit_select
    MOVLW 0x04
    MOVWF bit_select

    BANKSEL offset
    CLRF offset

    CNT_L_MAX equ LOW(ROLL_CNT_RESET_VALUE)
    CNT_H_MAX equ HIGH(ROLL_CNT_RESET_VALUE)
    BANKSEL cnt_L
    CLRF cnt_L
    BANKSEL cnt_H
    CLRF cnt_H

    BANKSEL charcase
    MOVLW 0x00
    MOVWF charcase

mainloop:
    goto mainloop

REFRESH:    // nixie display refresh 1 bit    
    /* forbid bit select */
    BANKSEL PORTA
    MOVLW 0xff
    MOVWF PORTA

    /* segment code */
    BANKSEL bit_select
    MOVF bit_select,w
    BANKSEL charcase
    ADDWF charcase,W

mod10_loop:
    MOVWF offset
    SUBLW 9	    // W=9-w
    BTFSC STATUS,0  // skip if >= 9
    goto mod10_done
    MOVF offset,W
    ADDLW -10
    goto mod10_loop
mod10_done:

    BANKSEL offset
    INCF offset,f

    MOVLW LOW segment_select_table
    ADDWF offset,f
    MOVLW HIGH segment_select_table
    BTFSC STATUS,0
    ADDLW 1
    MOVWF PCLATH
    BANKSEL offset
    MOVF offset,W
    CALL segment_select_table

    BANKSEL PORTC
    MOVWF PORTC

    /* bit select */
    BANKSEL bit_select
    MOVLW 0x01
    ADDWF bit_select,w	
    BANKSEL offset
    MOVWF offset    // bit_select:0,1,2,3 -> offset:1,2,3,4

    MOVLW LOW bit_select_table
    ADDWF offset,f
    MOVLW HIGH bit_select_table
    BTFSC STATUS,0  // if not cross page, skip
    ADDLW 1
    MOVWF PCLATH    
    BANKSEL offset
    MOVF offset,W
    CALL bit_select_table

    BANKSEL PORTA
    MOVWF PORTA

    return

bit_select_table:  
    MOVWF PCL
    RETLW 0xFE	// RA0
    RETLW 0xFD	// RA1
    RETLW 0xFB	// RA2
    RETLW 0xF7	// RA3

segment_select_table:
    MOVWF PCL
    RETLW 0x3f	// 0
    RETLW 0x06	// 1
    RETLW 0x5B	// 2
    RETLW 0x4f	// 3
    RETLW 0x66   ; 4  
    RETLW 0x6D   ; 5  
    RETLW 0x7D   ; 6  
    RETLW 0x07   ; 7  
    RETLW 0x7F   ; 8  
    RETLW 0x6F   ; 9  

ROLL:
    BANKSEL charcase
    INCF charcase,f 
    MOVF charcase,w
    XORLW ROLL_NUM
    BTFSS STATUS,2  // if charcase = 10, clear
    return
    CLRF charcase
    return

end reset_vec
