bits 64

COM1 equ 0x3F8

global serial_init
global serial_print
global serial_print_hex
global serial_print_dec

section .rodata 
    hex_chars db "0123456789ABCDEF"

section .bss
    num_buf resb 24
    hex_buf resb 19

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

    push rdi
    push rdx
    push rbx
    push rax
    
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
    
    pop rax
    pop rbx
    pop rdx
    pop rdi
    
    ret

serial_print_hex:

    push rsi
    push rdi
    push rdx
    push rcx
    push rax

    lea rdi, [rel hex_buf]
    lea rsi, [rel hex_chars]
    mov byte [rdi], '0'
    mov byte [rdi + 1], 'x'
    mov byte [rdi + 18], 0
    add rdi, 2
    mov rcx, 16
.loop:
    rol rax, 4
    mov rdx, rax
    and rdx, 0x0f
    mov dl, [rsi + rdx]
    mov [rdi], dl
    inc rdi
    dec rcx
    jnz .loop
    lea rsi, [rel hex_buf]
    call serial_print


    pop rax
    pop rcx
    pop rdx
    pop rdi
    pop rsi

    ret