#include <xc.inc>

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
bit_select: ds 1h

    psect intentry
intentry: 
    BANKSEL PIR0
    BTFSS PIR0,4	// if IO IT, skip 
    goto NOT_IOC
    
    //IO IT 
    BCF  PIR0, 4     //clear IO IT flag
    
;    BANKSEL IOCBF
;    MOVF    IOCBF,W

    BANKSEL LATC
    MOVLW   0xff
    XORWF   LATC, F
   
    banksel IOCBF
    MOVLW   0xFF       
    XORWF   IOCBF,W    
    ANDWF   IOCBF,F    //clear IOCBF
    
NOT_IOC:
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
    //test 
    banksel PORTA
    movlw 0x00
    movwf PORTA
    //test
    
    /* PORTB init */
    BANKSEL TRISB
    MOVLW   0x0F       //PORTB input
    MOVWF   TRISB
    
    BANKSEL ANSELB
    CLRF    ANSELB     //PORTB digital mode
    
    banksel WPUB
    movlw 0x0f    //weak pull-up mode
    movwf WPUB      
    
    BANKSEL IOCBP
    CLRF    IOCBP
    banksel IOCBN
    movlw 0x0f   //fallingedge detect
    movwf IOCBN
    
    BANKSEL IOCBF
    MOVLW   0xFF       
    XORWF   IOCBF,W    
    ANDWF   IOCBF,F    //clear flag
    
     /* interrupt init */
    BANKSEL INTCON
    MOVLW 0xc1	// 1100 0001 : enable global IT + enable peripheral IT
    MOVWF INTCON

    BANKSEL PIE0
    MOVLW 0x30     // 00110000B enable TIMER0 IT and IO IT
    MOVWF PIE0 
    
;    /* Timer 0 init */
;    banksel T0CON0
;    movlw 0x90	    // 1001 0000 : 16 bit + 1 postscale 
;    movwf T0CON0
;
;    banksel T0CON1
;    movlw 0x50	    // 0101 0000 : 1 prscale
;    movwf T0CON1
;
;    HIGHBYTE equ 0xfe
;    LOWBYTE  equ 0x0c	// preload 65036
;    banksel TMR0H
;    movlw HIGHBYTE
;    movwf TMR0H
;    banksel TMR0L
;    movlw LOWBYTE
;    movwf TMR0L

mainloop:
    
    goto mainloop

end reset_vec
