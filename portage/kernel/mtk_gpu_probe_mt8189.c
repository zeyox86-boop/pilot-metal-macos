/*
 * mtk_gpu_probe_mt8189.c — Probe GPU Mali-G57 MC2 sur MT8189 (CM1406), avant MappleGPU.
 *
 * [EXPÉRIMENTAL] — squelette inspiré de mtk_gpu_probe.c (MT6781). Aucune valeur MT8189
 * n'est valide : toutes les adresses/offsets sont des TODO à remplir depuis le DT
 * Tarkin et clk-mt8189.c. Ne pas compiler ni exécuter tant que ces valeurs sont inconnues.
 *
 * But : lire l'identité GPU (GPU_ID, SHADER_PRESENT), vérifier les rails/clocks laissés
 * par le preloadeur (depthcharge/TF-A), puis allumer les domains MFG pour le bring-up.
 * Écrire aucun rail PMIC au début : rester sur ce que le preloadeur a laissé
 * (stratégie mp_gpu_lkrails=1), pour rester réversible.
 */
#include <stdint.h>
#include <string.h>
#include <kern/clock.h>
#include <kern/misc_protos.h>
#include <machine/machine_routines.h>
#include <pexpert/pexpert.h>
#include "mapple_gpu_mt8189_cfg.h"

#if DEVELOPMENT || DEBUG
extern int mtk_pwrap_read(uint32_t addr, uint32_t *value);   /* MTKPwrap MT8189 à porter */
extern void delay(int usec);

/* TODO: ces adresses sont des placeholders MT6781 — à remplacer par les MT8189. */
static inline uint32_t rd(uint64_t pa) { return ml_phys_read_word_64(pa); }
static inline void wr(uint64_t pa, uint32_t v) { ml_phys_write_word_64(pa, v); }

#define MALI        MT8189_MMIO_MALI     /* TODO */
#define MFGCFG      MT8189_MMIO_MFGCFG   /* TODO */
#define SPM         MT8189_MMIO_SPM      /* TODO */
#define TOPCK       MT8189_MMIO_TOPCK    /* TODO */
#define APMIXED     MT8189_MMIO_APMIXED  /* TODO */
#define INFRA       MT8189_MMIO_INFRA    /* TODO */

#define GPU_ID        0x000
#define GPU_IRQ_RAWSTAT 0x020
#define SHADER_PRESENT 0x100

/* Identité attendue : Mali-G57 MC2, Valhall arch 9.0.9 (même IP que MT6781). */
#define GPU_ID_G57_MC2 MT8189_GPU_ID_G57_MC2

/* TODO: bit des domains MFG, masques de statut, bits PWR_ON/ISO/CLK_DIS/RST_B/SRAM_PDN
 * sur MT8189 (modèle MT6781 : bit 2+n dans PWR_STATUS). */

static int gProbe = -1;

#define SAY(...) do { \
    int n_ = snprintf(*p, (size_t)(end - *p), __VA_ARGS__); \
    *p += n_ < 0 ? 0 : (n_ < end - *p ? n_ : end - *p - 1); \
} while (0)

static bool
poll_ms(uint64_t pa, uint32_t mask, uint32_t want)
{
    for (int i = 0; i < 1000; i++) {
        if ((rd(pa) & mask) == want)
            return true;
        delay(1);
    }
    return false;
}

/* Lecture seule : identité + ce que le preloadeur a laissé.
 * Retourne vrai si le GPU est reconnu et les rails/clocks présents. */
static bool
gpu_probe(char **p, char *end)
{
    uint32_t id = rd(MALI + GPU_ID);
    uint32_t shaders = rd(MALI + SHADER_PRESENT);

    SAY("gpu probe (read only):\n");
    SAY("  Mali GPU_ID 0x%08x (attendu 0x%08x), SHADER_PRESENT 0x%x\n",
        id, GPU_ID_G57_MC2, shaders);

    if (id != GPU_ID_G57_MC2) {
        SAY("  GPU_ID inattendu : DT/pilote MT8189 non adapté\n");
        return false;
    }

    /* TODO: vérifier rails VGPU/VSRAM via MTKPwrap MT8189 et MFGPLL/mfg_sel.
     * En attendant : ne rien écrire, se contenter de constater. */
    SAY("  TODO: vérification rails/clocks MT8189 (adresses PMIC/apmixed/topck)\n");
    return true;
}

/* Point d'entrée du lien « gpu probe » (mp_gpuprobe=1). */
void
mtk_gpu_probe_mt8189(char **p, char *end)
{
    if (!gpu_probe(p, end))
        SAY("gpu probe: refusé (état non attendu)\n");
}
