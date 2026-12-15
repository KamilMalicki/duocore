FROM alpine:latest

RUN apk add --no-cache nasm binutils gcc musl-dev make xorriso git && \
    git clone https://github.com/limine-bootloader/limine.git --branch=v8.x-binary --depth=1 /opt/limine && \
    make -C /opt/limine

WORKDIR /src