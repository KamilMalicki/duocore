bits 64

global speaker_beep

section .text

speaker_beep:
    push rax
    push rcx

    mov al, 0xB6
    out 0x43, al

    mov ax, 1193        
    out 0x42, al       
    mov al, ah
    out 0x42, al        

    in al, 0x61
    or al, 0x03
    out 0x61, al

    mov rcx, 20000000
.wait:
    dec rcx
    jnz .wait

    in al, 0x61
    and al, 0xFC
    out 0x61, al

    pop rcx
    pop rax
    ret