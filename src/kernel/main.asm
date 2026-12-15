bits 64
%include "src/kernel/limine.inc"

COM1 equ 0x3F8

section .rodata
    version: db "0.0.1", 13, 10, 0
    msg:     db "Welcome in DUO-CORE ", 0

section .bss
align 16
stack_bottom: resb 16384
stack_top:

section .text
global _start

_start:
    mov rsp, stack_top
    xor rbp, rbp

    call serial_init
    lea rsi, [rel msg]
    call serial_print
    lea rsi, [rel version]
    call serial_print

.halt:
    cli
    hlt
    jmp .halt

serial_init:
    mov dx, COM1 + 1
    xor al, al
    out dx, al          ; Wyłącz przerwania

    mov dx, COM1 + 3
    mov al, 0x80
    out dx, al          ; Włącz DLAB (ustawianie prędkości)

    mov dx, COM1
    mov al, 0x03
    out dx, al          ; Dzielnik młodszy bajt (38400 baud)

    mov dx, COM1 + 1
    xor al, al
    out dx, al          ; Dzielnik starszy bajt

    mov dx, COM1 + 3
    mov al, 0x03
    out dx, al          ; 8 bitów, brak parzystości, 1 bit stopu (8N1)

    mov dx, COM1 + 2
    mov al, 0xC7
    out dx, al          ; Włącz FIFO
    ret

serial_print:
    lodsb
    test al, al
    jz .end
    mov ah, al
.wait:
    mov dx, COM1 + 5
    in al, dx
    test al, 0x20
    jz .wait
    mov al, ah
    mov dx, COM1
    out dx, al
    jmp serial_print
.end:
    ret