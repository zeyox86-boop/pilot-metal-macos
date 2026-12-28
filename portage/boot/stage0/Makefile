# stage0 — measurement payload (self-contained in this kit).
#
# Vendored from lino739815-ai/macos-cm1406 (MIT). Diagnostic payload ONLY:
# it does NOT boot macOS (no XNU for MT8189 exists). It boots as a payload,
# measures the platform, logs, and resets via PSCI.
#
# Toolchain (auto-detected):
#   - Zig on PATH (zig cc)            -> used first (cross AArch64, no aarch64-gcc needed)
#   - else aarch64-linux-gnu-gcc      -> used
# Needs: zig  OR  gcc-aarch64-linux-gnu (Debian/Ubuntu: apt install gcc-aarch64-linux-gnu)
#
#   make                        # build stage0.elf and stage0.bin
#   make LOAD_ADDR=0x40080000   # override (applied to linker.ld via sed)
#   make PSCI_CONDUIT_HVC=1     # if the device tree says method = "hvc"
#
# Status: DEVELOPMENT. Never executed on Tarkin.

LOAD_ADDR  ?= 0x40080000

# --- toolchain detection ---
ifneq ($(shell command -v zig 2>/dev/null),)
    CC       := zig cc
    OBJCOPY  := zig objcopy
    TCFLAGS  := -target aarch64-linux-gnu -mcpu=neoverse_v3
else
    CROSS    ?= aarch64-linux-gnu-
    CC       := $(CROSS)gcc
    OBJCOPY  := $(CROSS)objcopy
    TCFLAGS  :=
endif

CFLAGS := -std=c11 -O2 -g -Wall -Wextra \
          -ffreestanding -fno-builtin -nostdlib -mgeneral-regs-only \
          -fno-stack-protector -fno-pic -march=armv8-a -mno-outline-atomics \
          $(TCFLAGS)
LDFLAGS := -nostdlib -T linker.ld -Wl,--build-id=none $(TCFLAGS)

ifdef PSCI_CONDUIT_HVC
CFLAGS += -DPSCI_CONDUIT_HVC
endif

OBJS := start.o main.o log.o fdt_min.o

all: stage0.bin

stage0.elf: $(OBJS) linker.ld
	$(CC) $(LDFLAGS) -o $@ $(OBJS)

stage0.bin: stage0.elf
	$(OBJCOPY) -O binary $< $@
	@printf 'built %s (%s bytes), load address %s\n' "$@" "$$(wc -c < $@)" "$(LOAD_ADDR)"

%.o: %.c
	$(CC) $(CFLAGS) -c -o $@ $<

%.o: %.S
	$(CC) $(CFLAGS) -c -o $@ $<

clean:
	rm -f *.o stage0.elf stage0.bin

.PHONY: all clean
