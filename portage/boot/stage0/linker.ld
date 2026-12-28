/* stage0 link script.
 *
 * Vendored from lino739815-ai/macos-cm1406 (MIT), self-contained in this kit.
 *
 * The load address MUST match whatever the packaging step puts in the FIT/kernel
 * header. 0x40080000 is a placeholder chosen to mirror the address Pectin uses for its
 * EL2 shim on Raspberry Pi; it has no meaning on Tarkin until the memory map has been
 * measured (see macos-cm1406 docs/HARDWARE.md §5). Override with:
 *
 *   make LOAD_ADDR=0x........
 */
LOAD_ADDR = 0x40080000;

ENTRY(_start)

SECTIONS
{
    . = LOAD_ADDR;

    .text : {
        *(.text.boot)
        *(.text*)
    }

    .rodata : {
        *(.rodata*)
    }

    .data : {
        *(.data*)
    }

    .bss (NOLOAD) : {
        __bss_start = .;
        *(.bss*)
        *(COMMON)
        . = ALIGN(16);
        __bss_end = .;
    }

    /DISCARD/ : {
        *(.comment)
        *(.note*)
        *(.eh_frame*)
    }
}
