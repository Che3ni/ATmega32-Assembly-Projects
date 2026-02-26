.include "m32def.inc"

; --- Register Definitions ---
.def temp = r16
.def argument = r17
.def temp_l = r20
.def prev_temp = r21
.def adcl_val = r24
.def adch_val = r25

; --- Interrupt Vector Table ---
.cseg
.org 0x0000
    jmp RESET

; --- Initialization ---
RESET:

    ldi temp, low(ramend)
    out spl, temp
    ldi temp, high(ramend)
    out sph, temp

    ldi r16, 20
powerup_wait:
    rcall delay_long
    dec r16
    brne powerup_wait

    ; 2. port configuration
    sbi ddrb, 3
    ldi temp, 0xff
    out ddrd, temp
    ldi temp, 0x03
    out ddrc, temp

    ; 3. initialize peripherals
    rcall lcd_init
    rcall adc_init
    rcall pwm_init

    ; system ready sequence
    rcall lcd_clear
    
    ; print "system ready"
    ldi argument, 's'
    rcall lcd_char
    ldi argument, 'y'
    rcall lcd_char
    ldi argument, 's'
    rcall lcd_char
    ldi argument, 't'
    rcall lcd_char
    ldi argument, 'e'
    rcall lcd_char
    ldi argument, 'm'
    rcall lcd_char
    ldi argument, ' '
    rcall lcd_char
    ldi argument, 'r'
    rcall lcd_char
    ldi argument, 'e'
    rcall lcd_char
    ldi argument, 'a'
    rcall lcd_char
    ldi argument, 'd'
    rcall lcd_char
    ldi argument, 'y'
    rcall lcd_char

    ; 2 second wait
    ldi temp, 80
startup_wait:
    rcall delay_long
    dec temp
    brne startup_wait

    ; main system start
    ldi prev_temp, 0xff

    ; setup main display
    rcall lcd_clear
    
    ; print "temp: "
    ldi argument, 't'
    rcall lcd_char
    ldi argument, 'e'
    rcall lcd_char
    ldi argument, 'm'
    rcall lcd_char
    ldi argument, 'p'
    rcall lcd_char
    ldi argument, ':'
    rcall lcd_char
    ldi argument, ' '
    rcall lcd_char

    ; print "fan: " on line 2
    ldi argument, 0xc0
    rcall lcd_cmd
    ldi argument, 'f'
    rcall lcd_char
    ldi argument, 'a'
    rcall lcd_char
    ldi argument, 'n'
    rcall lcd_char
    ldi argument, ':'
    rcall lcd_char
    ldi argument, ' '
    rcall lcd_char

; --- main loop ---
main_loop:
    rcall adc_read
    
    ; calculate celsius: (adc / 4)
    lsr adch_val
    ror adcl_val
    lsr adch_val
    ror adcl_val
    mov temp_l, adcl_val

    ; check if display needs update
    cp temp_l, prev_temp
    brne update_display
    rjmp update_pwm

update_display:
    mov prev_temp, temp_l
    
    ; move cursor to line 1, position 6
    ldi argument, 0x86
    rcall lcd_cmd
    
    ; print number
    mov argument, temp_l
    rcall lcd_printnum
    
    ; print " c "
    ldi argument, ' '
    rcall lcd_char
    ldi argument, 'c'
    rcall lcd_char
    ldi argument, ' '
    rcall lcd_char

    ; update fan status
    ldi argument, 0xc5
    rcall lcd_cmd
    
    cpi temp_l, 20
    brlo text_off
    cpi temp_l, 30
    brlo text_low
    cpi temp_l, 40
    brlo text_med
    rjmp text_high

text_off:
    ldi argument, 'o'
    rcall lcd_char
    ldi argument, 'f'
    rcall lcd_char
    ldi argument, 'f'
    rcall lcd_char
    ldi argument, ' '
    rcall lcd_char
    rjmp update_pwm

text_low:
    ldi argument, 'l'
    rcall lcd_char
    ldi argument, 'o'
    rcall lcd_char
    ldi argument, 'w'
    rcall lcd_char
    ldi argument, ' '
    rcall lcd_char
    rjmp update_pwm

text_med:
    ldi argument, 'm'
    rcall lcd_char
    ldi argument, 'i'
    rcall lcd_char
    ldi argument, 'd'
    rcall lcd_char
    ldi argument, ' '
    rcall lcd_char
    rjmp update_pwm

text_high:
    ldi argument, 'h'
    rcall lcd_char
    ldi argument, 'i'
    rcall lcd_char
    ldi argument, 'g'
    rcall lcd_char
    ldi argument, 'h'
    rcall lcd_char
    rjmp update_pwm

update_pwm:
    cpi temp_l, 20
    brlo fan_off
    cpi temp_l, 30
    brlo fan_low
    cpi temp_l, 40
    brlo fan_med
    rjmp fan_high

fan_off:
    ldi temp, 0
    out ocr0, temp
    rjmp end_loop

fan_low:
    ldi temp, 80
    out ocr0, temp
    rjmp end_loop

fan_med:
    ldi temp, 160
    out ocr0, temp
    rjmp end_loop

fan_high:
    ldi temp, 255
    out ocr0, temp
    rjmp end_loop

end_loop:
    rcall delay_long
    rjmp main_loop

; --- subroutines ---

adc_init:
    ldi temp, (1<<refs1) | (1<<refs0) | (1<<mux0)
    out admux, temp
    ldi temp, (1<<aden) | (1<<adps2) | (1<<adps1) | (1<<adps0)
    out adcsra, temp
    ret

adc_read:
    sbi adcsra, adsc
wait_adc:
    sbic adcsra, adsc
    rjmp wait_adc
    in adcl_val, adcl
    in adch_val, adch
    ret

pwm_init:
    ldi temp, (1<<wgm00)|(1<<wgm01)|(1<<com01)|(1<<cs01)|(1<<cs00)
    out tccr0, temp
    ldi temp, 0
    out ocr0, temp
    ret

lcd_init:
    rcall delay_long
    rcall delay_long
    
    ldi argument, 0x38
    rcall lcd_cmd
    rcall delay_long
    
    ldi argument, 0x38
    rcall lcd_cmd
    rcall delay_long
    
    ldi argument, 0x38
    rcall lcd_cmd
    rcall delay_short
    
    ldi argument, 0x0c
    rcall lcd_cmd
    rcall delay_short
    
    ldi argument, 0x01
    rcall lcd_cmd
    rcall delay_long
    rcall delay_long
    
    ldi argument, 0x06
    rcall lcd_cmd
    ret

lcd_cmd:
    cbi portc, 0
    out portd, argument
    rcall lcd_enable
    rcall delay_short
    ret

lcd_char:
    sbi portc, 0
    out portd, argument
    rcall lcd_enable
    rcall delay_short
    ret

lcd_enable:
    sbi portc, 1
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    nop
    cbi portc, 1
    ret

lcd_printnum:
    mov r19, argument
    ldi temp, 0
calctens:
    cpi r19, 10
    brlo printdig
    subi r19, 10
    inc temp
    rjmp calctens
printdig:
    push r19
    mov argument, temp
    subi argument, -48
    rcall lcd_char
    pop argument
    subi argument, -48
    rcall lcd_char
    ret

lcd_clear:
    ldi argument, 0x01
    rcall lcd_cmd
    rcall delay_long
    ret

; delay subroutines
delay_short:
    ldi r21, 255
ds: dec r21
    brne ds
    ret

delay_long:
    ldi r21, 255
    ldi r22, 255
dl: dec r21
    brne dl
    dec r22
    brne dl
    ret