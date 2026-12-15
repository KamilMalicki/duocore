ASM = nasm
LD  = ld

ASMFLAGS = -f elf64
LDFLAGS  = -m elf_x86_64 -nostdlib -static -z max-page-size=0x1000 -T src/kernel/linker.ld

LIMINE_DIR = /opt/limine
ISO_DIR    = build/iso_root
KERNEL_ELF = build/kernel.elf
ISO_FILE   = build/duocore.iso

all: $(ISO_FILE)

build/main.o: src/kernel/main.asm
	@mkdir -p build
	@printf "  AS      %s\n" $@
	@$(ASM) $(ASMFLAGS) $< -o $@

$(KERNEL_ELF): build/main.o src/kernel/linker.ld
	@printf "  LD      %s\n" $@
	@$(LD) $(LDFLAGS) build/main.o -o $@

$(ISO_FILE): $(KERNEL_ELF) src/boot/limine.conf
	@printf "  ISO     %s\n" $@
	@mkdir -p $(ISO_DIR)/boot/limine $(ISO_DIR)/EFI/BOOT
	@cp $(KERNEL_ELF) $(ISO_DIR)/boot/
	@cp src/boot/limine.conf $(ISO_DIR)/boot/limine/
	@cp $(LIMINE_DIR)/limine-bios.sys $(LIMINE_DIR)/limine-bios-cd.bin $(LIMINE_DIR)/limine-uefi-cd.bin $(ISO_DIR)/boot/limine/
	@cp $(LIMINE_DIR)/BOOTX64.EFI $(ISO_DIR)/EFI/BOOT/
	@xorriso -as mkisofs -quiet -b boot/limine/limine-bios-cd.bin \
		-no-emul-boot -boot-load-size 4 -boot-info-table \
		--efi-boot boot/limine/limine-uefi-cd.bin \
		-efi-boot-part --efi-boot-image --protective-msdos-label \
		$(ISO_DIR) -o $(ISO_FILE)
	@printf "  LIMINE  %s\n" $@
	@$(LIMINE_DIR)/limine bios-install --quiet $(ISO_FILE)

clean:
	@printf "  CLEAN   build/\n"
	@rm -rf build