bits 64

extern limine_fb_request
extern serial_print
extern serial_print_hex
extern serial_print_dec

global fb_init
global fb_addr
global fb_width
global fb_height
global fb_pitch
global fb_bpp

section .bss
    fb_addr:    resq 1
    fb_width:   resq 1
    fb_height:  resq 1
    fb_pitch:   resq 1
    fb_bpp:     resw 1

section .rodata
    str_fb_hdr:  db "Framebuffer: ", 0
    str_x:       db "x", 0
    str_bpp:     db " bpp=", 0
    str_pitch:   db " pitch=", 0
    str_addr:    db " addr=", 0
    str_nl:      db 13, 10, 0

section .text

fb_init:
    push rax
    push rcx
    push rsi
    push r12
    push r13

    mov rax, [rel limine_fb_request + 40]
    test rax, rax
    jz .end

    mov rcx, [rax + 8]          
    test rcx, rcx
    jz .end

    mov r12, [rax + 16]         
    mov r13, [r12 + 0]          

    mov rax, [r13 + 0]
    mov [rel fb_addr], rax

    mov rax, [r13 + 8]
    mov [rel fb_width], rax

    mov rax, [r13 + 16]
    mov [rel fb_height], rax

    mov rax, [r13 + 24]
    mov [rel fb_pitch], rax

    mov ax, word [r13 + 32]
    mov [rel fb_bpp], ax

    lea rsi, [rel str_fb_hdr]
    call serial_print

    mov rax, [rel fb_width]
    call serial_print_dec

    lea rsi, [rel str_x]
    call serial_print

    mov rax, [rel fb_height]
    call serial_print_dec

    lea rsi, [rel str_bpp]
    call serial_print

    movzx rax, word [rel fb_bpp]
    call serial_print_dec

    lea rsi, [rel str_pitch]
    call serial_print

    mov rax, [rel fb_pitch]
    call serial_print_dec

    lea rsi, [rel str_addr]
    call serial_print

    mov rax, [rel fb_addr]
    call serial_print_hex

    lea rsi, [rel str_nl]
    call serial_print

.end:
    pop r13
    pop r12
    pop rsi
    pop rcx
    pop rax
    ret