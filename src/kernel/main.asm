bits 64
%include "limine.inc"

extern serial_init
extern serial_print
extern serial_print_dec
extern serial_print_hex

extern cpu_init
extern cpu_vendor
extern cpu_brand

COM1 equ 0x3F8

section .rodata
    version:              db "0.0.2", ' ', 0
    year:                 dq  2026, 0
    msg:                  db  13, 10, "Welcome in DUO-CORE ", 13, 10, 0

    ; ### CPU
    CPU_Vendor_label:     db 13, 10, "CPU Vendor: ", 0
    CPU_Brand_label:      db 13, 10, "CPU Brand: ", 0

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
    call cpu_init

    lea rsi, [rel msg]
    call serial_print

    lea rsi, [rel version]
    call serial_print

    mov rax, [rel year]
    call serial_print_dec

    lea rsi, [rel CPU_Vendor_label]
    call serial_print
    
    lea rsi, [rel cpu_vendor]
    call serial_print
    
    lea rsi, [rel CPU_Brand_label]
    call serial_print
    
    lea rsi, [rel cpu_brand]
    call serial_print

.halt:
    cli
    hlt
    jmp .halt