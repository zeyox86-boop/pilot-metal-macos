/* stage0 — measurement payload for the ASUS Chromebook CM14 (google,tarkin).
 *
 * Vendored from lino739815-ai/macos-cm1406 (MIT), self-contained in this kit.
 * Diagnostic payload ONLY — it does not boot macOS (no XNU for MT8189 exists).
 *
 * What it does (and nothing else):
 *   1. read CurrentEL, MIDR, ID_AA64* registers, counter frequency;
 *   2. read the device tree passed by the previous stage: model, /memory,
 *      interrupt-controller, serial, reserved-memory/ramoops;
 *   3. emit a MMAC1 log on the first available channel:
 *        - a UART already configured by the firmware (8250/16550 or PL011), or
 *        - the tail of the ramoops region declared in the device tree;
 *   4. reset the machine through PSCI (conduit taken from the device tree "method").
 *
 * It does NOT: load a kernel, write to storage, touch the firmware, or enable anything.
 */

#include <stdint.h>

#include "fdt_min.h"
#include "log.h"

extern void psci_system_reset(void);

/* ------------------------------------------------------------------ sysregs */

static inline uint64_t read_current_el(void)
{
    uint64_t v;
    __asm__ volatile("mrs %0, CurrentEL" : "=r"(v));
    return (v >> 2) & 3u;
}

#define READ_SYSREG(name, reg)                 \
    static inline uint64_t name(void)          \
    {                                          \
        uint64_t v;                            \
        __asm__ volatile("mrs %0, " reg : "=r"(v)); \
        return v;                              \
    }

READ_SYSREG(read_midr, "midr_el1")
READ_SYSREG(read_mpidr, "mpidr_el1")
READ_SYSREG(read_isar0, "id_aa64isar0_el1")
READ_SYSREG(read_isar1, "id_aa64isar1_el1")
READ_SYSREG(read_pfr0, "id_aa64pfr0_el1")
READ_SYSREG(read_pfr1, "id_aa64pfr1_el1")
READ_SYSREG(read_mmfr0, "id_aa64mmfr0_el1")
READ_SYSREG(read_cntfrq, "cntfrq_el0")

/* ------------------------------------------------------------------- output */

struct console {
    uintptr_t base;
    int kind; /* 0 = none, 1 = 8250/16550 (LSR at +5), 2 = PL011 (FR at +0x18) */
};

static void console_putc(const struct console *c, char ch)
{
    volatile uint8_t *p8;
    volatile uint32_t *p32;

    if (c->kind == 1) {
        p8 = (volatile uint8_t *)c->base;
        /* Wait (bounded) for the transmit holding register to be empty. */
        for (int i = 0; i < 1000000 && !(((volatile uint8_t *)c->base)[5] & 0x20); ++i)
            ;
        *p8 = (uint8_t)ch;
    } else if (c->kind == 2) {
        p32 = (volatile uint32_t *)c->base;
        for (int i = 0; i < 1000000 && (p32[6] & (1u << 5)); ++i)
            ;
        p32[0] = (uint32_t)(uint8_t)ch;
    }
}

static void console_write(const struct console *c, const char *text)
{
    if (c->kind == 0)
        return;
    while (*text)
        console_putc(c, *text++);
}

/* Copy the log into the tail of the ramoops region, which the next ChromeOS boot can
 * read through /sys/fs/pstore. The tail is used on purpose: a previous crash record is
 * left alone unless the region is tiny. */
static int ramoops_emit(const struct fdt_match *ramoops)
{
    static const char magic[6] = {'M', 'M', 'A', 'C', '1', '\n'};
    volatile uint8_t *dst;
    uint64_t slot;
    const char *src = log_data();
    uint64_t len = log_len();

    if (!ramoops->has_reg || ramoops->reg_size < 0x2000)
        return 0;
    slot = ramoops->reg_base + ramoops->reg_size - 0x1000;
    dst = (volatile uint8_t *)(uintptr_t)slot;
    if (!dst)
        return 0;
    for (int i = 0; i < 6; ++i)
        dst[i] = (uint8_t)magic[i];
    if (len > 0xFF0)
        len = 0xFF0;
    for (uint64_t i = 0; i < len; ++i)
        dst[6 + i] = (uint8_t)src[i];
    dst[6 + len] = 0;
    return 1;
}

/* --------------------------------------------------------------------- main */

void stage0_main(uint64_t dtb, uint64_t unused)
{
    static char buffer[8192];
    static char model[64];
    struct fdt_match memory, gic, uart, ramoops;
    struct console console = {0, 0};
    uint32_t a_cells, s_cells;

    (void)unused;

    log_init(buffer, sizeof buffer);
    log_raw("MMAC1 stage0\n");

    log_kv_dec("current_el", read_current_el());
    log_kv_hex("dtb", dtb);
    log_kv_hex("midr", read_midr());
    log_kv_hex("mpidr", read_mpidr());
    log_kv_hex("id_aa64isar0", read_isar0());
    log_kv_hex("id_aa64isar1", read_isar1());
    log_kv_hex("id_aa64pfr0", read_pfr0());
    log_kv_hex("id_aa64pfr1", read_pfr1());
    log_kv_hex("id_aa64mmfr0", read_mmfr0());
    log_kv_dec("cntfrq", read_cntfrq());

    if (!fdt_ok((const void *)(uintptr_t)dtb, 0x200000)) {
        log_kv_str("fdt", "invalid-or-absent");
        log_end();
        console_write(&console, log_data());
        psci_system_reset();
        for (;;)
            ;
    }

    fdt_root_cells((const void *)(uintptr_t)dtb, &a_cells, &s_cells);
    log_kv_dec("dt_address_cells", a_cells);
    log_kv_dec("dt_size_cells", s_cells);

    if (fdt_model((const void *)(uintptr_t)dtb, model, sizeof model))
        log_kv_str("model", model);

    if (fdt_find((const void *)(uintptr_t)dtb, "memory", &memory) && memory.has_reg) {
        log_kv_hex("memory_base", memory.reg_base);
        log_kv_hex("memory_size", memory.reg_size);
    } else {
        log_kv_str("memory", "not-found");
    }

    if (fdt_find((const void *)(uintptr_t)dtb, "interrupt-controller", &gic)) {
        log_kv_str("irq_controller", gic.compatible ? gic.compatible : "(unnamed)");
        if (gic.has_reg)
            log_kv_hex("irq_base", gic.reg_base);
    } else if (fdt_find((const void *)(uintptr_t)dtb, "gic", &gic)) {
        log_kv_str("irq_controller", gic.compatible ? gic.compatible : "(unnamed)");
    } else {
        log_kv_str("irq_controller", "not-found");
    }

    if (fdt_find((const void *)(uintptr_t)dtb, "pl011", &uart) && uart.has_reg) {
        console.base = (uintptr_t)uart.reg_base;
        console.kind = 2;
        log_kv_str("uart", "pl011");
        log_kv_hex("uart_base", uart.reg_base);
    } else if ((fdt_find((const void *)(uintptr_t)dtb, "ns16550", &uart) ||
                fdt_find((const void *)(uintptr_t)dtb, "8250", &uart)) &&
               uart.has_reg) {
        console.base = (uintptr_t)uart.reg_base;
        console.kind = 1;
        log_kv_str("uart", "16550");
        log_kv_hex("uart_base", uart.reg_base);
    } else {
        log_kv_str("uart", "not-found");
    }

    if (fdt_find((const void *)(uintptr_t)dtb, "ramoops", &ramoops) && ramoops.has_reg) {
        log_kv_hex("ramoops_base", ramoops.reg_base);
        log_kv_hex("ramoops_size", ramoops.reg_size);
    } else {
        log_kv_str("ramoops", "not-found");
    }

    log_kv_dec("log_bytes", log_len());
    log_kv_dec("log_overflow", (uint64_t)log_overflowed());
    log_end();

    console_write(&console, log_data());
    ramoops_emit(&ramoops);

    psci_system_reset();
    for (;;)
        __asm__ volatile("wfi");
}
