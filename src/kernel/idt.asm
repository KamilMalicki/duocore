bits 64

extern serial_print
extern serial_print_dec

global idt_set_user_gate
global idt_init
global idt_set_gate

section .rodata
    str_idt_ok:  db "IDT: loaded (exceptions 0..31 mapped)", 13, 10, 0
    str_panic:   db 13, 10, "!!! KERNEL PANIC: CPU Exception #", 0
    str_halt:    db " !!! System halted.", 13, 10, 0

section .bss
    align 16
idt_table:
    resb 256 * 16           

section .data
    align 16
idt_pointer:
    dw 256 * 16 - 1         ; Limit
    dq 0                    ; Base 

section .text

; Ustawia pojedynczą bramkę w IDT
; Wejście:
;   dil = numer wektora (0..255)
;   rsi = 64-bitowy adres funkcji obsługi (handlera)
idt_set_gate:
    push rax
    push rcx
    push rdx

    movzx rcx, dil
    shl rcx, 4              ; rcx = vector * 16
    lea rdx, [rel idt_table]
    add rdx, rcx            ; rdx = adres wpisu w idt_table

    mov rax, rsi
    mov word [rdx + 0], ax  ; offset_low (15:0)
    mov word [rdx + 2], 0x08; Kernel Code selector z GDT
    mov byte [rdx + 4], 0   ; IST = 0
    mov byte [rdx + 5], 0x8E; Present=1, DPL=0, 64-bit Interrupt Gate
    shr rax, 16
    mov word [rdx + 6], ax  ; offset_mid (31:16)
    shr rax, 16
    mov dword [rdx + 8], eax; offset_high (63:32)
    mov dword [rdx + 12], 0 ; reserved

    pop rdx
    pop rcx
    pop rax
    ret

; Wspólny handler dla wyjątków CPU
exception_handler:
    cli
    push rsi
    push rax
    lea rsi, [rel str_panic]
    call serial_print
    mov rax, rdi            ; numer wyjątku
    call serial_print_dec

.halt_loop:
    hlt
    jmp .halt_loop

; Makro generujące mały stub dla wyjątku o numerze %1
%macro ISR_STUB 1
isr_stub_%1:
    mov rdi, %1
    jmp exception_handler
%endmacro

%assign i 0
%rep 32
    ISR_STUB i
%assign i i+1
%endrep

; Tablica adresów stubów (0..31)
section .data
isr_stub_table:
%assign i 0
%rep 32
    dq isr_stub_%+i
%assign i i+1
%endrep

section .text

idt_init:
    push rax
    push rbx
    push rcx
    push rdi
    push rsi

    ; Wypełnij wpisy 0..31 w IDT
    xor rcx, rcx
    lea rbx, [rel isr_stub_table]

.fill_loop:
    cmp rcx, 32
    jge .load_idt

    mov dil, cl
    mov rsi, [rbx + rcx * 8]
    call idt_set_gate

    inc rcx
    jmp .fill_loop

.load_idt:
    lea rax, [rel idt_table]
    mov [rel idt_pointer + 2], rax
    lidt [rel idt_pointer]

    lea rsi, [rel str_idt_ok]
    call serial_print

    pop rsi
    pop rdi
    pop rcx
    pop rbx
    pop rax
    ret

idt_set_user_gate:
    push rax
    push rcx
    push rdx
    movzx rcx, dil
    shl rcx, 4
    lea rdx, [rel idt_table]
    add rdx, rcx
    mov rax, rsi
    mov word [rdx + 0], ax
    mov word [rdx + 2], 0x08
    mov byte [rdx + 4], 0
    mov byte [rdx + 5], 0xEE    ; <-- JEDYNA RÓŻNICA: DPL=3!
    shr rax, 16
    mov word [rdx + 6], ax
    shr rax, 16
    mov dword [rdx + 8], eax
    mov dword [rdx + 12], 0
    pop rdx
    pop rcx
    pop rax
    ret