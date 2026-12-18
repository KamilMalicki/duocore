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

; Ustawia bit (zajmuje ramkę)
; Wejście: rax = numer ramki (0..MAX_FRAMES-1)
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

; Czyści bit (zwalnia ramkę)
; Wejście: rax = numer ramki (0..MAX_FRAMES-1)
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

; Zwalnia jedną stronę fizyczną
; Wejście: rdi = adres fizyczny (wyrównany do 4096)
pmm_free_frame:
    push rax
    mov rax, rdi
    shr rax, 12                 ; adres / 4096 = numer ramki
    cmp rax, MAX_FRAMES
    jae .done
    call bitmap_clear
    inc qword [rel pmm_free_frames]
.done:
    pop rax
    ret

; Alokuje jedną wolną stronę fizyczną (4 KB)
; Wyjście: rax = adres fizyczny strony (lub 0 jeśli brak pamięci)
pmm_alloc_frame:
    push rbx
    push rcx
    push rdx
    push rsi

    lea rsi, [rel pmm_bitmap]
    xor rbx, rbx                ; indeks bajtu (0..BITMAP_BYTES-1)

.byte_loop:
    cmp rbx, BITMAP_BYTES
    jge .oom

    mov al, [rsi + rbx]
    cmp al, 0xFF                ; jeśli wszystkie 8 bitów = 1, bajt pełny
    je .next_byte

    ; Znajdź pierwszy wyzerowany bit (0..7)
    xor rcx, rcx
.bit_loop:
    cmp rcx, 8
    jge .next_byte
    bt eax, ecx                 ; sprawdź bit ecx w eax
    jnc .found                  ; Carry=0 oznacza bit wolny!
    inc rcx
    jmp .bit_loop

.found:
    mov rax, rbx
    shl rax, 3                  ; rbx * 8
    add rax, rcx                ; numer ramki
    call bitmap_set             ; oznacz jako zajętą
    dec qword [rel pmm_free_frames]
    shl rax, 12                 ; numer ramki * 4096 = adres fizyczny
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

    ; 1. Wypełnij całą bitmapę jedynkami (wszystko zajęte)
    lea rdi, [rel pmm_bitmap]
    mov rcx, BITMAP_BYTES / 8
    mov rax, -1                 ; 0xFFFFFFFFFFFFFFFF
    rep stosq

    mov qword [rel pmm_free_frames], 0

    ; 2. Pobierz mapę pamięci z Limine
    mov rax, [rel limine_memmap_request + 40]
    test rax, rax
    jz .end

    mov r12, [rax + 8]          ; entry_count
    mov r13, [rax + 16]         ; entries (tablica wskaźników)
    xor r14, r14                ; i = 0

.entry_loop:
    cmp r14, r12
    jge .finish

    mov rbx, [r13 + r14 * 8]    ; wskaźnik do limine_memmap_entry
    mov rcx, [rbx + 16]         ; type
    test rcx, rcx               ; 0 == LIMINE_MEMMAP_USABLE
    jnz .next_entry

    mov rax, [rbx + 0]          ; base
    mov rdx, [rbx + 8]          ; length
    add rdx, rax                ; end = base + length

    ; Przejdź po stronach 4 KB w tym regionie
.page_loop:
    cmp rax, rdx
    jae .next_entry

    push rax
    shr rax, 12                 ; numer ramki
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
    ; 3. Zawsze zablokuj stronę 0x0 (NULL)
    xor rax, rax
    call bitmap_set

    ; Wypisz podsumowanie na COM1
    lea rsi, [rel str_pmm_hdr]
    call serial_print

    mov rax, [rel pmm_free_frames]
    call serial_print_dec

    lea rsi, [rel str_pmm_kb]
    call serial_print

    mov rax, [rel pmm_free_frames]
    shr rax, 8                  ; (frames * 4 KB) / 1024 KB = frames / 256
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