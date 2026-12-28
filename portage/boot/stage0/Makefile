# stage0 — measurement payload (self-contained in this kit).
#
# Vendored from lino739815-ai/macos-cm1406 (MIT). Diagnostic payload ONLY:
# it does NOT boot macOS (no XNU for MT8189 exists).
#
# Needs an AArch64 freestanding toolchain, for example:
#   Debian/Ubuntu : apt install gcc-aarch64-linux-gnu
#   or            : https://developer.arm.com/downloads/-/arm-gnu-toolchain-downloads
#
#   make                        # build stage0.elf and stage0.bin
#   make LOAD_ADDR=0x40080000   # override the load address
#   make PSCI_CONDUIT_HVC=1     # if the device tree says method = "hvc"
#
# Status: DEVELOPMENT. This has never been built for, or run on, Tarkin.

CROSS      ?= aarch64-linux-gnu-
CC         := $(CROSS)gcc
OBJCOPY    := $(CROSS)objcopy
LOAD_ADDR  ?= 0x40080000

CFLAGS := -std=c11 -O2 -g -Wall -Wextra -Werror \
          -ffreestanding -fno-builtin -nostdlib -mgeneral-regs-only \
          -fno-stack-protector -fno-pic -march=armv8-a -mno-outline-atomics
LDFLAGS := -nostdlib -T linker.ld -Wl,--build-id=none -Wl,--defsym=LOAD_ADDR=$(LOAD_ADDR)

ifdef PSCI_CONDUIT_HVC
CFLAGS += -DPSCI_CONDUIT_HVC
endif

OBJS := start.o main.o log.o fdt_min.o

all: stage0.bin

stage0.elf: $(OBJS) linker.ld
	$(CC) $(LDFLAGS) -o $@ $(OBJS)

stage0.bin: stage0.elf
	$(OBJCOPY) -O binary $< $@
	@printf 'built %s (%s bytes), load address %s\n' "$@" "$(wc -c < $@)" "$(LOAD_ADDR)"

%.o: %.c
	$(CC) $(CFLAGS) -c -o $@ $<

%.o: %.S
	$(CC) $(CFLAGS) -c -o $@ $<

clean:
	rm -f *.o stage0.elf stage0.bin

.PHONY: all clean
