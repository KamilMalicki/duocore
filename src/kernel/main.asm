bits 64
%include "limine.inc"

extern serial_init
extern serial_print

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