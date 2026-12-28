/* stage0 — log buffer interface (no libc, no allocation).
 *
 * Vendored from lino739815-ai/macos-cm1406 (MIT), self-contained in this kit.
 */
#pragma once

#include <stddef.h>
#include <stdint.h>

void log_init(char *buffer, size_t capacity);
void log_raw(const char *text);
void log_kv_str(const char *key, const char *value);
void log_kv_hex(const char *key, uint64_t value);
void log_kv_dec(const char *key, uint64_t value);
void log_end(void);

const char *log_data(void);
size_t log_len(void);
int log_overflowed(void);
