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
bitselect: ds 1h    // store bit select index : range from 1 - 4
index1: ds 1h	// store segment table index : index = 0 -> no key pressed 
index2: ds 1h	//			       index = 1 -> key 1  pressed
index3: ds 1h
index4: ds 1h
buffer1: ds 1h	// store segment
buffer2: ds 1h
buffer3: ds 1h
buffer4: ds 1h
index_temp: ds 1h
display_temp: ds 1h
keynum: ds 1h
inner_delay: ds 1h
outer_delay: ds 1h
    
    psect intentry
intentry:   // IT service function
    BANKSEL PIR0
    BTFSS PIR0,4	// if IO IT, skip 
    goto Timer_IT

IO_IT:
    BCF  PIR0, 4     //clear IO IT flag
    
if_IOCBF_1:
    btfss IOCBF,0
    goto if_IOCBF_2
    movlw 0x00
    addwf keynum,f
    goto refresh_index1
if_IOCBF_2:
    btfss IOCBF,1
    goto if_IOCBF_2
    movlw 0x01
    addwf keynum,f
    goto refresh_index1
if_IOCBF_4:
    btfss IOCBF,1
    goto if_IOCBF_2
    movlw 0x02
    addwf keynum,f
    goto refresh_index1
if_IOCBF_8:
    btfss IOCBF,1
    goto if_IOCBF_2
    movlw 0x03
    addwf keynum,f
    
refresh_index1:
    movlw keynum
    addwf index1,f
    
    banksel IOCBF
    MOVLW   0xFF       
    XORWF   IOCBF,W    
    ANDWF   IOCBF,F    //clear IOCBF
    
    retfie

Timer_IT:
    BCF  PIR0, 5     //clear Timer flag

    banksel TMR0H
    movlw HIGHBYTE
    movwf TMR0H
    banksel TMR0L
    movlw LOWBYTE
    movwf TMR0L

    INCF bitselect,f
    
    movlw 0x05
    xorwf bitselect,w
    btfss STATUS,2
    goto bitselect_not_5
    movlw 0x01
    movwf bitselect    //bitselect reload 
bitselect_not_5:
    call display

    retfie
    
psect   main,class=CODE,delta=2 ; PIC10/12/16
    
 global _main
_main:

;write code here
    CALL init
    
mainloop:
    /* find segment */
    MOVF index1,w
    call page_protect
    MOVWF buffer1
    
    MOVF index2,w
    call page_protect    
    MOVWF buffer2
    
    MOVF index3,w
    call page_protect
    MOVWF buffer3
    
    MOVF index4,w
    call page_protect
    MOVWF buffer4
    
    /* RB3-RB0 input */
    movlw 0x07
    movwf keynum
    BANKSEL PORTB
    CLRF PORTB
    BANKSEL LATB
    CLRF LATB
    BANKSEL TRISB
    MOVLW 0X0F
    MOVWF TRISB	
    BANKSEL WPUB
    MOVWF WPUB
    BANKSEL IOCBN
    MOVWF IOCBN
    call delay

    /* RB3 output low */
    movlw 0x04
    movwf keynum
    BANKSEL IOCBN
    MOVLW 0x07
    ANDWF IOCBN,f
    BANKSEL WPUB
    ANDWF WPUB,f
    BANKSEL TRISB
    ANDWF TRISB,f
    BANKSEL PORTB
    ANDWF PORTB,f
    call delay

    /* RB2 output low */
    movlw 0x02
    movwf keynum
    BANKSEL IOCBN
    MOVLW 0x0B
    ANDWF IOCBN,f
    BANKSEL WPUB
    ANDWF WPUB,f
    BANKSEL TRISB
    ANDWF TRISB,f
    BANKSEL PORTB
    ANDWF PORTB,f
    call delay

    /* RB1 output low */
    movlw 0x01
    movwf keynum
    BANKSEL IOCBN
    MOVLW 0x0D
    ANDWF IOCBN,f
    BANKSEL WPUB
    ANDWF WPUB,f
    BANKSEL TRISB
    ANDWF TRISB,f
    BANKSEL PORTB
    ANDWF PORTB,f
    call delay
    
    goto mainloop
    
    
display:
    /* forbid bit select */
    BANKSEL PORTA
    MOVLW 0xff
    MOVWF PORTA
    
    /* output the segment according to the bitselect */
    MOVLW 0x01
    XORWF bitselect,w	// if bitselect = 1 , Z = 1
    BTFSS STATUS,2	// if Z = 1 , skip
    goto bitselect_not_1
    MOVF buffer1,w
    goto done
bitselect_not_1:
    MOVLW 0x02
    XORWF bitselect,w	// if bitselect = 2 , Z = 1
    BTFSS STATUS,2	// if Z = 1 , skip
    goto bitselect_not_2
    MOVF buffer2,w
    goto done
bitselect_not_2:
    MOVLW 0x03
    XORWF bitselect,w	// if bitselect = 2 , Z = 1
    BTFSS STATUS,2	// if Z = 1 , skip
    goto bitselect_not_3
    MOVF buffer3,w
    goto done
bitselect_not_3:
    MOVF buffer4,w
done:
    BANKSEL PORTC
    MOVWF PORTC
    
    /* output the bit select */
    MOVF bitselect,w
    MOVWF display_temp
    
    MOVLW LOW bit_select_table
    ADDWF display_temp,f
    MOVLW HIGH bit_select_table
    BTFSC STATUS,0  // if not cross page, skip
    ADDLW 1
    MOVWF PCLATH    
    MOVF display_temp,W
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
    
segment_table:
    MOVWF PCL
    RETLW 0x06	// 1
    RETLW 0x5B	// 2
    RETLW 0x4f	// 3
    RETLW 0x66   ; 4  
    RETLW 0x6D   ; 5  
    RETLW 0x7D   ; 6  
    RETLW 0x07   ; 7  
    RETLW 0x7F   ; 8  
    RETLW 0x6F   ; 9     
    RETLW 0x77	 ; A 0111 0111
    RETLW 0x00	 ; not show    

page_protect:
    MOVWF index_temp
    MOVLW LOW segment_table
    ADDWF index_temp,f
    MOVLW HIGH segment_table
    BTFSC STATUS,0  // if not cross page, skip
    ADDLW 1
    MOVWF PCLATH     
    MOVF index_temp,W
    CALL segment_table  
    return
     
delay:
    incfsz inner_delay,f
    goto delay
    incfsz outer_delay,f
    goto delay
    return
    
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
    
    /* PORTB init */
    BANKSEL PORTB
    CLRF PORTB
    BANKSEL LATB
    CLRF LATB
    BANKSEL ANSELB
    CLRF ANSELB
    BANKSEL TRISB
    MOVLW 0X0F
    MOVWF TRISB	// RB input
    
    /* IOC init */
    BANKSEL WPUB
    MOVWF WPUB
    
    BANKSEL IOCBN
    MOVWF IOCBN
    
    BANKSEL IOCBF
    CLRF IOCBF	    // clear IOC flag   
    
    /* timer0 init */
    banksel T0CON0
    movlw 0x90	    // 1001 0000 : 16 bit + 1 postscale 
    movwf T0CON0
    
    banksel T0CON1
    movlw 0x50	    // 0101 0001 : 1 prscale
    movwf T0CON1
    
    HIGHBYTE equ 0xfe
    LOWBYTE  equ 0x0c	// preload 65036
    banksel TMR0H
    movlw HIGHBYTE
    movwf TMR0H
    banksel TMR0L
    movlw LOWBYTE
    movwf TMR0L
    
    /* interrupt init */
    BANKSEL PIE0
    MOVLW 0X30	    // enable IOC + TMR0 intterrupt  
    MOVWF PIE0
    BANKSEL INTCON
    MOVLW 0xC0	    // enable global IT + peripheral IT
    MOVWF INTCON
    
    /* variebles init */
    MOVLW 0x01
    MOVWF index1
    MOVLW 0X02
    MOVWF index2
    MOVLW 0X03
    MOVWF index3
    MOVLW 0x04
    MOVWF index4
    
    CLRF buffer1
    CLRF buffer2
    CLRF buffer3
    CLRF buffer4
    
    MOVLW 0x01
    MOVWF bitselect
    
    return
    
end reset_vec