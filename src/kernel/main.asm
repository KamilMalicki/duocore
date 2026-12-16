bits 64
%include "limine.inc"

extern serial_init
extern serial_print
extern serial_print_dec
extern serial_print_hex

COM1 equ 0x3F8

section .rodata
    serial_enter:   db  13, 10, 0 
    version:        db "0.0.2", ' ', 0
    year:           dq  2026, 0
    msg:            db "Welcome in DUO-CORE ", 13, 10, 0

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

    mov rax, [rel year]
    call serial_print_dec

    lea rsi, [rel serial_enter]
    call serial_print

    mov rax, 0xDEADBEEF
    call serial_print_hex

.halt:
    cli
    hlt
    jmp .halt