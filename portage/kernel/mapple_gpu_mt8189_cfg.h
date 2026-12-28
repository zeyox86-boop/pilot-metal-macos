/*
 * mapple_gpu_mt8189_cfg.h — Configuration MT8189 de MappleGPU.
 *
 * SKELETON. Toutes les valeurs sont des TODO : à remplir depuis le DT Tarkin
 * (mt8189-skywalker-tarkin.dts) et clk-mt8189.c du noyau ChromeOS (GPL-2.0,
 * citer — ne pas copier). Sans ces valeurs, MappleGPU ne peut pas s'initialiser.
 *
 * Modèle : les constantes MT6781 de MappleGPU.cpp / mtk_gpu_probe.c.
 */
#ifndef MAPPLE_GPU_MT8189_CFG_H
#define MAPPLE_GPU_MT8189_CFG_H

/* ---- MMIO : 6 plages (index = kMapMali..kMapInfra) ---- */
/* TODO: valeurs réelles depuis le DT Tarkin. VALORS INVALIDES ICI. */
#define MT8189_MMIO_MALI    0x00000000ull  /* TODO base contrôleur Mali */
#define MT8189_MMIO_MFGCFG   0x00000000ull  /* TODO mfgcfg */
#define MT8189_MMIO_SPM      0x00000000ull  /* TODO spm (MTCMOS) */
#define MT8189_MMIO_TOPCK    0x00000000ull  /* TODO topckgen */
#define MT8189_MMIO_APMIXED  0x00000000ull  /* TODO apmixedsys (MFGPLL) */
#define MT8189_MMIO_INFRA    0x00000000ull  /* TODO infracfg_ao */

/* ---- Interruptions SPI GICv3 (gpu, mmu, job) ---- */
/* TODO: numéros d'IRQ depuis le DT Tarkin. */
#define MT8189_IRQ_GPU      0   /* TODO */
#define MT8189_IRQ_MMU      0   /* TODO */
#define MT8189_IRQ_JOB      0   /* TODO */

/* ---- Offsets SPM (MTCMOS MFG0..MFG3) — modèle MT6781, à vérifier ---- */
/* TODO: offsets réels sur MT8189. */
#define MT8189_SPM_PWR_CON(n)      (0x308 + 4 * (n))   /* TODO vérifier */
#define MT8189_SPM_PWR_STATUS      0x16c               /* TODO */
#define MT8189_SPM_PWR_STATUS_2ND  0x170               /* TODO */
#define MT8189_SPM_KEY_REG         0x000               /* TODO */
#define MT8189_SPM_KEY             0x0b160001u         /* TODO */

/* ---- Offsets apmixed (MFGPLL) et topck (mfg_sel) — modèle MT6781 ---- */
/* TODO: vérifier sur MT8189. */
#define MT8189_PLL_MFG_CON0        0x250   /* TODO */
#define MT8189_PLL_MFG_CON1        0x254   /* TODO */
#define MT8189_PLL_MFG_PWR_CON0    0x25c   /* TODO */
#define MT8189_TOPCK_CLK_CFG_0     0x40    /* TODO */

/* ---- Régulateurs PMIC MT8189 (VGPU / VSRAM_GPU) — TODO complet ---- */
/* TODO: adresses/bits depuis le PMIC MT8189. MT6781 = MT6366, différent ici. */
#define MT8189_PMIC_VGPU_EN        0x0000  /* TODO */
#define MT8189_PMIC_VGPU_DA_EN     0x0000  /* TODO */
#define MT8189_PMIC_VGPU_DA_VOSEL  0x0000  /* TODO */
#define MT8189_PMIC_VSRAMG_EN      0x0000  /* TODO */
#define MT8189_PMIC_VSRAMG_DA_EN   0x0000  /* TODO */
#define MT8189_PMIC_VSRAMG_DA_VOSEL 0x0000 /* TODO */

/* ---- Identité GPU attendue (même IP Valhall 9.0.9 que MT6781) ---- */
/* [THÉORIQUE] — confirmer par stage0 (lecture GPU_ID). */
#define MT8189_GPU_ID_G57_MC2   0x90930010u

/* ---- OPP (fréquence / VGPU / VSRAM) — TODO depuis la config DVFS Tarkin ---- */
/* TODO: table à remplir (modèle gMappleOpp[] de MappleGPU.cpp). */

#endif /* MAPPLE_GPU_MT8189_CFG_H */
