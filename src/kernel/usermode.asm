bits 64

extern pmm_alloc_frame
extern vmm_map_page
extern serial_print
extern hhdm_offset
extern idt_set_user_gate       ; napiszesz to za chwilę w idt.asm (albo dodaj 1 linijkę)

extern user_mode_entry         ; Twój kod z Ring 3!
extern user_mode_entry_end
extern isr_syscall_80          ; Twój handler int 0x80!

global enter_ring3

%define PAGE_PRESENT    (1 << 0)
%define PAGE_WRITABLE   (1 << 1)
%define PAGE_USER       (1 << 2)
%define USER_CODE_ADDR  0x400000
%define USER_STACK_ADDR 0x401000

section .rodata
    str_u_prep: db "Ring 3: mapping user pages (code=0x400000, stack=0x401000)...", 13, 10, 0

section .text

enter_ring3:
    lea rsi, [rel str_u_prep]
    call serial_print

    mov dil, 0x80
    lea rsi, [rel isr_syscall_80]
    call idt_set_user_gate

    call pmm_alloc_frame
    mov rbx, rax                            ; fizyczny adres
    mov rdi, USER_CODE_ADDR
    mov rsi, rbx
    mov rdx, PAGE_PRESENT | PAGE_WRITABLE | PAGE_USER
    call vmm_map_page

    lea rsi, [rel user_mode_entry]
    mov rdi, rbx
    add rdi, [rel hhdm_offset]
    lea rcx, [rel user_mode_entry_end]
    sub rcx, rsi
    cld
    rep movsb

    call pmm_alloc_frame
    mov rdi, USER_STACK_ADDR
    mov rsi, rax
    mov rdx, PAGE_PRESENT | PAGE_WRITABLE | PAGE_USER
    call vmm_map_page

    cli
    mov ax, 0x1B                            ; User Data 
    mov ds, ax
    mov es, ax
    mov fs, ax
    mov gs, ax

    push 0x1B                               ; SS
    push USER_STACK_ADDR + 0x1000           ; RSP 
    push 0x202                              ; RFLAGS (IF=1)
    push 0x23                               ; CS 
    push USER_CODE_ADDR                     ; RIP 
    iretq