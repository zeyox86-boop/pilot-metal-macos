/* stage0 — log buffer implementation (no libc, no allocation).
 *
 * Vendored from lino739815-ai/macos-cm1406 (MIT), self-contained in this kit.
 */

#include "log.h"

static char *g_buf;
static size_t g_cap;
static size_t g_len;
static int g_overflow;

void log_init(char *buffer, size_t capacity)
{
    g_buf = buffer;
    g_cap = capacity;
    g_len = 0;
    g_overflow = 0;
    if (g_cap)
        g_buf[0] = '\0';
}

static void put(char c)
{
    if (g_len + 1 >= g_cap) {
        g_overflow = 1;
        return;
    }
    g_buf[g_len++] = c;
    g_buf[g_len] = '\0';
}

void log_raw(const char *text)
{
    if (!text)
        return;
    while (*text)
        put(*text++);
}

static void put_hex(uint64_t value, int digits)
{
    static const char hex[] = "0123456789abcdef";
    for (int i = digits - 1; i >= 0; --i)
        put(hex[(value >> (i * 4)) & 0xf]);
}

static void put_dec(uint64_t value)
{
    char tmp[21];
    int n = 0;
    if (value == 0) {
        put('0');
        return;
    }
    while (value && n < (int)sizeof(tmp)) {
        tmp[n++] = (char)('0' + (value % 10u));
        value /= 10u;
    }
    while (n--)
        put(tmp[n]);
}

void log_kv_str(const char *key, const char *value)
{
    log_raw(key);
    put('=');
    log_raw(value ? value : "(null)");
    put('\n');
}

void log_kv_hex(const char *key, uint64_t value)
{
    log_raw(key);
    log_raw("=0x");
    put_hex(value, 16);
    put('\n');
}

void log_kv_dec(const char *key, uint64_t value)
{
    log_raw(key);
    put('=');
    put_dec(value);
    put('\n');
}

void log_end(void)
{
    log_raw("END\n");
}

const char *log_data(void) { return g_buf ? g_buf : ""; }
size_t log_len(void) { return g_len; }
int log_overflowed(void) { return g_overflow; }
