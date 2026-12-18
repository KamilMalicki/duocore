bits 64

extern serial_print

global isr_syscall_80
global user_mode_entry
global user_mode_entry_end

section .text

; SYSCALL (int 0x80)
; Wejście:
;   RAX = numer syscalla (1 = serial_print)
;   RSI = adres napisu (zakończonego 0)
isr_syscall_80:
    push rax
    push rcx
    push rdx
    push rsi
    push rdi

    cmp rax, 1
    je .serial_print_syscall
    jmp .done

.serial_print_syscall:
    call serial_print

.done:
    pop rdi
    pop rsi
    pop rdx
    pop rcx
    pop rax
    iretq


user_mode_entry:
    mov rax, 1                  
    lea rsi, [rel .msg]         
    int 0x80                    

.loop:
    jmp .loop                  
    
.msg:
    db "Hello from Ring 3 in DUOCORE!", 13, 10, 0
user_mode_entry_end: