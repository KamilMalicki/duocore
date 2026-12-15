section .limine_requests_start
limine_requests_start:
    dq 0xf6b8f4b39de7d1ae, 0xfab91a6940fcb9cf, 0x785c6ed015d3e316, 0x181e920a7852b9d9

section .limine_requests
limine_base_revision:
    dq 0xf9562b2d5c95a6c8, 0x6a7b384944536bdc, 2

section .limine_requests_end
limine_requests_end:
    dq 0xadc0e0531bb10d03, 0x9572709f31764c62