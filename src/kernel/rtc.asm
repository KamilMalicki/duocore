bits 64

extern serial_print
extern serial_print_dec

global rtc_init
global rtc_year
global rtc_month
global rtc_day
global rtc_hour
global rtc_minute
global rtc_second

section .bss
    rtc_year:   resw 1
    rtc_month:  resb 1
    rtc_day:    resb 1
    rtc_hour:   resb 1
    rtc_minute: resb 1
    rtc_second: resb 1

section .rodata
    str_rtc:    db "RTC: ", 0
    str_dash:   db "-", 0
    str_space:  db " ", 0
    str_colon:  db ":", 0
    str_zero:   db "0", 0
    str_nl:     db 13, 10, 0

section .text

; Wejście: al = numer rejestru CMOS
; Wyjście: al = odczytana wartość
rtc_read_reg:
    out 0x70, al
    in al, 0x71
    ret

; Wejście: al = wartość BCD
; Wyjście: al = wartość binarna
bcd_to_bin:
    mov ah, al
    and al, 0x0F        ; jednostki
    shr ah, 4           ; dziesiątki
    mov cl, ah
    shl ah, 3           ; dziesiątki * 8
    shl cl, 1           ; dziesiątki * 2
    add ah, cl          ; dziesiątki * 10
    add al, ah          ; wynik
    ret

; Pomocnicza: wypisuje liczbę 0..99 z zerem wiodącym (np. "05")
print_two_digits:
    push rax
    cmp rax, 10
    jae .no_zero
    push rax
    lea rsi, [rel str_zero]
    call serial_print
    pop rax
.no_zero:
    call serial_print_dec
    pop rax
    ret

rtc_init:
    push rax
    push rbx
    push rcx
    push rsi

    ; Czekaj aż skończy się aktualizacja RTC (bit 7 w rejestrze 0x0A)
.wait_update:
    mov al, 0x0A
    call rtc_read_reg
    test al, 0x80
    jnz .wait_update

    ; Sprawdź tryb (bit 2 w rejestrze 0x0B: 1 = binarny, 0 = BCD)
    mov al, 0x0B
    call rtc_read_reg
    mov bl, al          ; bl = status B

    ; Odczytaj czas i datę
    mov al, 0x00
    call rtc_read_reg
    test bl, 0x04
    jnz .sec_ok
    call bcd_to_bin
.sec_ok:
    mov [rel rtc_second], al

    mov al, 0x02
    call rtc_read_reg
    test bl, 0x04
    jnz .min_ok
    call bcd_to_bin
.min_ok:
    mov [rel rtc_minute], al

    mov al, 0x04
    call rtc_read_reg
    and al, 0x7F        ; wyczyść bit PM (jeśli tryb 12h)
    test bl, 0x04
    jnz .hour_ok
    call bcd_to_bin
.hour_ok:
    mov [rel rtc_hour], al

    mov al, 0x07
    call rtc_read_reg
    test bl, 0x04
    jnz .day_ok
    call bcd_to_bin
.day_ok:
    mov [rel rtc_day], al

    mov al, 0x08
    call rtc_read_reg
    test bl, 0x04
    jnz .month_ok
    call bcd_to_bin
.month_ok:
    mov [rel rtc_month], al

    mov al, 0x09
    call rtc_read_reg
    test bl, 0x04
    jnz .year_ok
    call bcd_to_bin
.year_ok:
    movzx ax, al
    add ax, 2000        ; np. 26 -> 2026
    mov [rel rtc_year], ax

    ; --- Wypisanie na COM1: "RTC: YYYY-MM-DD HH:MM:SS" ---
    lea rsi, [rel str_rtc]
    call serial_print

    movzx rax, word [rel rtc_year]
    call serial_print_dec
    lea rsi, [rel str_dash]
    call serial_print

    movzx rax, byte [rel rtc_month]
    call print_two_digits
    lea rsi, [rel str_dash]
    call serial_print

    movzx rax, byte [rel rtc_day]
    call print_two_digits
    lea rsi, [rel str_space]
    call serial_print

    movzx rax, byte [rel rtc_hour]
    call print_two_digits
    lea rsi, [rel str_colon]
    call serial_print

    movzx rax, byte [rel rtc_minute]
    call print_two_digits
    lea rsi, [rel str_colon]
    call serial_print

    movzx rax, byte [rel rtc_second]
    call print_two_digits

    lea rsi, [rel str_nl]
    call serial_print

    pop rsi
    pop rcx
    pop rbx
    pop rax
    ret