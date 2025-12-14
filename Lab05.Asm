; In_port = 300h
; Out_port_dac = 302h
; Out_port_lamps = 301h
        ;final int warn_above = 32850;
        ;final int crit_above = 32883;
        ;final int warn_below = 32686;
        ;inal int crit_below = 32653;
; bit_lamp_warn_above = 1000b
; bit_lamp_warn_below = 0100b
; bit_lamp_crit_above = 0010b
; bit_lamp_crit_below = 0001b

.686
include /masm32/include/io.asm

.data
bit_lamp_warn_above db 00001000b
bit_lamp_warn_below db 00000100b
bit_lamp_crit_above db 00000010b
bit_lamp_crit_below db 00000001b
warn_above dw 32850
crit_above dw 32883
warn_below dw 32686
crit_below dw 32653
In_port dw 300h
Out_port_dac dw 302h
Out_port_lamps dw 301h
alarm_max_code db 55

ALARM_SECONDS db 0
ALARM_CODE db 0
ALARM_STEPS db 0

ALARM_45SEC db 180
ALARM_50SEC db 200

.code
start:
xor eax, eax
xor edx, edx

round_robin: ; while true
    mov dx, Out_port_dac                  ; 12
    mov al, 10000000b                     ; 4
    out dx, al ; ADC ST=1                 ; 12
    test1:
    mov dx, In_port                       ; 12
    in ax, dx ; ADC -> 300h               ; 12
    test ah, 10000000b ; N16 bit          ; 4
    jz test1                              ; 16
        if_ready: ; if N16 == 1
        mov cx, ax                        ; 12
        mov al, 0                         ; 4
        out dx, al ; ADC ST=0             ; 4
        mov ax, cx                        ; 12
        and ah, 01111111b ; erase N16     ; 4
        cmp ax, crit_above                ; 13
            jae lamp_crit_above           ; 4 / 16
        cmp ax, crit_below                ; 13
            jbe lamp_crit_below           ; 4 / 16
        mov ALARM_SECONDS, 0
        mov ALARM_CODE, 0
        mov ALARM_STEPS, 0
        cmp ax, warn_above
            jae lamp_warn_above
        cmp ax, warn_below
            jbe lamp_warn_below
        jmp disable_lamps
    jmp round_robin

disable_lamps:
    mov dx, Out_port_lamps
    xor al, al
    out dx, al
    jmp round_robin

lamp_warn_above: ; +2A
    xor al, al
    mov dx, Out_port_lamps
    or al, bit_lamp_warn_above
    out dx, al
    jmp round_robin

lamp_warn_below: ; -2A
    xor al, al
    mov dx, Out_port_lamps
    or al, bit_lamp_warn_below
    out dx, al
    jmp round_robin

lamp_crit_above: ; > +2A
    xor al, al                            ; 3
    mov dx, Out_port_lamps                ; 12
    or al, bit_lamp_crit_above            ; 13
    out dx, al                            ; 12
    jmp alarm_adc_out                     ; 15

lamp_crit_below: ; < -2A
    xor al, al                            ; 3
    mov dx, Out_port_lamps                ; 12
    or al, bit_lamp_crit_below            ; 13
    out dx, al                            ; 12
    jmp alarm_adc_out                     ; 15

alarm_adc_out:
    mov dx, Out_port_dac                  ; 12
    inc ALARM_STEPS                       ; 15
    mov cl, ALARM_STEPS                   ; 8
    cmp cl, ALARM_45SEC                   ; 10
    jbe continue                          ; 4 / 16
    mov al, 01000000b   ; DAC CS          ; 4
    out dx, al       ; CODE DAC           ; 12
    mov cl, ALARM_STEPS                   ; 8
    cmp cl, ALARM_50SEC                   ; 10
    jbe alarm_adc_out                     ; 15
    mov ALARM_SECONDS, 0                  ; 4 
    mov ALARM_CODE, 0                     ; 4
    mov ALARM_STEPS, 0                    ; 4
    
    continue:
    mov cl, ALARM_CODE                    ; 8
    cmp cl, alarm_max_code                ; 10
    jae skip_inc ; if >= 55               ; 4 / 16
    
    cmp ALARM_STEPS, 26                   ; 10
    ja inc1                               ; 4 / 16
        inc2: ; <= 22 -> +2
        inc ALARM_CODE                    ; 15
        inc1: ; > 22 -> +1
        inc ALARM_CODE                    ; 15
    skip_inc:
    
    mov al, ALARM_CODE                    ; 8
    or al, 01000000b   ; DAC CS           ; 4
    out dx, al ; DAC CODE                 ; 12
    call DELAY250                         ; 36
    jmp round_robin                       ; 15
    
        DELAY250 proc
            mov bx, 1000 ;=4
        outer_loop:
                mov dx, 21529 ;=4
                inner_loop:
                nop ;=3
                nop ;=3
                nop ;=3
                nop ;=3
                dec dx ;=2
                jnz inner_loop ;=15
        dec bx ;=2
        jnz outer_loop ;=15
        
        mov bx, 31879 ;=4
            addl:
            nop ;=3
            dec bx ;=2
            jnz addl ;=15
        nop ;=3
        nop ;=3
        nop ;=3
        
        nop ;=3
        nop ;=3
        nop ;=3
        nop ;=3
        nop ;=3
        nop ;=3
        nop ;=3
        nop ;=3
        nop ;=3
        nop ;=3
        nop ;=3
        nop ;=3    
            
        ret ;=20
        DELAY250 endp
endL:
inkey
exit
end start