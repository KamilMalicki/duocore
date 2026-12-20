bits 64

extern serial_print
extern pmm_alloc_frame
extern hhdm_offset

global sched_init
global sched_switch
global sched_enabled

%define MAX_TASKS 4

section .rodata
    str_sched_ok: db "SCHED: Round-Robin initialized (2 tasks ready)", 13, 10, 0
    str_t1_ping:  db "[Task 1] tick!", 13, 10, 0

section .data
    sched_enabled: dq 0
    current_task:  dq 0
    task_count:    dq 1            ; na start mamy tylko zadanie 0 (main)

section .bss
    align 16
    task_rsp:      resq MAX_TASKS  ; zapisany RSP dla każdego zadania

section .text

; Tworzy nowe zadanie (Ring 0) z własnym stosem 4 KB
; Wejście: rdi = adres funkcji startowej (RIP)
sched_create_task:
    push rax
    push rbx
    push rcx

    mov rcx, [rel task_count]
    cmp rcx, MAX_TASKS
    jge .done

    ; Zaalokuj stronę 4 KB na stos nowego zadania z PMM
    call pmm_alloc_frame
    add rax, [rel hhdm_offset]     ; przejdź na adres wirtualny (HHDM)
    add rax, 4096                  ; szczyt stosu (stos rośnie w dół)

    ; Zbuduj sztuczną ramkę dla iretq (taka sama jak po wejściu do IRQ0!)
    sub rax, 8
    mov qword [rax], 0x10          ; SS (Kernel Data)
    sub rax, 8
    mov qword [rax], rax           ; RSP (dummy, zostanie nadpisany przy iretq)
    add qword [rax], 16            ; wskaź na prawdziwy szczyt stosu
    sub rax, 8
    mov qword [rax], 0x202         ; RFLAGS (IF=1, włączone przerwania)
    sub rax, 8
    mov qword [rax], 0x08          ; CS (Kernel Code)
    sub rax, 8
    mov qword [rax], rdi           ; RIP (adres startowy zadania)

    ; Zarezerwuj miejsce na 15 zapisanych rejestrów (tak jak w irq0_handler)
    sub rax, 15 * 8

    ; Zapisz RSP nowego zadania do tablicy
    lea rbx, [rel task_rsp]
    mov [rbx + rcx * 8], rax

    inc qword [rel task_count]

.done:
    pop rcx
    pop rbx
    pop rax
    ret

; Przełącza kontekst — wołane z irq0_handler w pic.asm
; Wejście: rdi = aktualny RSP (po push wszystkich 15 rejestrów)
; Wyjście: rax = nowy RSP do załadowania
sched_switch:
    mov rax, rdi                   ; domyślnie zostań na tym samym RSP

    cmp qword [rel sched_enabled], 0
    je .done

    push rbx
    push rcx
    push rdx

    ; 1. Zapisz RSP bieżącego zadania
    mov rbx, [rel current_task]
    lea rcx, [rel task_rsp]
    mov [rcx + rbx * 8], rdi

    ; 2. Wybierz następne zadanie (Round-Robin)
    inc rbx
    cmp rbx, [rel task_count]
    jl .next_ok
    xor rbx, rbx
.next_ok:
    mov [rel current_task], rbx

    ; 3. Zwróć RSP nowego zadania
    mov rax, [rcx + rbx * 8]

    pop rdx
    pop rcx
    pop rbx

.done:
    ret

sched_init:
    push rdi
    push rsi

    ; Włącz scheduler
    mov qword [rel sched_enabled], 1

    lea rsi, [rel str_sched_ok]
    call serial_print

    pop rsi
    pop rdi
    ret