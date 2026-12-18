bits 64

extern pmm_alloc_frame
extern hhdm_offset
extern serial_print
extern serial_print_hex

global vmm_init
global vmm_map_page
global vmm_pml4

%define PAGE_PRESENT    (1 << 0)
%define PAGE_WRITABLE   (1 << 1)
%define PAGE_USER       (1 << 2)
%define ADDR_MASK       0x000FFFFFFFFFF000

section .rodata
    str_vmm_ok:     db "VMM: active (CR3 PML4 = ", 0
    str_vmm_end:    db ")", 13, 10, 0

section .bss
    vmm_pml4:       resq 1          ; adres fizyczny aktualnego PML4

section .text

; Pomocnicza: zeruje stronę 4 KB pod podanym adresem wirtualnym (HHDM)
; Wejście: rdi = adres wirtualny strony (wyrównany do 4096)
zero_page:
    push rax
    push rcx
    push rdi
    xor eax, eax
    mov rcx, 512                    ; 512 * 8 = 4096 bajtów
    cld
    rep stosq
    pop rdi
    pop rcx
    pop rax
    ret

; Pomocnicza: pobiera lub tworzy kolejny poziom tablicy stron
; Wejście:
;   r8  = wskaźnik (wirtualny) do wpisu w bieżącej tablicy
;   r9  = indeks (0..511)
;   r10 = flagi do ustawienia na nowo utworzonej tablicy
; Wyjście:
;   rax = wirtualny (HHDM) adres tablicy niższego poziomu
get_or_alloc_table:
    push rbx
    push rdi

    mov rax, [r8 + r9 * 8]
    test rax, PAGE_PRESENT
    jnz .exists

    ; Brak wpisu -> zaalokuj nową stronę fizyczną z PMM
    call pmm_alloc_frame
    mov rbx, rax                    ; rbx = adres fizyczny nowej tablicy

    ; Wyzeruj ją przez HHDM
    mov rdi, rax
    add rdi, [rel hhdm_offset]
    call zero_page

    ; Wpisz do rodzica: phys | flags (Present | Writable | User)
    mov rax, rbx
    or rax, r10
    mov [r8 + r9 * 8], rax

    mov rax, rdi                    ; zwróć wirtualny adres (HHDM)
    jmp .done

.exists:
    mov r10, ADDR_MASK
    and rax, r10
    add rax, [rel hhdm_offset]      ; zamień phys -> virt (HHDM)

.done:
    pop rdi
    pop rbx
    ret

; Mapuje jedną stronę 4 KB: virt -> phys z podanymi flagami
; Wejście:
;   rdi = adres wirtualny (virt)
;   rsi = adres fizyczny (phys)
;   rdx = flagi (np. PAGE_PRESENT | PAGE_WRITABLE | PAGE_USER)
vmm_map_page:
    push rax
    push r8
    push r9
    push r10
    push r11

    mov r10, PAGE_PRESENT | PAGE_WRITABLE | PAGE_USER
    mov r11, rdi                    ; zachowaj virt

    ; Start od PML4 (fizyczny -> wirtualny przez HHDM)
    mov r8, [rel vmm_pml4]
    add r8, [rel hhdm_offset]

    ; PML4 -> PDPT (bity 47:39)
    mov r9, r11
    shr r9, 39
    and r9, 0x1FF
    call get_or_alloc_table
    mov r8, rax

    ; PDPT -> PD (bity 38:30)
    mov r9, r11
    shr r9, 30
    and r9, 0x1FF
    call get_or_alloc_table
    mov r8, rax

    ; PD -> PT (bity 29:21)
    mov r9, r11
    shr r9, 21
    and r9, 0x1FF
    call get_or_alloc_table
    mov r8, rax

    ; PT entry (bity 20:12)
    mov r9, r11
    shr r9, 12
    and r9, 0x1FF
    mov rax, rsi
    mov r10, ADDR_MASK
    and rax, r10
    or rax, rdx
    mov [r8 + r9 * 8], rax

    ; Odśwież TLB dla tego adresu wirtualnego
    invlpg [r11]

    pop r11
    pop r10
    pop r9
    pop r8
    pop rax
    ret

vmm_init:
    push rax
    push rsi

    ; Odczytaj aktualny CR3 z procesora
    mov rax, cr3
    mov r10, ADDR_MASK
    and rax, r10
    mov [rel vmm_pml4], rax

    lea rsi, [rel str_vmm_ok]
    call serial_print
    mov rax, [rel vmm_pml4]
    call serial_print_hex
    lea rsi, [rel str_vmm_end]
    call serial_print

    pop rsi
    pop rax
    ret