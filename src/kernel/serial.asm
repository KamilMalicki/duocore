bits 64

COM1 equ 0x3F8

global serial_init
global serial_putchar
global serial_print
;global serial_print_hex
global serial_print_dec

section .rodata
    hex_chars db "0123456789ABCDEF"

section .bss
    num_buf resb 24

section .text 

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

serial_print_dec:
    push rbx
    push rdx
    lea rdi, [rel num_buf + 20]
    mov byte [rdi], 0
    mov rbx, 10
.loop:
    xor rdx, rdx
    div rbx
    dec rdi
    add dl, '0'
    mov [rdi], dl
    test rax, rax
    jnz .loop
    mov rsi, rdi
    call serial_print
    pop rdx
    pop rbx
    ret