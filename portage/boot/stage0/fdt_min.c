/* stage0 — minimal FDT reader. See fdt_min.h for the scope.
 *
 * Vendored from lino739815-ai/macos-cm1406 (MIT), self-contained in this kit.
 */

#include "fdt_min.h"

#define FDT_MAGIC 0xd00dfeedu
#define FDT_HDR 40u

#define TOK_BEGIN 1u
#define TOK_END_NODE 2u
#define TOK_PROP 3u
#define TOK_NOP 4u
#define TOK_END 9u

#define MAX_DEPTH 8

struct node_state {
    int matched;
    int has_reg;
    uint32_t reg_off;
    uint32_t reg_len;
    const char *compat;
};

static uint32_t rd32(const void *p)
{
    const uint8_t *b = (const uint8_t *)p;
    return ((uint32_t)b[0] << 24) | ((uint32_t)b[1] << 16) | ((uint32_t)b[2] << 8) | (uint32_t)b[3];
}

static uint32_t align4u(uint32_t v)
{
    return (v + 3u) & ~3u;
}

static const uint8_t *base_of(const void *blob)
{
    return (const uint8_t *)blob;
}

int fdt_ok(const void *blob, uint32_t available)
{
    const uint8_t *b = base_of(blob);
    if (!blob || available < FDT_HDR)
        return 0;
    if (rd32(b + 0) != FDT_MAGIC)
        return 0;
    if (rd32(b + 20) < 17u) /* version */
        return 0;
    if (rd32(b + 4) > available) /* totalsize */
        return 0;
    return 1;
}

static int str_has(const char *haystack, const char *needle)
{
    if (!haystack || !needle)
        return 0;
    for (const char *h = haystack; *h;) {
        const char *a = h;
        const char *b = needle;
        while (*a && *b && *a == *b) {
            ++a;
            ++b;
        }
        if (!*b)
            return 1;
        while (*h)
            ++h;
        ++h;
    }
    return 0;
}

int fdt_find(const void *blob, const char *needle, struct fdt_match *out)
{
    const uint8_t *b = base_of(blob);
    uint32_t off_struct = rd32(b + 8);
    uint32_t off_strings = rd32(b + 12);
    uint32_t size_struct = rd32(b + 36);
    uint32_t total = rd32(b + 4);
    uint32_t a_cells = 2, s_cells = 2;
    struct node_state st[MAX_DEPTH];
    int depth = 0;
    uint32_t pos = off_struct;
    uint32_t end = off_struct + size_struct;

    if (!fdt_ok(blob, total) || end > total)
        return 0;

    fdt_root_cells(blob, &a_cells, &s_cells);

    while (pos + 4u <= end) {
        uint32_t tok = rd32(b + pos);
        pos += 4u;

        if (tok == TOK_BEGIN) {
            if (depth < MAX_DEPTH) {
                st[depth].matched = 0;
                st[depth].has_reg = 0;
                st[depth].reg_off = 0;
                st[depth].reg_len = 0;
                st[depth].compat = 0;
            }
            ++depth;
            while (pos < end && b[pos] != 0)
                ++pos;
            pos = align4u(pos + 1u);
        } else if (tok == TOK_END_NODE) {
            if (depth <= 0)
                return 0;
            --depth;
            if (depth < MAX_DEPTH && st[depth].matched) {
                int ok = 0;
                uint64_t base = 0, size = 0;
                if (st[depth].has_reg) {
                    uint32_t need = (a_cells + s_cells) * 4u;
                    if (st[depth].reg_len >= need) {
                        base = 0;
                        size = 0;
                        for (uint32_t i = 0; i < a_cells; ++i)
                            base = (base << 32) | rd32(b + st[depth].reg_off + i * 4u);
                        for (uint32_t i = 0; i < s_cells; ++i)
                            size = (size << 32) |
                                   rd32(b + st[depth].reg_off + (a_cells + i) * 4u);
                        ok = 1;
                    }
                }
                if (out) {
                    out->reg_base = base;
                    out->reg_size = size;
                    out->has_reg = ok;
                    out->compatible = st[depth].compat;
                }
                return 1;
            }
        } else if (tok == TOK_PROP) {
            uint32_t len, name_off;
            if (pos + 8u > end)
                return 0;
            len = rd32(b + pos);
            name_off = rd32(b + pos + 4u);
            pos += 8u;
            if (pos + len > end)
                return 0;
            if (depth >= 1 && depth <= MAX_DEPTH) {
                struct node_state *s = &st[depth - 1];
                const char *name = (const char *)(b + off_strings + name_off);
                if (name[0] == 'c' && name[1] == 'o' && name[2] == 'm' && name[3] == 'p') {
                    const char *s0 = (const char *)(b + pos);
                    const char *p = s0;
                    uint32_t consumed = 0;
                    while (consumed < len) {
                        if (str_has(p, needle)) {
                            s->matched = 1;
                            s->compat = p;
                            break;
                        }
                        uint32_t l = 0;
                        while (consumed + l < len && p[l])
                            ++l;
                        consumed += l + 1u;
                        p += l + 1u;
                    }
                } else if (name[0] == 'r' && name[1] == 'e' && name[2] == 'g' && name[3] == 0) {
                    s->has_reg = 1;
                    s->reg_off = pos;
                    s->reg_len = len;
                }
            }
            pos = align4u(pos + len);
        } else if (tok == TOK_NOP) {
            continue;
        } else if (tok == TOK_END) {
            break;
        } else {
            return 0;
        }
    }
    return 0;
}

void fdt_root_cells(const void *blob, uint32_t *address_cells, uint32_t *size_cells)
{
    const uint8_t *b = base_of(blob);
    uint32_t off_struct = rd32(b + 8);
    uint32_t off_strings = rd32(b + 12);
    uint32_t total = rd32(b + 4);
    uint32_t pos = off_struct;
    int depth = 0;

    *address_cells = 2;
    *size_cells = 2;

    if (!fdt_ok(blob, total))
        return;

    while (pos + 4u <= total) {
        uint32_t tok = rd32(b + pos);
        pos += 4u;
        if (tok == TOK_BEGIN) {
            ++depth;
            while (pos < total && b[pos] != 0)
                ++pos;
            pos = align4u(pos + 1u);
        } else if (tok == TOK_END_NODE) {
            --depth;
            if (depth <= 0)
                return;
        } else if (tok == TOK_PROP) {
            uint32_t len = rd32(b + pos);
            uint32_t name_off = rd32(b + pos + 4u);
            const char *name = (const char *)(b + off_strings + name_off);
            pos += 8u;
            if (depth == 1 && len >= 4u) {
                if (name[0] == '#' && name[1] == 'a')
                    *address_cells = rd32(b + pos);
                else if (name[0] == '#' && name[1] == 's')
                    *size_cells = rd32(b + pos);
            }
            pos = align4u(pos + len);
        } else if (tok == TOK_END) {
            return;
        }
    }
}

int fdt_model(const void *blob, char *dst, uint32_t dst_size)
{
    const uint8_t *b = base_of(blob);
    uint32_t off_struct = rd32(b + 8);
    uint32_t off_strings = rd32(b + 12);
    uint32_t total = rd32(b + 4);
    uint32_t pos = off_struct;
    int depth = 0;

    if (!dst || dst_size == 0)
        return 0;
    dst[0] = '\0';
    if (!fdt_ok(blob, total))
        return 0;

    while (pos + 4u <= total) {
        uint32_t tok = rd32(b + pos);
        pos += 4u;
        if (tok == TOK_BEGIN) {
            ++depth;
            while (pos < total && b[pos] != 0)
                ++pos;
            pos = align4u(pos + 1u);
        } else if (tok == TOK_END_NODE) {
            --depth;
            if (depth <= 0)
                return 0;
        } else if (tok == TOK_PROP) {
            uint32_t len = rd32(b + pos);
            uint32_t name_off = rd32(b + pos + 4u);
            const char *name = (const char *)(b + off_strings + name_off);
            pos += 8u;
            if (depth == 1 && name[0] == 'm' && name[1] == 'o' && name[2] == 'd') {
                uint32_t n = 0;
                while (n < len && (n + 1u) < dst_size && b[pos + n] != 0)
                    ++n;
                for (uint32_t k = 0; k < n; ++k)
                    dst[k] = (char)b[pos + k];
                dst[n] = '\0';
                return 1;
            }
            pos = align4u(pos + len);
        } else if (tok == TOK_END) {
            return 0;
        }
    }
    return 0;
}
