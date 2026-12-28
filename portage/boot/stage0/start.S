/* stage0 — entry point (AArch64).
 *
 * Vendored from lino739815-ai/macos-cm1406 (MIT), self-contained in this kit.
 * Diagnostic payload ONLY — it does not boot macOS (no XNU for MT8189 exists).
 *
 * Contract assumed from the previous stage (documented, not yet verified on Tarkin):
 *   x0 = physical address of the device tree blob
 *   MMU off, caches off, EL1 or EL2, one core running, stack unspecified.
 *
 * Nothing here enables anything: no MMU, no cache, no interrupt. The payload only reads
 * registers and writes text through a console the firmware already configured.
 */

    .section .text.boot, "ax"
    .global _start
_start:
    /* Mask all interrupts (DAIF) and pick a stack that lives in our own .bss. */
    msr     daifset, #0xf
    ldr     x1, =__stack_top
    mov     sp, x1

    /* Keep the device tree pointer across the call (it is x0 already). */
    bl      stage0_main

    /* stage0_main does not return; be defensive anyway. */
1:  wfi
    b       1b

/* PSCI SYSTEM_RESET. The conduit is selected at build time; SMC is the common case on
 * MediaTek Chromebooks where BL31 owns PSCI, but this is NOT verified on Tarkin.
 * Override with -DPSCI_CONDUIT_HVC=y if the device tree says "method = \"hvc\"".
 */
    .global psci_system_reset
psci_system_reset:
    /* PSCI 0.2 SYSTEM_RESET = 0x84000009 (movz lsl#16 + movk lsl#0). */
    movz    x0, #0x8400, lsl #16
    movk    x0, #9, lsl #0
#ifdef PSCI_CONDUIT_HVC
    hvc     #0
#else
    smc     #0
#endif
    ret

    .section .bss
    .align 12
__stack:
    .space  16384
    .global __stack_top
__stack_top:
