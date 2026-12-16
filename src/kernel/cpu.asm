bits 64

extern serial_print
extern serial_print_dec

global cpu_init
global cpu_print_info
global cpu_vendor
global cpu_brand
global cpu_family
global cpu_model
global cpu_stepping
global cpu_feat_edx
global cpu_feat_ecx

section .bss
    cpu_vendor:   resb 13
    cpu_brand:    resb 49
    cpu_family:   resb 1
    cpu_model:    resb 1
    cpu_stepping: resb 1
    cpu_feat_edx: resd 1
    cpu_feat_ecx: resd 1

section .rodata
    unknown_cpu: db "Unknown CPU", 0
    str_vendor:  db "CPU Vendor: ", 0
    str_brand:   db "CPU Model:  ", 0
    str_fam:     db "CPU Family: ", 0
    str_mod:     db " Model: ", 0
    str_step:    db " Stepping: ", 0
    str_feat:    db "CPU Features:", 0
    str_nl:      db 13, 10, 0

    ; Nazwy flag sprzętowych
    f_fpu:       db " FPU", 0
    f_tsc:       db " TSC", 0
    f_apic:      db " APIC", 0
    f_mmx:       db " MMX", 0
    f_sse:       db " SSE", 0
    f_sse2:      db " SSE2", 0
    f_sse3:      db " SSE3", 0
    f_vmx:       db " VMX", 0
    f_avx:       db " AVX", 0
    f_rdrand:    db " RDRAND", 0

section .text

cpu_init:
    push rbx

    ; 1. Vendor ID (eax = 0)
    xor eax, eax
    cpuid
    lea rdi, [rel cpu_vendor]
    mov [rdi], ebx
    mov [rdi + 4], edx
    mov [rdi + 8], ecx
    mov byte [rdi + 12], 0

    ; 2. Family, Model, Stepping i Feature Flags (eax = 1)
    mov eax, 1
    cpuid
    mov [rel cpu_feat_edx], edx
    mov [rel cpu_feat_ecx], ecx

    ; Stepping (bity 0..3)
    mov edx, eax
    and edx, 0x0F
    mov [rel cpu_stepping], dl

    ; Base Model (bity 4..7)
    mov edx, eax
    shr edx, 4
    and edx, 0x0F
    mov [rel cpu_model], dl

    ; Base Family (bity 8..11)
    mov edx, eax
    shr edx, 8
    and edx, 0x0F
    mov [rel cpu_family], dl

    ; 3. Brand String (eax = 0x80000002 .. 0x80000004)
    mov eax, 0x80000000
    cpuid
    lea rdi, [rel cpu_brand]
    cmp eax, 0x80000004
    jb .no_brand

    mov eax, 0x80000002
    cpuid
    mov [rdi], eax
    mov [rdi + 4], ebx
    mov [rdi + 8], ecx
    mov [rdi + 12], edx

    mov eax, 0x80000003
    cpuid
    mov [rdi + 16], eax
    mov [rdi + 20], ebx
    mov [rdi + 24], ecx
    mov [rdi + 28], edx

    mov eax, 0x80000004
    cpuid
    mov [rdi + 32], eax
    mov [rdi + 36], ebx
    mov [rdi + 40], ecx
    mov [rdi + 44], edx

    mov byte [rdi + 48], 0
    jmp .end

.no_brand:
    lea rsi, [rel unknown_cpu]
    mov rax, [rsi]
    mov [rdi], rax
    mov eax, [rsi + 8]
    mov [rdi + 8], eax

.end:
    pop rbx
    ret

; Wypisuje wszystkie zebrane informacje o CPU na COM1
cpu_print_info:
    push rbx

    ; Vendor
    lea rsi, [rel str_vendor]
    call serial_print
    lea rsi, [rel cpu_vendor]
    call serial_print
    lea rsi, [rel str_nl]
    call serial_print

    ; Brand
    lea rsi, [rel str_brand]
    call serial_print
    lea rsi, [rel cpu_brand]
    call serial_print
    lea rsi, [rel str_nl]
    call serial_print

    ; Family / Model / Stepping
    lea rsi, [rel str_fam]
    call serial_print
    movzx rax, byte [rel cpu_family]
    call serial_print_dec

    lea rsi, [rel str_mod]
    call serial_print
    movzx rax, byte [rel cpu_model]
    call serial_print_dec

    lea rsi, [rel str_step]
    call serial_print
    movzx rax, byte [rel cpu_stepping]
    call serial_print_dec
    lea rsi, [rel str_nl]
    call serial_print

    ; Features
    lea rsi, [rel str_feat]
    call serial_print

    mov edx, [rel cpu_feat_edx]
    bt edx, 0
    jnc .no_fpu
    lea rsi, [rel f_fpu]
    call serial_print
.no_fpu:
    bt edx, 4
    jnc .no_tsc
    lea rsi, [rel f_tsc]
    call serial_print
.no_tsc:
    bt edx, 9
    jnc .no_apic
    lea rsi, [rel f_apic]
    call serial_print
.no_apic:
    bt edx, 23
    jnc .no_mmx
    lea rsi, [rel f_mmx]
    call serial_print
.no_mmx:
    bt edx, 25
    jnc .no_sse
    lea rsi, [rel f_sse]
    call serial_print
.no_sse:
    bt edx, 26
    jnc .no_sse2
    lea rsi, [rel f_sse2]
    call serial_print
.no_sse2:

    mov ecx, [rel cpu_feat_ecx]
    bt ecx, 0
    jnc .no_sse3
    lea rsi, [rel f_sse3]
    call serial_print
.no_sse3:
    bt ecx, 5
    jnc .no_vmx
    lea rsi, [rel f_vmx]
    call serial_print
.no_vmx:
    bt ecx, 28
    jnc .no_avx
    lea rsi, [rel f_avx]
    call serial_print
.no_avx:
    bt ecx, 30
    jnc .no_rdrand
    lea rsi, [rel f_rdrand]
    call serial_print
.no_rdrand:

    lea rsi, [rel str_nl]
    call serial_print

    pop rbx
    ret