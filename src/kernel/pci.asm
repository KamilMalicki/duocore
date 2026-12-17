bits 64

extern serial_print
extern serial_print_hex
extern serial_print_dec

global pci_init

section .rodata
    str_pci_hdr:    db "PCI Devices:", 13, 10, 0
    str_pci_item:   db "  PCI ", 0
    str_colon:      db ":", 0
    str_dot:        db ".0 ", 0
    str_vendor:     db "Vendor=", 0
    str_device:     db " Device=", 0
    str_class:      db " Class=", 0
    str_nl:         db 13, 10, 0

section .text

; Pomocnicza: czyta 32-bitowy rejestr z PCI Configuration Space
; Wejście:
;   r12 = bus (0..255)
;   r13 = slot (0..31)
;   r14 = func (0..7)
;   r15 = offset (wyrównany do 4 bajtów, np. 0x00, 0x08)
; Wyjście:
;   eax = 32-bitowa wartość z portu 0xCFC
pci_read_config:
    push rdx

    mov eax, 0x80000000         ; bit 31 = Enable Bit

    mov edx, r12d               ; bus << 16
    shl edx, 16
    or eax, edx

    mov edx, r13d               ; slot << 11
    shl edx, 11
    or eax, edx

    mov edx, r14d               ; func << 8
    shl edx, 8
    or eax, edx

    mov edx, r15d               ; offset & 0xFC
    and edx, 0xFC
    or eax, edx

    mov dx, 0xCF8
    out dx, eax                 ; wyślij adres

    mov dx, 0xCFC
    in eax, dx                  ; odczytaj dane

    pop rdx
    ret

pci_init:
    push rax
    push rbx
    push rcx
    push rdx
    push rsi
    push r12
    push r13
    push r14
    push r15

    lea rsi, [rel str_pci_hdr]
    call serial_print

    xor r12, r12                ; bus = 0
    xor r13, r13                ; slot = 0
    xor r14, r14                ; func = 0

.slot_loop:
    cmp r13, 32
    jge .done

    xor r15, r15
    call pci_read_config

    cmp ax, 0xFFFF             
    je .next_slot

    mov ebx, eax               

    mov r15, 0x08
    call pci_read_config
    mov ecx, eax                

    lea rsi, [rel str_pci_item]
    call serial_print

    mov rax, r12                ; bus
    call serial_print_dec
    lea rsi, [rel str_colon]
    call serial_print

    mov rax, r13                ; slot
    call serial_print_dec
    lea rsi, [rel str_dot]
    call serial_print

    ; Vendor ID
    lea rsi, [rel str_vendor]
    call serial_print
    movzx rax, bx
    call serial_print_hex

    ; Device ID
    lea rsi, [rel str_device]
    call serial_print
    mov eax, ebx
    shr eax, 16
    movzx rax, ax
    call serial_print_hex

    ; Class Code
    lea rsi, [rel str_class]
    call serial_print
    mov eax, ecx
    shr eax, 24
    movzx rax, al
    call serial_print_hex

    lea rsi, [rel str_nl]
    call serial_print

.next_slot:
    inc r13
    jmp .slot_loop

.done:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rsi
    pop rdx
    pop rcx
    pop rbx
    pop rax
    ret