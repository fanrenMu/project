#include <xc.inc>

# define LONG_PRESS_THRESHOLD 125  
# define DOUBLE_PRESS_THRESHOLD 250
    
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
cur_key: ds 1h

    psect  udata
i: ds 1h
j: ds 1h
index: ds 1h    

    
    psect intentry
intentry:   // IT service function
    BANKSEL PIR0
    BTFSS PIR0,4	// if Timer IT, not skip 
    goto Timer_IT

Timer_IT:
    BCF  PIR0, 5     //clear Timer flag

    banksel TMR0H
    movlw HIGHBYTE
    movwf TMR0H
    banksel TMR0L
    movlw LOWBYTE
    movwf TMR0L
    
    call detect_press
    call XiaoDou
    
    ;test
    movlw 0x00
    xorwf cur_key,w
    btfss STATUS,2  // if curkey = 0 , Z = 1 , skip
    goto cur_key_not_0
    movlw 0x0b
    movwf index1
    goto test_over
    cur_key_not_0:
    movlw 0xff
    xorwf cur_key,w
    btfss STATUS,2  // if curkey = 255 , Z = 1 , skip
    goto cur_key_others
    movlw 0x0b
    movwf index1
    goto test_over
    cur_key_others:
    movf cur_key,w
    movwf index1
    test_over:
    ;test
    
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
    
    goto mainloop
    
    
detect_press:
    BANKSEL TRISB
    MOVLW 0XFF
    MOVWF TRISB	// RB input    
    BANKSEL WPUB
    MOVWF WPUB    
    clrf cur_key
    banksel i
    bsf i,0
    banksel index
    clrf index
    
i_equ_16:
    banksel i
    btfss i,4	// if i = 16 , skip
    call detect_7to10
    movlw 0x00
    xorwf cur_key,w
    btfss STATUS,2  // if curkey = 0 , Z = 1 , skip
    goto detect_over
    goto detect_1to6
    
    
detect_over:
    return
    
detect_1to6:
    
    return
    
detect_7to10:
    banksel i
    rlf i,W
    banksel PORTB
    andwf PORTB,W
    btfss STATUS,2
    goto PORTBi_1
    goto i_index_refresh
    
    PORTBi_1:
    banksel cur_key   
    movf    cur_key, F 
    btfss   STATUS, 2
    goto    cur_key_NotZero   
    banksel index
    movlw 0x07
    addwf index,W
    movwf cur_key
    goto i_index_refresh
cur_key_NotZero:
    movlw 0xff
    movwf cur_key
    goto detect_over
i_index_refresh:
    banksel i
    rlf i,1
    banksel index
    incf index,F
    return
    
XiaoDou:
    return
    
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
    goto get_segment_done
bitselect_not_1:
    MOVLW 0x02
    XORWF bitselect,w	// if bitselect = 2 , Z = 1
    BTFSS STATUS,2	// if Z = 1 , skip
    goto bitselect_not_2
    MOVF buffer2,w
    goto get_segment_done
bitselect_not_2:
    MOVLW 0x03
    XORWF bitselect,w	// if bitselect = 2 , Z = 1
    BTFSS STATUS,2	// if Z = 1 , skip
    goto bitselect_not_3
    MOVF buffer3,w
    goto get_segment_done
bitselect_not_3:
    MOVF buffer4,w

get_segment_done:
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
    RETLW 0x6d	 ; S  0110 1101
    RETLW 0x5e	 ; d  0101 1110
    RETLW 0x38	 ; L  0011 1000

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
    MOVLW 0XFF
    MOVWF TRISB	// RB input
    
    BANKSEL WPUB
    MOVWF WPUB
    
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
    MOVLW 0X20	    // enable  TMR0 intterrupt  
    MOVWF PIE0
    BANKSEL INTCON
    MOVLW 0xC0	    // enable global IT + peripheral IT
    MOVWF INTCON
    
    /* variebles init */
    MOVLW 0x0B
    MOVWF index1
    MOVWF index2
    MOVWF index3
    MOVWF index4
    
    CLRF buffer1
    CLRF buffer2
    CLRF buffer3
    CLRF buffer4
    
    MOVLW 0x01
    MOVWF bitselect
    
   
    
    return
    
end reset_vec