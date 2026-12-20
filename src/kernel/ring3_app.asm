bits 64

extern serial_print
extern pit_ticks
extern kbd_pop
extern pmm_alloc_frame
extern fb_addr
extern initrd_find
extern fbstd_print

global isr_syscall_80
global user_mode_entry
global user_mode_entry_end

section .bss
    user_lua_buf: resb 4096
    sys_ret_rax:  resq 1

section .rodata
    dcbl_fname:   db "main.dcbl", 0
    dcbl_nl:      db 13, 10, 0

section .text
; Prosty syscall (int 0x80)
; Wejscie: rax = nr, rsi = arg (dla #1: msg; dla #6: rdi = nazwa pliku ASCIIZ)
; Wyjscie: rax = wynik (dla #6: rdx = rozmiar w bajtach)
isr_syscall_80:
    push rbx
    push rcx
    push rdx
    push rdi

    cmp rax, 1
    je .sys_print
    cmp rax, 2
    je .sys_ticks
    cmp rax, 3
    je .sys_kbd
    cmp rax, 4
    je .sys_alloc_page
    cmp rax, 5
    je .sys_fb_addr
    cmp rax, 6
    je .sys_initrd_find
    cmp rax, 7
    je .sys_initrd_copy

    mov qword [rel sys_ret_rax], -1
    jmp .done_ret

.sys_print:
    push rdi
    mov rdi, rsi
    call fbstd_print
    call serial_print
    pop rdi
    xor rax, rax
    jmp .done

.sys_ticks:
    mov rax, [rel pit_ticks]
    jmp .done

.sys_kbd:
    call kbd_pop
    jmp .done

.sys_alloc_page:
    call pmm_alloc_frame
    jmp .done

.sys_fb_addr:
    mov rax, [rel fb_addr]
    jmp .done

.sys_initrd_find:
    call initrd_find
    mov [rsp + 8], rdx
    jmp .done

.sys_initrd_copy:
    push rbx
    push rcx
    push rdx
    push rsi
    push rdi

    lea rdi, [rel dcbl_fname]
    call initrd_find            ; rax = src (HHDM), rdx = size
    test rax, rax
    jz .copy_missing

    mov rcx, rdx
    cmp rcx, 4095
    jbe .len_ok
    mov rcx, 4095
.len_ok:
    mov rsi, rax
    lea rdi, [rel user_lua_buf]
    mov rbx, rcx
    rep movsb
    mov byte [rdi], 0

    lea rsi, [rel user_lua_buf]
    call fbstd_print
    call serial_print
    lea rsi, [rel dcbl_nl]
    call serial_print

    mov rax, rbx
    mov [rel sys_ret_rax], rax
    jmp .copy_done

.copy_missing:
    mov qword [rel sys_ret_rax], -1

.copy_done:
    pop rdi
    pop rsi
    pop rdx
    pop rcx
    pop rbx
    jmp .done_ret

.done:
    mov [rel sys_ret_rax], rax

.done_ret:
    pop rdi
    pop rdx
    pop rcx
    pop rbx
    mov rax, [rel sys_ret_rax]
    iretq

user_mode_entry:
    mov rax, 1
    lea rsi, [rel .ring3_msg]
    int 0x80

    mov rax, 7
    int 0x80
.loop:
    jmp .loop

.ring3_msg: db "RING3 OK", 10, 0
user_mode_entry_end: