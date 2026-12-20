bits 64

extern idt_set_gate
extern serial_print

global kbd_init
global kbd_pop

%define KBD_BUF_SIZE 256

section .rodata
    str_kbd_ok: db "KBD: IRQ1 scancode ring buffer ready", 13, 10, 0

section .bss
    kbd_buf:  resb KBD_BUF_SIZE
    kbd_head: resq 1
    kbd_tail: resq 1

section .text

; IRQ1 (wektor 33) - klawiatura PS/2
irq1_handler:
    push rax
    push rbx
    push rcx

    in al, 0x60                     ; surowy scancode

    mov rbx, [rel kbd_head]
    mov rcx, rbx
    inc rcx
    and rcx, KBD_BUF_SIZE - 1
    cmp rcx, [rel kbd_tail]
    je .send_eoi                    ; bufor pełny -> odrzuć

    lea rax, [rel kbd_buf]
    mov [rax + rbx], al
    mov [rel kbd_head], rcx

.send_eoi:
    mov al, 0x20
    out 0x20, al

    pop rcx
    pop rbx
    pop rax
    iretq

; Pobiera 1 scancode z bufora
; Wyjście: rax = scancode (0..255) lub -1 (brak)
kbd_pop:
    mov rax, [rel kbd_tail]
    cmp rax, [rel kbd_head]
    je .empty

    lea rcx, [rel kbd_buf]
    movzx rdx, byte [rcx + rax]
    inc rax
    and rax, KBD_BUF_SIZE - 1
    mov [rel kbd_tail], rax

    mov rax, rdx
    ret

.empty:
    mov rax, -1
    ret

kbd_init:
    push rax
    push rdi
    push rsi

    mov qword [rel kbd_head], 0
    mov qword [rel kbd_tail], 0

    ; Zarejestruj IRQ1 -> wektor 33
    mov dil, 33
    lea rsi, [rel irq1_handler]
    call idt_set_gate

    ; Odblokuj IRQ1 na Master PIC (0xFE & ~(1<<1) = 0xFD)
    in al, 0x21
    and al, 0xFD
    out 0x21, al

    lea rsi, [rel str_kbd_ok]
    call serial_print

    pop rsi
    pop rdi
    pop rax
    ret