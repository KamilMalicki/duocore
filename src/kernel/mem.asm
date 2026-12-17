bits 64

extern limine_hhdm_request
extern limine_memmap_request
extern serial_print
extern serial_print_dec
extern serial_print_hex

global mem_init
global hhdm_offset
global mem_usable_bytes
global mem_total_bytes

section .bss
    hhdm_offset:      resq 1
    mem_usable_bytes: resq 1
    mem_total_bytes:  resq 1

section .rodata
    str_hhdm:       db "HHDM Offset: ", 0
    str_mem_hdr:    db "Memory Map:", 13, 10, 0
    str_base:       db "  base=", 0
    str_len:        db " len=", 0
    str_type:       db " type=", 0
    str_usable:     db "Usable RAM: ", 0
    str_total:      db "Total RAM:  ", 0
    str_mb:         db " MB", 13, 10, 0
    str_nl:         db 13, 10, 0

    t_usable:       db "Usable", 0
    t_reserved:     db "Reserved", 0
    t_acpi_recl:    db "ACPI Reclaimable", 0
    t_acpi_nvs:     db "ACPI NVS", 0
    t_bad:          db "Bad Memory", 0
    t_boot_recl:    db "Bootloader Reclaimable", 0
    t_kernel:       db "Kernel/Modules", 0
    t_fb:           db "Framebuffer", 0
    t_unknown:      db "Unknown", 0

section .text

mem_init:
    push rbx
    push r12
    push r13
    push r14
    push r15

    mov qword [rel mem_usable_bytes], 0
    mov qword [rel mem_total_bytes], 0

    ; --- 1. HHDM ---
    mov rax, [rel limine_hhdm_request + 40]
    ; call serial_print_hex
    test rax, rax
    jz .memmap

    mov rax, [rax + 8]
    mov [rel hhdm_offset], rax

    lea rsi, [rel str_hhdm]
    call serial_print
    mov rax, [rel hhdm_offset]
    call serial_print_hex
    lea rsi, [rel str_nl]
    call serial_print

.memmap:
    ; --- 2. Memmap ---
    mov rax, [rel limine_memmap_request + 40]
    test rax, rax
    jz .done

    mov r12, [rax + 8]          ; r12 = entry_count
    mov r13, [rax + 16]         ; r13 = entries (tablica wskaźników)
    xor r14, r14                ; r14 = i = 0

    lea rsi, [rel str_mem_hdr]
    call serial_print

.loop:
    cmp r14, r12
    jge .summary

    mov r15, [r13 + r14 * 8]    ; r15 = entry_ptr

    mov rbx, [r15 + 8]          ; length
    add [rel mem_total_bytes], rbx

    mov rcx, [r15 + 16]         ; type
    test rcx, rcx
    jnz .print_entry
    add [rel mem_usable_bytes], rbx

.print_entry:
    lea rsi, [rel str_base]
    call serial_print
    mov rax, [r15 + 0]          ; base
    call serial_print_hex

    lea rsi, [rel str_len]
    call serial_print
    mov rax, [r15 + 8]          ; length
    call serial_print_hex

    lea rsi, [rel str_type]
    call serial_print
    mov rax, [r15 + 16]         ; type
    call .print_type

    lea rsi, [rel str_nl]
    call serial_print

    inc r14
    jmp .loop

.summary:
    lea rsi, [rel str_usable]
    call serial_print
    mov rax, [rel mem_usable_bytes]
    shr rax, 20
    call serial_print_dec
    lea rsi, [rel str_mb]
    call serial_print

    lea rsi, [rel str_total]
    call serial_print
    mov rax, [rel mem_total_bytes]
    shr rax, 20
    call serial_print_dec
    lea rsi, [rel str_mb]
    call serial_print

.done:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    ret

.print_type:
    cmp rax, 0
    je .t0
    cmp rax, 1
    je .t1
    cmp rax, 2
    je .t2
    cmp rax, 3
    je .t3
    cmp rax, 4
    je .t4
    cmp rax, 5
    je .t5
    cmp rax, 6
    je .t6
    cmp rax, 7
    je .t7
    lea rsi, [rel t_unknown]
    jmp serial_print
.t0: lea rsi, [rel t_usable]
     jmp serial_print
.t1: lea rsi, [rel t_reserved]
     jmp serial_print
.t2: lea rsi, [rel t_acpi_recl]
     jmp serial_print
.t3: lea rsi, [rel t_acpi_nvs]
     jmp serial_print
.t4: lea rsi, [rel t_bad]
     jmp serial_print
.t5: lea rsi, [rel t_boot_recl]
     jmp serial_print
.t6: lea rsi, [rel t_kernel]
     jmp serial_print
.t7: lea rsi, [rel t_fb]
     jmp serial_print