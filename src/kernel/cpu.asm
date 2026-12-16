bits 64

global cpu_init
global cpu_vendor

section .bss
    cpu_vendor: resb 13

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
    pop rbx
    ret