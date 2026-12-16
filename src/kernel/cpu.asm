bits 64

global cpu_init
global cpu_vendor
global cpu_brand

section .bss
    cpu_vendor: resb 13
    cpu_brand: resb 49

section .rodata
    unknown_cpu: db "Unknown CPU", 0 

section .text

cpu_init:
    push rbx
    xor eax, eax
    cpuid
    lea rdi, [rel cpu_vendor]
    mov [rdi], ebx
    mov [rdi + 4], edx 
    mov [rdi + 8], ecx 
    mov byte [rdi + 12], 0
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
    mov [rdi + 24], edx 
    mov [rdi + 28], ecx 
    mov eax, 0x80000004
    cpuid
    mov [rdi + 32], eax
    mov [rdi + 36], ebx
    mov [rdi + 40], edx 
    mov [rdi + 44], ecx 
    mov byte [rdi + 48], 0
    jmp .brandend
.no_brand:
    .no_brand:
    lea rsi, [rel unknown_cpu]
    mov rax, [rsi]          
    mov [rdi], rax
    mov eax, [rsi + 8]
    mov [rdi + 8], eax
.brandend:
    pop rbx
    ret