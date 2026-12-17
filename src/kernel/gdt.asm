bits 64

extern serial_print
global gdt_init

section .rodata
    str_gdt_ok: db "GDT: loaded (Ring 0 + Ring 3 selectors ready)", 13, 10, 0

section .data
    align 16
gdt_start:
    ; 0x00: Null Descriptor
    dq 0x0000000000000000

    ; 0x08: Kernel Code (Ring 0, 64-bit, Accessed=1 -> 0x9B)
    dq 0x00AF9B000000FFFF

    ; 0x10: Kernel Data (Ring 0, Accessed=1 -> 0x93)
    dq 0x00CF93000000FFFF

    ; 0x18: User Data (Ring 3, Accessed=1 -> 0xF3)
    dq 0x00CFF3000000FFFF

    ; 0x20: User Code (Ring 3, 64-bit, Accessed=1 -> 0xFB)
    dq 0x00AFFB000000FFFF
gdt_end:

    align 16
gdt_pointer:
    dw gdt_end - gdt_start - 1      ; Limit
    dq 0                            ; Base (wpisane w runtime)

section .text

gdt_init:
    push rax
    push rsi

    lea rax, [rel gdt_start]
    mov [rel gdt_pointer + 2], rax

    lgdt [rel gdt_pointer]

    push 0x08
    lea rax, [rel .reload_cs]
    push rax
    retfq

.reload_cs:
    mov ax, 0x10
    mov ds, ax
    mov es, ax
    mov fs, ax
    mov gs, ax
    mov ss, ax

    lea rsi, [rel str_gdt_ok]
    call serial_print

    pop rsi
    pop rax
    ret