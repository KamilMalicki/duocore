global limine_hhdm_request
global limine_memmap_request
global limine_fb_request

section .limine_requests_start alloc write align=8
limine_requests_start:
    dq 0xf6b8f4b39de7d1ae, 0xfab91a6940fcb9cf, 0x785c6ed015d3e316, 0x181e920a7852b9d9

section .limine_requests alloc write align=8
limine_base_revision:
    dq 0xf9562b2d5c95a6c8, 0x6a7b384944536bdc, 2

limine_fb_request:
    dq 0xc7b1dd30df4c8b88, 0x0a82e883a194f07b
    dq 0x9d5827dcd881dd75, 0xa3148604f6fab11b
    dq 0
    dq 0


limine_hhdm_request:
    ; LIMINE_COMMON_MAGIC (16 bajtów)
    dq 0xc7b1dd30df4c8b88, 0x0a82e883a194f07b
    ; HHDM ID (16 bajtów)
    dq 0x48dcf1cb8ad2b852, 0x63984e959a98244b
    dq 0    ; +32: revision
    dq 0    ; +40: response

limine_memmap_request:
    ; LIMINE_COMMON_MAGIC (16 bajtów)
    dq 0xc7b1dd30df4c8b88, 0x0a82e883a194f07b
    ; Memmap ID (16 bajtów)
    dq 0x67cf3d9d378a806f, 0xe304acdfc50c3c62
    dq 0    ; +32: revision
    dq 0    ; +40: response

section .limine_requests_end alloc write align=8
limine_requests_end:
    dq 0xadc0e0531bb10d03, 0x9572709f31764c62