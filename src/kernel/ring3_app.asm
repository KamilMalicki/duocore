bits 64

extern serial_print
extern pit_ticks
extern kbd_pop
extern pmm_alloc_frame
extern fb_addr

global isr_syscall_80
global user_mode_entry
global user_mode_entry_end

section .text

; Prosty syscall (int 0x80)
; Wejście: rax = nr, rsi = arg
; Wyjście: rax = wynik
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

    mov rax, -1
    jmp .done

.sys_print:
    call serial_print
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

.done:
    pop rdi
    pop rdx
    pop rcx
    pop rbx
    iretq

user_mode_entry:
    mov rax, 1
    lea rsi, [rel .msg]
    int 0x80                   
    mov rax, 2
    int 0x80                   
    mov rax, 4
    int 0x80                   
.poll_kbd:
    mov rax, 3
    int 0x80                   
    cmp rax, -1
    je .poll_kbd

    mov rax, 1
    lea rsi, [rel .key_msg]
    int 0x80
    jmp .poll_kbd

.msg:
    db "Ring 3 OK (single-task + IRQ0)", 13, 10, 0
.key_msg:
    db "KBD scancode received!", 13, 10, 0
user_mode_entry_end:

    