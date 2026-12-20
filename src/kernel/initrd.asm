bits 64

extern serial_print
extern serial_print_hex
extern serial_print_dec

global limine_module_request
global initrd_init
global initrd_find
global initrd_addr
global initrd_size

section .limine_requests alloc write align=8
limine_module_request:
    dq 0xc7b1dd30df4c8b88, 0x0a82e883a194f07b    ; LIMINE_COMMON_MAGIC
    dq 0x3e7e279702be32af, 0xca1c4f3bd1280cee    ; LIMINE_MODULE_REQUEST_ID (Limine v8)
    dq 0                                         ; +32: revision
    dq 0                                         ; +40: response

section .bss
    initrd_addr: resq 1
    initrd_size: resq 1

section .rodata
    str_no_mod:   db "INITRD: no module found", 13, 10, 0
    str_bad_mod:  db "INITRD: invalid module size", 13, 10, 0
    str_mod_hdr:  db "INITRD: addr=", 0
    str_mod_sz:   db " size=", 0
    str_found:    db "INITRD: found entry: ", 0
    str_nl:       db 13, 10, 0

section .text

initrd_init:
    push rax
    push rbx
    push rcx
    push rdx
    push rsi

    mov rax, [rel limine_module_request + 40]   ; response
    test rax, rax
    jz .missing

    mov rcx, [rax + 8]                          ; module_count
    test rcx, rcx
    jz .missing

    mov rbx, [rax + 16]                         ; modules[]
    mov rbx, [rbx + 0]                          ; modules[0] (limine_file*)
    test rbx, rbx
    jz .missing

    ; struct limine_file: +0 revision, +8 address, +16 size
    mov rax, [rbx + 8]                          ; address (HHDM)
    mov rdx, [rbx + 16]                         ; size

    test rax, rax
    jz .missing
    test rdx, rdx
    jz .bad_size
    cmp rdx, 0x1000000                          ; bezpiecznik: max 16 MB
    ja .bad_size

    mov [rel initrd_addr], rax
    mov [rel initrd_size], rdx

    lea rsi, [rel str_mod_hdr]
    call serial_print
    mov rax, [rel initrd_addr]
    call serial_print_hex
    lea rsi, [rel str_mod_sz]
    call serial_print
    mov rax, [rel initrd_size]
    call serial_print_dec
    lea rsi, [rel str_nl]
    call serial_print
    jmp .done

.bad_size:
    mov qword [rel initrd_addr], 0
    mov qword [rel initrd_size], 0
    lea rsi, [rel str_bad_mod]
    call serial_print
    jmp .done

.missing:
    mov qword [rel initrd_addr], 0
    mov qword [rel initrd_size], 0
    lea rsi, [rel str_no_mod]
    call serial_print

.done:
    pop rsi
    pop rdx
    pop rcx
    pop rbx
    pop rax
    ret

; Szuka pliku po nazwie w USTAR tar (np. "lmainapp.lua" lub "./lmainapp.lua")
; Wejście: rdi = ptr do nazwy ASCIIZ
; Wyjście: rax = ptr do danych pliku (lub 0), rdx = rozmiar w bajtach
initrd_find:
    push rbx
    push rcx
    push rsi
    push r8
    push r9

    mov rbx, [rel initrd_addr]
    test rbx, rbx
    jz .not_found

    mov r8, rbx
    add r8, [rel initrd_size]                   ; koniec archiwum

.hdr_loop:
    lea rax, [rbx + 512]
    cmp rax, r8
    ja .not_found

    ; Pusty blok (koniec TAR)
    cmp byte [rbx], 0
    je .not_found

    ; Parsuj rozmiar ósemkowy (offset 124, 11 bajtów)
    xor rax, rax
    mov rcx, 11
    lea rsi, [rbx + 124]
.oct_loop:
    movzx r9, byte [rsi]
    cmp r9, '0'
    jb .oct_done
    cmp r9, '7'
    ja .oct_done
    shl rax, 3
    sub r9, '0'
    or rax, r9
    inc rsi
    dec rcx
    jnz .oct_loop
.oct_done:
    mov rdx, rax                                ; rdx = file_size

    ; Porównaj nazwę (offset 0, akceptuj też prefiks "./")
    lea rsi, [rbx]
    cmp word [rsi], 0x2F2E                      ; "./"
    jne .cmp_name
    add rsi, 2

.cmp_name:
    push rdi
    push rsi
.str_cmp:
    mov al, [rsi]
    mov cl, [rdi]
    cmp al, cl
    jne .str_ne
    test al, al
    je .str_eq
    inc rsi
    inc rdi
    jmp .str_cmp
.str_eq:
    pop rsi
    pop rdi
    lea rax, [rbx + 512]                        ; początek danych pliku
    jmp .done
.str_ne:
    pop rsi
    pop rdi

    ; Przeskocz dane wyrównane do 512 bajtów
    mov rax, rdx
    add rax, 511
    and rax, ~511
    lea rbx, [rbx + 512 + rax]
    jmp .hdr_loop

.not_found:
    xor rax, rax
    xor rdx, rdx

.done:
    pop r9
    pop r8
    pop rsi
    pop rcx
    pop rbx
    ret