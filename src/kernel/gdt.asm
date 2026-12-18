bits 64

extern serial_print
extern stack_top

global gdt_init
global tss_init
global tss_set_rsp0

section .rodata
    str_gdt_ok: db "GDT: loaded (Ring 0 + Ring 3 selectors ready)", 13, 10, 0
    str_tss_ok: db "TSS: loaded (selector 0x28, RSP0 ready)", 13, 10, 0

section .data
    align 16
gdt_start:
    ; 0x00: Null Descriptor
    dq 0x0000000000000000

    ; 0x08: Kernel Code (Ring 0, 64-bit, Accessed=1)
    dq 0x00AF9B000000FFFF

    ; 0x10: Kernel Data (Ring 0, Accessed=1)
    dq 0x00CF93000000FFFF

    ; 0x18: User Data (Ring 3, Accessed=1)
    dq 0x00CFF3000000FFFF

    ; 0x20: User Code (Ring 3, 64-bit, Accessed=1)
    dq 0x00AFFB000000FFFF

    ; 0x28..0x37: TSS Descriptor (16 bajtów w 64-bit!) — wypełniamy w tss_init
gdt_tss_desc:
    dq 0x0000000000000000
    dq 0x0000000000000000
gdt_end:

    align 16
gdt_pointer:
    dw gdt_end - gdt_start - 1
    dq 0

    align 16
tss64:
    times 104 db 0              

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

tss_set_rsp0:
    mov [rel tss64 + 4], rdi
    ret

tss_init:
    push rax
    push rbx
    push rcx
    push rsi

    lea rax, [rel stack_top]
    mov [rel tss64 + 4], rax
    mov word [rel tss64 + 102], 104

    lea rax, [rel tss64]      
    lea rbx, [rel gdt_tss_desc]

    ; limit = 103 (rozmiar 104 - 1)
    mov word [rbx + 0], 103

    mov word [rbx + 2], ax

    mov rcx, rax
    shr rcx, 16
    mov byte [rbx + 4], cl

    mov byte [rbx + 5], 0x89

    mov byte [rbx + 6], 0x00

    mov rcx, rax
    shr rcx, 24
    mov byte [rbx + 7], cl

    mov rcx, rax
    shr rcx, 32
    mov dword [rbx + 8], ecx

    mov dword [rbx + 12], 0

    mov ax, 0x28
    ltr ax

    lea rsi, [rel str_tss_ok]
    call serial_print

    pop rsi
    pop rcx
    pop rbx
    pop rax
    ret