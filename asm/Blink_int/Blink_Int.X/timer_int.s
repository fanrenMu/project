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
charcase: ds 1h

    psect intentry
intentry:   //中断服务程序ISR
    BANKSEL PIR0
    BTFSS   PIR0, 5  //中断来自定时器时执行处理程序
    goto not_int  //中断来自其他来源时返回主程序
    
    BCF     PIR0, 5 //清除中断标志位
    
    BANKSEL LATC
    MOVLW   0xff
    XORWF   LATC, F      ; 翻转RC所有输出端状态    
 
    banksel TMR0H
    movlw HIGHBYTE
    movwf TMR0H
    banksel TMR0L
    movlw LOWBYTE
    movwf TMR0L
not_int:
    retfie
    
psect   main,class=CODE,delta=2 ; PIC10/12/16
    
 global _main
_main:
;write code here
//初始化
    BANKSEL PORTC 
    CLRF PORTC 
    BANKSEL LATC 
    CLRF LATC 
    BANKSEL ANSELC 
    CLRF ANSELC   
    
//IO初始化
    BANKSEL TRISC 
    MOVLW 0x00
    MOVWF TRISC 
    BANKSEL LATC
    MOVLW 0x00
    MOVWF LATC    
    
//中断初始化
    banksel INTCON
    bcf INTCON , 7
    banksel PIR0
    bcf PIR0 , 5      //确保中断禁用并清除TMR0中断标志
    
    banksel INTCON
    movlw 11000001  //使能外设、全局中断 上升沿触发
    movwf INTCON
    banksel PIE0
    movlw 00100000 //使能Timer0中断
    movwf PIE0
    
//定时器配置初始化
    BANKSEL T0CON0
    MOVLW 0x90        
    MOVWF T0CON0
    
    BANKSEL T0CON1
    MOVLW 0x51        
    MOVWF T0CON1
    
    //COMPENSATE equ note1-note2
    HIGHBYTE equ 0x0b   //0000 1011
    LOWBYTE  equ 0xdc   //1101 1100
 
    banksel TMR0H
    movlw HIGHBYTE
    movwf TMR0H
    banksel TMR0L  
    movlw LOWBYTE
    movwf TMR0L

//主循环
mainloop:
    GOTO    mainloop     ; 空循环   
end reset_vec
