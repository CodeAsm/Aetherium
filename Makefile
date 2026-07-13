# This Makefile compiles the kernel for the Aetherium Hypervisor.
# It also builds a disk image containing the kernel.
# Toolchain
CC = clang
LD = ld.lld
OBJCOPY = llvm-objcopy
DD := dd
MKFS := mkfs.vfat
MCOPY := mcopy
QEMU := qemu-system-x86_64
QEMU_CPU = host
OVMF = /usr/share/OVMF/x64/OVMF.4m.fd
# OVMF is needed for uefi booting qemu. 

# Paths
BUILD_DIR = build
KERNEL_SRC = main.c
LINKER_SCRIPT = linker.ld

# Source and object files
SRCS = $(KERNEL_SRC) $(shell find include -type f -name '*.c') $(shell find drivers -type f -name '*.c')
SRCS += $(shell find monitor -type f -name '*.c')
OBJS = $(patsubst %.c,$(BUILD_DIR)/%.o,$(SRCS))

# Output files
KERNEL_ELF = $(BUILD_DIR)/aetherium.elf
KERNEL_BIN = $(BUILD_DIR)/aetherium.bin
CONFIG_FILE = $(BUILD_DIR)/config.cfg
EXTRA_CFLAGS ?=
BOOTX64_EFI := $(BUILD_DIR)/BOOTX64.EFI
AETHERIUM_DISK := $(BUILD_DIR)/aetherium.img

AETHERIUM_VERSION ?= $(shell git describe --tags --always --dirty 2>/dev/null || echo 0.1)
# Compiler flags
BASE_CFLAGS = -target x86_64-elf \
		 -g -O0 \
         -ffreestanding \
         -fno-stack-protector \
         -fno-stack-check \
         -mno-red-zone \
		 -Wall -Wextra \
		 -I. \
		 -I./include \
		 -I./include/helper \
		 -I./drivers
CFLAGS ?=
override CFLAGS += $(BASE_CFLAGS) $(EXTRA_CFLAGS) -DAETHERIUM_VERSION=\"$(AETHERIUM_VERSION)\"

# Linker flags
LDFLAGS = -T $(LINKER_SCRIPT)

.PHONY: all clean

all: $(KERNEL_BIN) aetherium-disk

$(BUILD_DIR)/%.o: %.c
	@mkdir -p $(dir $@)
	$(CC) $(CFLAGS) -c $< -o $@

$(KERNEL_ELF): $(OBJS) $(LINKER_SCRIPT)
	$(LD) $(LDFLAGS) $(OBJS) -o $(KERNEL_ELF)

$(KERNEL_BIN): $(KERNEL_ELF)
	$(OBJCOPY) -O binary $(KERNEL_ELF) $(KERNEL_BIN)

$(CONFIG_FILE): config.cfg
	@mkdir -p $(BUILD_DIR)
	cp config.cfg $(CONFIG_FILE)

$(BOOTX64_EFI): $(CONFIG_FILE)
	@mkdir -p $(BUILD_DIR)/image-aetherium/EFI/BOOT
	$(MAKE) -C external/NABL
	cp external/NABL/build/BOOTX64.EFI $(BOOTX64_EFI)

aetherium-disk: $(BOOTX64_EFI) $(KERNEL_BIN)
	cp $(BOOTX64_EFI) $(BUILD_DIR)/image-aetherium/EFI/BOOT/
	cp $(KERNEL_BIN) $(BUILD_DIR)/image-aetherium/aetherium.bin
	if [ -f $(BUILD_DIR)/config.cfg ]; then cp $(BUILD_DIR)/config.cfg $(BUILD_DIR)/image-aetherium/config.cfg; fi
	$(DD) if=/dev/zero of=$(AETHERIUM_DISK) bs=1M count=64
	@echo "Creating vfat filesystem for aetherium..."
	@$(MKFS) $(AETHERIUM_DISK) 2>/dev/null || echo "Note: mkfs.vfat may need installation"
	@echo "Populating disk image for aetherium..."
	@$(MCOPY) -i $(AETHERIUM_DISK) -s $(BUILD_DIR)/image-aetherium/* :: 2>/dev/null || echo "Note: mcopy failed"

run: aetherium-disk
	@echo "Running aetherium..."
	$(QEMU) \
		-bios $(OVMF) \
		-cpu $(QEMU_CPU) -enable-kvm \
		-drive format=raw,file=$(AETHERIUM_DISK) \
		-serial stdio

debug: aetherium-disk $(BOOTX64_DEBUG)
	@echo "Running aetherium in debug mode..."
	$(QEMU) \
		-bios $(OVMF) \
		-cpu $(QEMU_CPU) -enable-kvm \
		-drive format=raw,file=$(AETHERIUM_DISK) \
		-serial stdio \
		-s -S
clean:
	rm -rf $(BUILD_DIR) 