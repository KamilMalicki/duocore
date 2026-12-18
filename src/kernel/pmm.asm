bits 64

extern limine_memmap_request
extern serial_print
extern serial_print_dec
extern serial_print_hex

global pmm_init
global pmm_alloc_frame
global pmm_free_frame

%define PAGE_SIZE       4096
%define MAX_FRAMES      32768       ; 32768 * 4 KB = 128 MB obsługiwanej RAM
%define BITMAP_BYTES    (MAX_FRAMES / 8)  ; 4096 bajtów

section .rodata
    str_pmm_hdr:    db "PMM: initialized (bitmap=4KB, free=", 0
    str_pmm_kb:     db " frames / ", 0
    str_pmm_mb:     db " MB)", 13, 10, 0

section .bss
    align 16
pmm_bitmap:         resb BITMAP_BYTES
pmm_free_frames:    resq 1

section .text

bitmap_set:
    push rcx
    push rdx
    push rbx

    cmp rax, MAX_FRAMES
    jae .done

    mov rbx, rax
    shr rbx, 3                  ; indeks bajtu = frame / 8
    mov rcx, rax
    and rcx, 7                  ; indeks bitu  = frame % 8
    mov dl, 1
    shl dl, cl

    lea rcx, [rel pmm_bitmap]
    or byte [rcx + rbx], dl

.done:
    pop rbx
    pop rdx
    pop rcx
    ret

bitmap_clear:
    push rcx
    push rdx
    push rbx

    cmp rax, MAX_FRAMES
    jae .done

    mov rbx, rax
    shr rbx, 3
    mov rcx, rax
    and rcx, 7
    mov dl, 1
    shl dl, cl
    not dl

    lea rcx, [rel pmm_bitmap]
    and byte [rcx + rbx], dl

.done:
    pop rbx
    pop rdx
    pop rcx
    ret

pmm_free_frame:
    push rax
    mov rax, rdi
    shr rax, 12               
    cmp rax, MAX_FRAMES
    jae .done
    call bitmap_clear
    inc qword [rel pmm_free_frames]
.done:
    pop rax
    ret

pmm_alloc_frame:
    push rbx
    push rcx
    push rdx
    push rsi

    lea rsi, [rel pmm_bitmap]
    xor rbx, rbx                

.byte_loop:
    cmp rbx, BITMAP_BYTES
    jge .oom

    mov al, [rsi + rbx]
    cmp al, 0xFF          
    je .next_byte

    xor rcx, rcx
.bit_loop:
    cmp rcx, 8
    jge .next_byte
    bt eax, ecx                
    jnc .found                  
    inc rcx
    jmp .bit_loop

.found:
    mov rax, rbx
    shl rax, 3               
    add rax, rcx               
    call bitmap_set           
    dec qword [rel pmm_free_frames]
    shl rax, 12                 
    jmp .done

.next_byte:
    inc rbx
    jmp .byte_loop

.oom:
    xor rax, rax                ; brak wolnej pamięci -> zwróć 0

.done:
    pop rsi
    pop rdx
    pop rcx
    pop rbx
    ret

pmm_init:
    push rax
    push rbx
    push rcx
    push rdx
    push rsi
    push r12
    push r13
    push r14

    lea rdi, [rel pmm_bitmap]
    mov rcx, BITMAP_BYTES / 8
    mov rax, -1                 ; 0xFFFFFFFFFFFFFFFF
    rep stosq

    mov qword [rel pmm_free_frames], 0

    mov rax, [rel limine_memmap_request + 40]
    test rax, rax
    jz .end

    mov r12, [rax + 8]         
    mov r13, [rax + 16]        
    xor r14, r14             
.entry_loop:
    cmp r14, r12
    jge .finish

    mov rbx, [r13 + r14 * 8]   
    mov rcx, [rbx + 16]        
    test rcx, rcx              
    jnz .next_entry

    mov rax, [rbx + 0]          ; base
    mov rdx, [rbx + 8]          ; length
    add rdx, rax                ; end = base + length

.page_loop:
    cmp rax, rdx
    jae .next_entry

    push rax
    shr rax, 12                 
    cmp rax, MAX_FRAMES
    jae .skip_page
    call bitmap_clear
    inc qword [rel pmm_free_frames]
.skip_page:
    pop rax

    add rax, PAGE_SIZE
    jmp .page_loop

.next_entry:
    inc r14
    jmp .entry_loop

.finish:
    xor rax, rax
    call bitmap_set

    lea rsi, [rel str_pmm_hdr]
    call serial_print

    mov rax, [rel pmm_free_frames]
    call serial_print_dec

    lea rsi, [rel str_pmm_kb]
    call serial_print

    mov rax, [rel pmm_free_frames]
    shr rax, 8                  
    call serial_print_dec

    lea rsi, [rel str_pmm_mb]
    call serial_print

.end:
    pop r14
    pop r13
    pop r12
    pop rsi
    pop rdx
    pop rcx
    pop rbx
    pop rax
    ret