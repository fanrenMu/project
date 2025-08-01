#ifndef BOOTLOADER//配置段

// CONFIG1
#pragma config FEXTOSC = OFF   // External Oscillator mode selection bits (Oscillator not enabled)
#pragma config RSTOSC = HFINT1 // Power-up default value for COSC bits (HFINTOSC (1MHz))
#pragma config CLKOUTEN = OFF  // Clock Out Enable bit (CLKOUT function is disabled; i/o or oscillator function on OSC2)
#pragma config CSWEN = ON      // Clock Switch Enable bit (Writing to NOSC and NDIV is allowed)
#pragma config FCMEN = OFF     // Fail-Safe Clock Monitor Enable bit (FSCM timer disabled)

// CONFIG2
#pragma config MCLRE = ON    // Master Clear Enable bit (MCLR pin is Master Clear function)
#pragma config PWRTE = OFF   // Power-up Timer Enable bit (PWRT disabled)
#pragma config LPBOREN = OFF // Low-Power BOR enable bit (ULPBOR disabled)
#pragma config BOREN = ON    // Brown-out reset enable bits (Brown-out Reset Enabled, SBOREN bit is ignored)
#pragma config BORV = LO     // Brown-out Reset Voltage Selection (Brown-out Reset Voltage (VBOR) set to 1.9V on LF, and 2.45V on F Devices)
#pragma config ZCD = OFF     // Zero-cross detect disable (Zero-cross detect circuit is disabled at POR.)
#pragma config PPS1WAY = OFF // Peripheral Pin Select one-way control (The PPSLOCK bit can be set and cleared repeatedly by software)
#pragma config STVREN = ON   // Stack Overflow/Underflow Reset Enable bit (Stack Overflow or Underflow will cause a reset)

// CONFIG3
#pragma config WDTCPS = WDTCPS_31 // WDT Period Select bits (Divider ratio 1:65536; software control of WDTPS)
#pragma config WDTE = SWDTEN      // WDT operating mode (WDT enabled/disabled by SWDTEN bit in WDTCON0)
#pragma config WDTCWS = WDTCWS_7  // WDT Window Select bits (window always open (100%); software control; keyed access not required)
#pragma config WDTCCS = SC        // WDT input clock selector (Software Control)

// CONFIG4
#pragma config WRT = WRT_upper       // UserNVM self-write protection bits (0x0000 to 0x01FF write protected)
#pragma config SCANE = not_available // Scanner Enable bit (Scanner module is not available for use)
#pragma config LVP = ON              // Low Voltage Programming Enable bit (Low Voltage programming enabled. MCLR/Vpp pin function is MCLR.)

// CONFIG5
#pragma config CP = OFF  // UserNVM Program memory code protection bit (Program Memory code protection enabled)
#pragma config CPD = OFF // DataNVM code protection bit (Data EEPROM code protection disabled)

#endif

#include <xc.h>

#define _XTAL_FREQ 1000000
#define HIGH_BYTE 0xfe
#define LOW_BYTE 0x0c
#define TOUCH_THRESHOLD 1400

#define RB1 0b001001
#define RB2 0b001010
#define RB3 0b001011

unsigned char buffer[4];
unsigned char bitselect;
unsigned char cur_key;
short cur_V;
char touch_key = 11;
char send_data = 0;
char cnt_enable = 0;
int cnt = 0;
char receive_data = 0;
short voltage = 0;

const char seg_table[14] = {
    0x3f,   // 0 
    0x06,	// 1
    0x5B,	// 2
    0x4f,	// 3
    0x66,   // 4  
    0x6D,   //5  
    0x7D,   //6  
    0x07,   //7  
    0x7F,   //8  
    0x6F,   //9     
    0x77,	//A 0111 0111 
    0x00    //none
};
const char seg_table_dot[14] = {
    0xbf,   // 0 
    0x86,	// 1
    0xdB,	// 2
    0xcf,	// 3
    0xe6,   // 4  
    0xeD,   //5  
    0xfD,   //6  
    0x87,   //7  
    0xfF,   //8  
    0x7F,   //9     
    0xf7,	//A 0111 0111 
    0x00    //none
};
const char bit_table[4] = {
    0x0e,
    0x0d,
    0x0b,
    0x07
};
const char check_port[4] = {
    0b001000,
    0b001001,
    0b001010,
    0b001011
};

void Init(void);

void display(void);

void scan_button(void);
char scan_touch_key(void);

void Timer_int_func(void);
void USART_receiving_int_func(void);

short calc_vdd(void);
short ad_go(void);

void eusart_send(char data);
char eusart_receive(void);

void __interrupt() irs_routine(void);


void main(void) {
    Init();
    while(1){
        touch_key = scan_touch_key();
        if(touch_key != 11){
            if(touch_key == 1){
                eusart_send('1');
                buffer[0] = seg_table[11];
                //buffer[1] = seg_table[1];
            }
            if(touch_key == 3) cnt_enable = 1;
            buffer[3] = seg_table[cnt_enable];
            __delay_ms(5);
        }
    }
    return;
}

void __interrupt() irs_routine(void){
    if(PIR0bits.TMR0IF == 1){  //Timer int
        PIR0bits.TMR0IF =0;
        TMR0H = HIGH_BYTE;
        TMR0L = LOW_BYTE;
        Timer_int_func();
    }
    if(PIR0bits.IOCIF == 1){   //IO int
        PIR0bits.IOCIF = 0;
    }
    if(PIR3bits.RCIF == 1){    //USART receiving int
        USART_receiving_int_func();
    }
    return;
}

void Timer_int_func(void){
    bitselect++;
    if(bitselect == 4){
        bitselect = 0;
        if(cnt_enable) cnt++;
    }
    if(cnt == 1500){
        eusart_send('2');
        cnt = 0;
        cnt_enable = 0;
    }
    display();
    return;
}
void USART_receiving_int_func(void){
    receive_data = eusart_receive();
    if(receive_data == '1'){
        buffer[0] = seg_table[1];
        //buffer[1] = seg_table[11];
    }
    if(receive_data == '2'){
        buffer[2] = seg_table[2];
    }
    return;
}

char scan_touch_key(){
    ADPCHbits.ADPCH = RB1; //Input Channel:ANB1
    voltage = ad_go();
    if(voltage < TOUCH_THRESHOLD) return 1;
    
    ADPCHbits.ADPCH = RB2; //Input Channel:ANB2
    voltage = ad_go();
    if(voltage < TOUCH_THRESHOLD) return 2;
    
    ADPCHbits.ADPCH = RB3; //Input Channel:ANB
    voltage = ad_go();
    if(voltage < TOUCH_THRESHOLD) return 3;
    
    return 11;
}
void scan_button(){
    TRISB = 0xff;
    WPUB = 0xff;
    cur_key = 0;
    switch(PORTB & 0x0f){
        case 0xe:cur_key = 7; break;
        case 0xd:cur_key = 8; break;
        case 0xb:cur_key = 9; break;
        case 0x7:cur_key = 10; break;
        case 0xf:
            TRISB &= 0xf7;
            PORTB &= 0xf7;
            switch(PORTB & 0x07){
                case 0x6:cur_key = 4; break;
                case 0x5:cur_key = 5; break;
                case 0x3:cur_key = 6; break;
                case 0x7:
                    TRISB &= 0xfb;
                    PORTB &= 0xfb;
                    switch(PORTB & 0x03){
                        case 0x2: cur_key = 2; break;
                        case 0x1: cur_key = 3; break;
                        case 0x3: 
                            TRISB &= 0xfd;
                            PORTB &= 0xfd;
                            cur_key = (((PORTB & 0x01)==1)? 0:1);
                            break;
                    }
                    break;
            break;
            }
    }

}

short ad_go(){
    short adc_res = (ADRESH << 8) | ADRESL;
    for(int i = 0; i < 16; ++i);   // wait for acqusition time
    ADCON0bits.ADGO = 1;  //ADC go
    while (ADCON0bits.ADGO);
    adc_res = ((ADRESH << 8) | ADRESL);
    return adc_res * (4096/1023); 
}
short calc_vdd(){
    short adc_res = 0;
    
    //ADC config
    ADPCHbits.ADPCH = 0b111111; //channel:FVR
    ADREFbits.ADNREF = 0b0;
    ADREFbits.ADPREF = 0b00;   //voltage refrence:Vdd AVss
    ADCLKbits.ADCCS = 0b000000; //ADC clock:fosc/2
    FVRCONbits.FVREN = 0b1;
    FVRCONbits.ADFVR = 0b11;    //FVR:enable buffer gain = 4.096
   
    ADCON0bits.ADON = 0b1;  //ADC is enabled
    ADCON0bits.ADCONT = 0b0; //ADGO is cleared upon completion of each conversion trigger
    ADCON0bits.ADCS = 0b0; //Clock supplied by FOSC, divided according to ADCLK register
    ADCON0bits.ADFRM0 = 0b1; //ADRES and ADPREV data are right-justified
    
    //AD Go
    ADCON0bits.ADGO = 0b1;
    while(ADCON0bits.ADGO);
    
    adc_res = (ADRESH << 8) | ADRESL;
    return 4096 / adc_res * 1023 ;

}

void display(){
    LATA = 0xff;
    LATC = buffer[bitselect];
    LATA = bit_table[bitselect];
    return;
}

void Init(void){  
    //IO_Init
    PORTA = 0;
    TRISA = 0;
    LATA = 0x00;
    ANSELA = 0;    //PORTA 位选 输出

    PORTC = 0x00;
    TRISC = 0x00;
    LATC = 0x00;
    ANSELC = 0x00; //PORC 段选 输出

    PORTB = 0x00;
    LATB = 0x00;
    ANSELB = 0x00;
    TRISB = 0xff;  //PORTB 全输入 
    
    //int_init
    INTCON = 0xc0;  //enable global IT + peripheral IT
    PIE0bits.TMR0IE = 1;    //enable TMR0 interrupt
    PIE3bits.RCIE = 1;      //Enable USART receive interrupt
    PIR0 = 0x00;

    //ADC_init
    TRISB = 0xff;
    ANSELB= 0xff;     //RB全输入 模拟
    ADREFbits.ADNREF = 0b0;
    ADREFbits.ADPREF = 0b11;   //voltage refrence:Vdd AVss
    ADCLKbits.ADCCS = 0b000001; //ADC clock:fosc/2
    ADCON1bits.ADPPOL = 0;      // Chold to Vdd , external to Vss
    FVRCONbits.FVREN = 0b1; // 
    FVRCONbits.ADFVR = 0b11; // = ADC FVR Buffer Gain is 4x, (4.096V)(2)
    FVRCONbits.FVRRDY = 0b1;
    ADCON0bits.ADCONT = 0b0; //ADGO is cleared upon completion of each conversion trigger
    ADCON0bits.ADCS = 0b0; //Clock supplied by FOSC, divided according to ADCLK register
    ADCON0bits.ADFRM0 = 0b1; //ADRES and ADPREV data are right-justified
    
    ADCON1 = 0b00000000; // default ADPPOL, no ADDSEN
    ADCON2 = 0b00000000; // legacy mode
    ADCON3 = 0b00000000; // default, no interrupt
    
    ADCAPbits.ADCAP = 0b00101;      // 5pF sample capacitor
    ADPREbits.ADPRE = 0b00010000;   // precharge time  = 32 Fosc = 128 adc clock
    ADACQbits.ADACQ = 0b00010000;   // acqusition time = 32 Fosc = 128 adc clock
    
    for(int i = 0; i < 16; ++i);   // wait for acqusition time
    ADCON0bits.ADON = 1;            // enable ADC    
    
    //EUSART init
    TRISBbits.TRISB6 = 0;
    TRISBbits.TRISB7 = 1;
    ANSELBbits.ANSB7 = 0;  //RB6:send RB7:receive
    
    RB6PPS = 0x10; // RB6 -> TX/CK
    RXPPS = 0x0f; // RX -> RB7 
    
    SPBRGH = 0;
    SPBRGL = 25;             // baud rate 9600
    TX1STAbits.BRGH = 1;     // high speed mode
    BAUD1CONbits.BRG16 = 1;  // 1 = 16-bit Baud Rate Generator is used
    TX1STAbits.SYNC = 0;     // Asynchronous Transmissions
    RC1STAbits.SPEN = 1;     // Serial port enabled
    TX1STAbits.TXEN = 1;     // send enabled
    RC1STAbits.CREN = 1;     // receive enable
    
    //Timer_init
    T0CON0 = 0x90;
    T0CON1 = 0x50; //16bit 1postscale 1prescale
    TMR0H = HIGH_BYTE;  //preload 65036
    TMR0L = LOW_BYTE;
    
    //variebles init
    bitselect = 0;
    cur_key = 0;
    buffer[0] = 0x00;
    buffer[1] = 0x00;
    buffer[2] = 0x00;
    buffer[3] = 0x00;
    return ;
}

void eusart_send(char data){
    // wait transmit complete
    while (!TX1STAbits.TRMT);
    // write data
    TXREG = data;
}
char eusart_receive(void){
    return RC1REGbits.RC1REG;
}

