ASM = nasm
LD  = ld

ASMFLAGS = -f elf64 -I src/kernel/ -I src/boot
LDFLAGS  = -m elf_x86_64 -nostdlib -static -z max-page-size=0x1000 --no-warn-rwx-segments -T linker.ld

LIMINE_DIR = /opt/limine
ISO_DIR    = build/iso_root
KERNEL_ELF = build/kernel.elf

INITRD_SRC  = initrd_src
INITRD_TAR  = build/initrd.tar
INITRD_SRCS = $(wildcard $(INITRD_SRC)/*)

ISO_FILE   = build/duocore.iso

SRCS = $(wildcard src/kernel/*.asm)
OBJS = $(patsubst src/kernel/%.asm, build/%.o, $(SRCS))
INCS = $(wildcard src/kernel/*.inc)

all: $(ISO_FILE)

build/%.o: src/kernel/%.asm $(INCS)
	@mkdir -p build
	@printf "  AS      %s\n" $@
	@$(ASM) $(ASMFLAGS) $< -o $@

$(KERNEL_ELF): $(OBJS) linker.ld
	@printf "  LD      %s\n" $@
	@$(LD) $(LDFLAGS) $(OBJS) -o $@


$(INITRD_TAR): $(INITRD_SRCS)
	@mkdir -p $(INITRD_SRC) build
	@if [ -z "$$(ls -A $(INITRD_SRC) 2>/dev/null)" ]; then \
		printf 'hello DUOCORE\n' > $(INITRD_SRC)/lmainapp.lua; \
	fi
	@rm -f $@
	@printf "  TAR     %s\n" $@
	@tar -cf $@ -C $(INITRD_SRC) .

$(ISO_FILE): $(KERNEL_ELF) $(INITRD_TAR) src/boot/limine.conf
	@printf "  ISO     %s\n" $@
	@mkdir -p $(ISO_DIR)/boot/limine $(ISO_DIR)/EFI/BOOT
	@cp $(KERNEL_ELF) $(ISO_DIR)/boot/
	@cp $(INITRD_TAR) $(ISO_DIR)/boot/
	@cp src/boot/limine.conf $(ISO_DIR)/boot/limine/
	@cp $(LIMINE_DIR)/limine-bios.sys $(LIMINE_DIR)/limine-bios-cd.bin $(LIMINE_DIR)/limine-uefi-cd.bin $(ISO_DIR)/boot/limine/
	@cp $(LIMINE_DIR)/BOOTX64.EFI $(ISO_DIR)/EFI/BOOT/
	@xorriso -as mkisofs -quiet -b boot/limine/limine-bios-cd.bin \
		-no-emul-boot -boot-load-size 4 -boot-info-table \
		--efi-boot boot/limine/limine-uefi-cd.bin \
		-efi-boot-part --efi-boot-image --protective-msdos-label \
		$(ISO_DIR) -o $(ISO_FILE) 2>/dev/null
	@printf "  LIMINE  %s\n" $@
	@$(LIMINE_DIR)/limine bios-install --quiet $(ISO_FILE) 2>/dev/null

clean:
	@printf "  CLEAN   build/\n"
	@rm -rf build


.PHONY: all clean initrd