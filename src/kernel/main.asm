bits 64

COM1 equ 0x3F8

section .limine_requests_start
limine_requests_start: dq 0xf6b8f4b39de7d1ae, 0xfab91a6940fcb9cf, 0x785c6ed015d3e316, 0x181e920a7852b9d9

section .limine_requests
limine_base_revision: dq 0xf9562b2d5c95a6c8, 0x6a7b384944536bdc, 2

section .limine_requests_end
limine_requests_end: dq 0xadc0e0531bb10d03, 0x9572709f31764c62

section .rodata
    version: db "0.0.1", 13, 10, 0
    msg:     db "Welcome in DUO-CORE ", 0

section .bss
align 16
stack_bottom:
    resb 16384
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