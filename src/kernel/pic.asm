bits 64

extern idt_set_gate
extern serial_print

global pic_init
global pit_ticks

section .rodata
    str_pic_ok: db "PIC/PIT: remapped (IRQ 0..15 -> 32..47, timer=100Hz)", 13, 10, 0

section .bss
    pit_ticks: resq 1

section .text

; Handler dla IRQ0 (wektor 32 - Timer PIT)
irq0_handler:
    push rax

    inc qword [rel pit_ticks]

    ; Wyślij EOI (End Of Interrupt) do Master PIC
    mov al, 0x20
    out 0x20, al

    pop rax
    iretq

pic_init:
    push rax
    push rdi
    push rsi

    ; --- 1. Remap Master PIC (0x20/0x21) i Slave PIC (0xA0/0xA1) ---
    ; ICW1: start inicjalizacji (0x11)
    mov al, 0x11
    out 0x20, al
    out 0xA0, al

    ; ICW2: offsety wektorów w IDT
    mov al, 0x20            ; Master IRQ 0..7 -> wektory 32..39
    out 0x21, al
    mov al, 0x28            ; Slave  IRQ 8..15 -> wektory 40..47
    out 0xA1, al

    ; ICW3: połączenie kaskadowe (IRQ2)
    mov al, 0x04            ; Master: Slave podpięty pod linię 2 (bit 2)
    out 0x21, al
    mov al, 0x02            ; Slave: ID kaskady = 2
    out 0xA1, al

    ; ICW4: tryb 8086
    mov al, 0x01
    out 0x21, al
    out 0xA1, al

    ; Maski: odblokuj TYLKO IRQ0 (Timer), resztę zamaskuj (1 = wyłączone)
    mov al, 0xFE            ; 11111110b (bit 0 = 0 -> IRQ0 włączony)
    out 0x21, al
    mov al, 0xFF            ; wszystkie na Slave wyłączone
    out 0xA1, al

    ; --- 2. Zarejestruj IRQ0 w IDT pod wektorem 32 ---
    mov dil, 32
    lea rsi, [rel irq0_handler]
    call idt_set_gate

    ; --- 3. Ustaw PIT Channel 0 na 100 Hz (1193180 / 100 = 11931) ---
    mov al, 0x36            ; Channel 0, lobyte/hibyte, rate generator
    out 0x43, al
    mov ax, 11931
    out 0x40, al            ; młodszy bajt
    mov al, ah
    out 0x40, al            ; starszy bajt

    ; Włącz przerwania sprzętowe!
    sti

    lea rsi, [rel str_pic_ok]
    call serial_print

    pop rsi
    pop rdi
    pop rax
    ret