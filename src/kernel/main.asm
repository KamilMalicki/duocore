bits 64
%include "limine.inc"

extern serial_init
extern serial_print
extern serial_print_dec
extern serial_print_hex

extern cpu_init
extern cpu_print_info
extern mem_init
extern fb_init
extern rtc_init
extern speaker_beep
extern pci_init
extern gdt_init
extern idt_init
extern pic_init
extern pmm_init
extern pmm_alloc_frame
extern pmm_free_frame
extern vmm_init
extern vmm_map_page
extern vmm_pml4
extern tss_init
extern sched_init
extern kbd_init
extern initrd_init

global stack_top

section .rodata
    version:              db "0.1.0", 13, 10, 0
    msg:                  db  13, 10, "Welcome in DUO-CORE ", 13, 10, "Written by Kamil Malicki", 13, 10, "Github: https://github.com/KamilMalicki/DuoCore", 13, 10, 0
    str_pmm_t1:           db "PMM Test: alloc A = ", 0
    str_pmm_t2:           db "PMM Test: alloc B = ", 0
    str_pmm_t3:           db "PMM Test: free A", 13, 10, 0
    str_pmm_t4:           db "PMM Test: alloc C = ", 0
    str_nl:               db 13, 10, 0

section .bss
align 16
stack_bottom: resb 16384
stack_top:

section .text
global _start

_start:
    mov rsp, stack_top
    xor rbp, rbp

    call serial_init

    
    lea rsi, [rel msg]
    call serial_print
    lea rsi, [rel version]
    call serial_print   ; PART 1    [HELLO AND VERSION]
    call gdt_init       ; PART 8    [GDT]
    call tss_init       ; PART 13   [TSS]
    call idt_init       ; PART 9    [IDT]
    call pic_init       ; PART 10   [PIC]
    call kbd_init       ; PART 14   [KBD]
    call cpu_init       ; PART 2    [CPU]
    call cpu_print_info ; PRINTING CPU INFORMATION BECAUSE I DIDNT MAKE IT IN ONE FUNCTION
    call mem_init       ; PART 3    [MEMORY]
    call fb_init        ; PART 4    [FB/GPU]
    call rtc_init       ; PART 5    [RTC REAL TIME CLOCK]
    call speaker_beep   ; PART 6    [BEEP]
    call pci_init       ; PART 7    [PCI]
    call pmm_init       ; PART 11   [PMM]
    call vmm_init       ; PART 12   [VMM]
    call sched_init
    call initrd_init

    extern enter_ring3
    call enter_ring3

.halt:
    cli
    hlt
    jmp .halt