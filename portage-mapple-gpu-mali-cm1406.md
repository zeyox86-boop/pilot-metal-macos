# Portage du pilote Metal Mali (`mapple_gpu_mali`) sur ASUS Chromebook CM1406 (MediaTek MT8189)

> **Date** : 2026-12-28.
> **Statut** : plan de portage, **pas un résultat**. Aucun macOS n'a été démarré sur CM1406
> (ni par le dépôt `macos-cm1406`, ni, à notre connaissance, publiquement). Ce document distingue
> strictement ce qui est **documenté** (présent dans un dépôt, une fiche ou une source citeable),
> ce qui est **expérimental**, et ce qui est **inconnu / jamais fait** sur ce SoC.
> **Aucune promesse de résultat n'est faite.**

Tags utilisés :

- `[DÉMONTRÉ]` — fait observable dans un dépôt/source citeable, ou accompli sur un matériel citeable.
- `[EXPÉRIMENTAL]` — code ou essai partiellement réalisé, pas consolidé.
- `[THÉORIQUE]` — raisonnement, pas exécuté.
- `[INCONNU]` — à mesurer / à vérifier sur la machine.
- `[JAMAI FAIT]` — aucune preuve publique qu'une étape a été accomplie sur MT8189/CM1406.

---

## 0. Résumé honnête (lecture obligatoire)

1. **Le pilote existe et cible exactement le même GPU.** `open-mapple/mapple_gpu_mali` est un pilote
   Metal pour GPU Mali Valhall. Son noyau `MappleGPU` a été validé sur un **Mali-G57 MC2**
   (`GPU_ID_G57_MC2 = 0x90930010`, « arch 9.0.9 r0p1 ») sur un **realme 8i (MT6781)**, dans la
   Release 1 d'Open Mapple (iOS 16.7.16, 18 novembre 2026) où il dessine l'interface du téléphone
   `[DÉMONTRÉ]` (repos `xnu_kernel_mediatek_common`, `mtk_gpu_probe.c`, manifeste Open Mapple).
   Le CM1406 embarque un **Mali-G57 MC2** identique sur MT8189 `[DÉMONTRÉ]` (fiche ASUS / MediaTek).
   ⇒ Le bloc GPU en tant que tel **n'est plus le verrou principal** : le pilote est déjà prouvé sur le
   même IP. Le blocage se déplace sur (a) le démarrage de XNU sur MT8189, et (b) l'adaptation de
   tout le concret MediaTek (MMIO, IRQ, clocks, power domains, PMIC) de l'**MT6781** vers l'**MT8189**.

2. **XNU ne démarre pas encore sur MT8189.** Le dépôt `lino739815-ai/macos-cm1406` est une étude de
   faisabilité dont le verdict est : « **rien ne démarre**. Aucun noyau macOS n'a été exécuté sur
   cette machine » `[DÉMONTRÉ]` (README). Il identifie 4 verrous mesurables (EL2, GICv3, DMA/16 KiB,
   compositeur Metal) et conclut qu'un portage complet n'est pas réalisable à court terme.
   `[JAMAI FAIT]` sur MT8189 : démarrage de XNU, même en console série.

3. **La preuve Open Mapple est iOS, pas macOS.** Le pilote Metal a démontré un **téléphone iOS**
   (backboardd, SpringBoard), pas un **bureau macOS** (WindowServer). Le compositeur de macOS ARM64
   dessine via Metal `[DÉMONTRÉ]` (analyse Pectin dans `macos-cm1406/docs/GRAPHICS.md`), mais aucun
   public n'a montré `MappleMTLDriver` sous un **macOS desktop**. Le mécanisme de plugin Metal
   (`MetalPluginName = MappleMTLDriver`) est documenté pour iOS ; son comportement exact sous macOS
   desktop est `[INCONNU]`.

4. **Le dépôt `macos-cm1406/docs/GRAPHICS.md` est daté.** Il écrit « aucun backend Metal pour Mali
   n'existe publiquement ». Cette affirmation est **désormais fausse** depuis Open Mapple
   (novembre 2026). Elle restait vraie au moment où ce document a été rédigé, mais ne peut plus
   servir de verdict actuel. C'est précisément le travail demandé ici : lever ce verrou sur MT8189.

5. **Le GPU est le bout facile comparé au reste.** Même si le pilote Mali fonctionne, un bureau
   macOS fonctionnel demande en plus : affichage (eDP/DSI), clavier/EC, pavé, stockage eMMC, USB,
   Wi-Fi, audio, alimentation, et un port XNU complet. Voir le tableau §2.

---

## 1. Sources et dépôts de référence

| Dépôt / source | Rôle |
|---|---|
| [`lino739815-ai/macos-cm1406`](https://github.com/lino739815-ai/macos-cm1406) | Étude de faisabilité macOS sur CM1406 : verrous, boot, matériel, DT, stage0, outils. `[DÉMONTRÉ]` |
| [`codebutnotnerd/boot-arch-linux-on-CM1406-asus-without-using-ssh`](https://github.com/codebutnotnerd/boot-arch-linux-on-CM1406-asus-without-using-ssh) | Boot Arch Linux ARM sur CM1406 par USB via Developer Mode ; preuve que depthcharge peut charger un noyau ARM64 signé en dev depuis USB (`Ctrl+U`), GPU Mali-G57 sous Hyprland via `gpuapp`. `[DÉMONTRÉ]` |
| [`open-mapple/mapple_gpu_mali`](https://github.com/open-mapple/mapple_gpu_mali) | Pilote Metal Mali : front-end Metal sur Mesa Panfrost + Valhall, AIR→NIR/Valhall, libdrm-xnu sur IOKit. `[DÉMONTRÉ]` |
| [`open-mapple/xnu_kernel_mediatek_common`](https://github.com/open-mapple/xnu_kernel_mediatek_common) | Noyau XNU MediaTek ; contient `MappleGPU` (`iokit/Kernel/arm/MappleGPU*.cpp`). `[DÉMONTRÉ]` |
| [`open-mapple/xnu_kernel_mediatek_mt6781`](https://github.com/open-mapple/xnu_kernel_mediatek_mt6781) | Couche MT6781 ; `mtk_gpu_probe.c` (adresses/séquences GPU). `[DÉMONTRÉ]` |
| [`open-mapple/mapple_loader`](https://github.com/open-mapple/mapple_loader) | Chargeurs : shim (LK→XNU) et mtkloader (dual boot). `[DÉMONTRÉ]` |
| Noyau ChromeOS (GPL-2.0) | Source registre MT8189 : `mt8189-skywalker-tarkin.dts`, `clk-mt8189.c`, `mtk-sd.c`, `irq-mtk-sysirq.c`, `mtk_drm`. **À citer, jamais à copier** dans un dépôt MIT. `[DÉMONTRÉ]` |
| TF-A MT8189, coreboot 25.09 (Tarkin) | Chaîne boot `BootROM → coreboot → TF-A BL31 (EL3) → depthcharge`. `[DÉMONTRÉ]` |

---

## 2. Tableau des blocs matériels et état de support

Le GPU est analysé en détail §3–§4. Les autres blocs résument `macos-cm1406/docs/HARDWARE.md`.

| Bloc | Matériel | Pilote Linux de référence | État pour macOS/XNU sur MT8189 | Statut |
|---|---|---|---|---|
| **CPU** | 2× Cortex-A78 @2.6 GHz + 6× Cortex-A55 @2.0 GHz, **ARMv8.2-A** | arch/arm64 + PSCI | XNU attend une plateforme Apple ; shim EL1 d'émulation d'instructions Apple (FlagM/FCMA/FHM/LSE2 absents) nécessaire | `À porter` `[THÉORIQUE]` |
| **Contrôleur d'interruptions** | **GICv3** MediaTek + `sysirq` | `irq-gic-v3.c`, `irq-mtk-sysirq.c` | Arbre XNU ouvert fournit seulement AIC ; besoin d'un service GICv3 (ICC registres système, GICR/redistributeurs, IROUTER, quirk `mediatek,gicr-save-quirk`) | `À porter` `[THÉORIQUE]` |
| **Timer** | ARM generic timer (CNTPCT/CNTVCT) | generic timer | Favorable : Pectin utilise déjà le generic timer | `Existant (à valider)` `[THÉORIQUE]` |
| **GPU** | **Mali-G57 MC2, Valhall v9** (arch 9.0.9) | Panfrost/Panthor (Mesa) | `MappleGPU` existe et est validé sur Mali-G57 MC2 (MT6781) ; adaptation MT6781→MT8189 à faire | `À adapter` `[EXPÉRIMENTAL]` |
| **RAM** | LPDDR4X/LPDDR5X 8 Go (à mesurer) | contrôleur MediaTek + devfreq | XNU gère la mémoire ; granularité 16 KiB critique avec l'IOMUV/SMI | `Inconnu` `[INCONNU]` |
| **Stockage eMMC** | eMMC 5.1, 64 Go (`mmcblk0`) | `mtk-sd.c` (MSDC) | macOS n'a pas de pilote eMMC/SD générique ; port `msdc` nécessaire (ou boot/stockage via USB d'abord) | `À porter` `[INCONNU]` |
| **USB** | 2× USB-C + 1× USB-A, xHCI MediaTek | `xhci*`, `dwc3` | Potentiellement `AppleUSBXHCIPCI` via pont Pectin ; dépend du DT | `À porter` `[THÉORIQUE]` |
| **PCIe** | SoC MediaTek (Wi-Fi, etc.) | `pinctrl-mt8189`, pci | À confirmer dans le DT Tarkin | `Inconnu` `[INCONNU]` |
| **GPIO** | MediaTek | `pinctrl-mt8189.c` | MTKGPIO déjà dans Open Mapple (`mediatek,mt6781-gpio`) ; adapter au MT8189 | `À adapter` `[THÉORIQUE]` |
| **I2C** | MediaTek | `i2c-mediatek` | MTKI2C déjà dans Open Mapple ; adapter | `À adapter` `[THÉORIQUE]` |
| **PMIC / régulateurs** | PMIC MediaTek (VGPU, VSRAM_GPU, SCPSYS) | SCPSYS/LVTS, PMIC | `MTKPwrap` + `MT6358PMIC` existent pour MT6366 ; PMIC MT8189 différent ⇒ re-port des adresses/régulateur | `À porter` `[INCONNU]` |
| **Écran interne** | 14″ 1920×1200 eDP (ou DSI 4 voies) | `mtk_drm`, `mtk_dsi`, `mtk_dp` | `MappleFramebuffer`/`AppleCLCD` à adapter ; aucun pilote macOS d'affichage existant | `À porter` `[THÉORIQUE]` |
| **HDMI** | HDMI 1.4b | `mtk_dp`/`mtk_hdmi` | Aucun pilote macOS ; 4K60 externe non supporté sur Kompanio 540 | `À porter` `[INCONNU]` |
| **Wi-Fi/BT** | MT7925 (Wi-Fi 7) | `mt7925` (mt76) | `AnxWiFi80211` couvre MT7921/7922, **pas** MT7925 ; `MT6631WLAN` cible MT6631, pas MT7925 | `Bloqué` `[DÉMONTRÉ]` |
| **Clavier** | clavier Chromebook | `cros_ec`, `cros_ec_keyb` | EC SPI/eSPI ; protocole différent d'AnathemaEC (ACPI x86) | `À porter` `[THÉORIQUE]` |
| **Pavé** | I2C-HID (à confirmer) | `i2c-hid`, `hid-multitouch` | MTKKeypad/I2CHID à adapter | `Inconnu` `[INCONNU]` |
| **Audio** | codec (candidat RT5650, non vérifié) | `mt8189_rt5650` | Aucun pilote macOS | `Inconnu` `[INCONNU]` |
| **Énergie/thermique** | PMIC + SCPSYS/LVTS + DVFS | `drivers/soc/mediatek`, cpufreq | `mt6781_scp.c`/`mt6781_cpufreq.c` à re-porter | `À porter` `[INCONNU]` |
| **Secure Enclave** | absent | — | Apple Pay, FairPlay, attestation, clés SEP : **impossible** ; substituts logiciels seulement | `Impossible` `[DÉMONTRÉ]` |
| **Chaîne boot** | coreboot → TF-A BL31 → depthcharge (vboot2/FIT), **pas d'UEFI** | depthcharge charge noyau Linux | payload depthcharge à écrire ; pas d'UEFI ⇒ Anathema/OpenCore exclus | `À porter` `[THÉORIQUE]` |

---

## 3. Comment fonctionne `mapple_gpu_mali` (ce qui est déjà fait)

### 3.1 Architecture

```
App Metal (AIR)
   │
   ▼
MappleMTLDriver.bundle  (driver/metal/*.m, front-end Metal)
   │  traduit AIR → NIR / Valhall (driver/vmg_air.c, driver/isa/*)
   ▼
Mesa Panfrost + Valhall compiler (mesa/, mesa/patches/*)
   │  s'adresse à Panfrost via un libdrm « stand-in »
   ▼
libdrm-xnu (libdrm-xnu/src/xf86drm_xnu.c) + vgpu (vgpu/vgpu*.c)
   │  IOConnectCallStructMethod(selector, args) sur le user client
   ▼
MappleGPU (noyau, xnu_kernel_mediatek_common/iokit/Kernel/arm/MappleGPU*.cpp)
   │  MMU GPU, jobs, syncobjs, BO, import IOSurface
   ▼
Mali-G57 MC2 (Valhall)
```

- **Service noyau** : `MappleGPUAccelerator`, sous-classe de `IOAcceleratorES`. Propriétés
  `MetalPluginName = MappleMTLDriver` et `MetalPluginClassName = VMDevice` pour que Metal charge le
  plugin. Boot-arg `mp_gpu=0` ne publie rien ; `mp_gpu=1` bring-up ; `mp_gpu=2` alimente et publie.
  `[DÉMONTRÉ]` (`MappleGPU.cpp:1074`, `docs/uapi.md`).
- **User client** : `IOServiceOpen` de type `VGPU_CLIENT_TYPE` → `MappleGPUUserClient`, un espace
  GPU avec BOs et syncobjs. Les appels sont des `IOConnectCallStructMethod` (selectors Panfrost).
  `[DÉMONTRÉ]` (`docs/uapi.md`).
- **Ce qui n'est pas utilisé** : nœud DRM, dma-buf, sync files, KMS. Les frames passent par
  IOSurface et AppleCLCD. `[DÉMONTRÉ]`.

### 3.2 Ce que `MappleGPU` attend du DT (le contrat à reproduire sur MT8189)

À `start()`, le pilote ne lit **aucune adresse fixe** : il les tire du provider via
`mapDeviceMemoryWithIndex(i)` et des interruptions par index. `[DÉMONTRÉ]`
(`MappleGPU.cpp:1030-1070`) :

```cpp
enum { kMapMali, kMapMfgcfg, kMapSpm, kMapTopck, kMapApmixed, kMapInfra };
...
for (int i = 0; i < 6; i++) {
    fMaps[i] = provider->mapDeviceMemoryWithIndex(i);   // 6 plages MMIO du nœud GPU
    ...
}
fMali    = (vm_offset_t)fMaps[kMapMali]->getVirtualAddress();   // base du contrôleur Mali
fMfgcfg  = ... kMapMfgcfg;   // mfgcfg (clock gates, Q-channel, timestamp)
fSpm     = ... kMapSpm;      // SPM : MTCMOS power domains MFG0..MFG3
fTopck   = ... kMapTopck;    // topckgen : mfg_sel (choix du PLL)
fApmixed = ... kMapApmixed;  // apmixedsys : MFGPLL (CON0/1, PWR_CON0)
fInfra   = ... kMapInfra;    // infracfg_ao : protection bus MFG1, ACP
...
IOInterruptEventSource::Action actions[3] = {
    &MappleGPUAccelerator::gpuInterrupt,   // index 0
    &MappleGPUAccelerator::mmuInterrupt,   // index 1
    &MappleGPUAccelerator::jobInterrupt,   // index 2 (filter, pour le fast kick)
};
```

Donc **le nœud GPU du DT Apple doit exposer** :

- 6 plages MMIO numérotées (Mali, mfgcfg, spm, topck, apmixed, infra) ;
- 3 interruptions (gpu, mmu, job) ;
- (pour l'alimentation) un nœud `MTKPwrap` (`mediatek,mt6781-pwrap` → adapter) pour les rails PMIC
  VGPU/VSRAM_GPU, et les power domains MFG0..MFG3 via SPM.

### 3.3 Référence MT6781 (à transposer, **pas à copier**)

Les constantes MT6781 du `mtk_gpu_probe.c` montrent la forme exacte à ré-implémenter pour MT8189.
**Les adresses et séquences MT8189 sont différentes** et doivent être lues dans
`mt8189-skywalker-tarkin.dts` + `clk-mt8189.c` + les pilotes SPM/PMIC ChromeOS.
`[DÉMONTRÉ]` comme référence MT6781, `[INCONNU]` pour MT8189 :

```c
/* MT6781 (realme 8i) — référence à adapter, valeurs MT8189 à retrouver */
#define SPM         0x10006000ull   /* SPM: MTCMOS MFG0..MFG3, PWR_CON 0x308+4n */
#define MFGCFG      0x13fbf000ull   /* mfgcfg: CG, async, global, Q-channel, timestamp */
#define MALI        0x13000000ull   /* base contrôleur Mali */
#define MFGPLL_CON0 0x1000c250ull   /* apmixed: bit 0 EN */
#define MFGPLL_CON1 0x1000c254ull   /* PCW */
#define MFGPLL_PWR  0x1000c25cull   /* bit 0 PWR_ON, bit 1 ISO */
#define TOPCK_CFG0  0x10000040ull   /* mfg_sel bits 17:16 (1=mfgpll), bit 23 clock off */
#define INFRA       0x10001000ull   /* infracfg_ao: bus protection MFG1, ACP */

#define GPU_ID_G57_MC2 0x90930010u  /* « arch 9.0.9 r0p1 » — même IP sur MT8189, à confirmer */
#define SHADER_PRESENT 0x100        /* bits des cœurs shader ; MT6781 = 5 (cœurs 0 et 2) */

/* Régulateurs via MTKPwrap (MT6366) — PMIC MT8189 différent ⇒ re-port */
#define VGPU_EN 0x1508 ; VGPU_DA_EN 0x1520 ; VGPU_DA_VOSEL 0x151e
#define VSRAMG_EN 0x1bc8 ; VSRAMG_DA_EN 0x1be4 ; VSRAMG_DA_VOSEL 0x1be2
```

La séquence de power-on est (MT6781, à re-porter) : rails (VGPU, VSRAM_GPU) → MFGPLL → `mfg_sel`
→ MTCMOS MFG0→MFG3 → clock gate BG3D → setup mfgcfg (async/global/Q-channel/timestamp) → ACP.
`[DÉMONTRÉ]` MT6781 (`MappleGPU.cpp:powerOn/mfgOn`). La table OPP (300–950 MHz, VGPU 600–900 mV,
VSRAM 850–1000 mV) est dans `gMappleOpp[]`. **La table OPP et les plafonds PMIC MT8189 sont
`[INCONNU]`** et doivent être relus dans la configuration DVFS ChromeOS de Tarkin.

### 3.4 `libdrm-xnu` et IOKit

`libdrm-xnu` est un libdrm « stand-in » qui convertit les ioctl Panfrost en appels sur le user client
Mali (`xf86drm_xnu.c` + `vgpu/vgpu_iokit.c`). Il est **indépendant du SoC** : il parle au contract
`mapple_gpu_uapi.h`. **Aucune adaptation SoC n'est nécessaire dans libdrm-xnu en théorie**, tant que
le noyau expose le même user client. `[DÉMONTRÉ]`. La seule adaptation potentielle est le mécanisme
de mappage IOSurface (`IMPORT_IOSURFACE`) qui dépend de la gestion mémoire XNU (16 KiB pages) —
à vérifier sur MT8189 `[INCONNU]`.

---

## 4. Adaptations nécessaires pour le bus GPU Mali sur MT8189

### 4.1 Adresse de base

- La base du contrôleur Mali **ne doit pas être codée en dur** : garder `mapDeviceMemoryWithIndex`
  et fournir les 6 plages via le DT. `[DÉMONTRÉ]` (mécanisme).
- Retrouver la plage MMIO Mali sur MT8189 dans `mt8189-skywalker-tarkin.dts` (nœud `mali` ou
  `arm,mali`) et les nœuds `mfgcfg`, `spm`, `topckgen`, `apmixed`, `infracfg`. `[INCONNU]`.
- Confirmer `GPU_ID` en lecture (`GPU_ID_G57_MC2 = 0x90930010` attendu, même IP Valhall 9.0.9).
  `[THÉORIQUE]` — à confirmer par stage0.

### 4.2 IRQ

- 3 interruptions (gpu, mmu, job) par index, comme MT6781. `[DÉMONTRÉ]` (mécanisme).
- Sur MT8189, ces interruptions sont des **SPI** du **GICv3**, routage via `GICD_IROUTER`
  (affinité MPIDR), acquittement via `ICC_IAR1_EL1`/`ICC_EOIR1_EL1`. Le service d'interruption GICv3
  pour XNU est **à porter** (voir §6 du plan / notes GICv3). Quirk MediaTek
  `mediatek,gicr-save-quirk` à prendre en compte. `[À porter]` `[THÉORIQUE]`.
- Lire les numéros d'IRQ (IRQ_GPU, IRQ_MMU, IRQ_JOB) dans le DT Tarkin. `[INCONNU]`.

### 4.3 Clocks

- `mfgClock()` pilote MFGPLL (apmixed CON0/CON1/PWR_CON0) et `mfg_sel` (topck CLK_CFG_0), avec
  recalcul `mfgpllCon1(khz)` (posdiv /8 < 375 MHz, /4 sinon, DDS 26 MHz). `[DÉMONTRÉ]` MT6781.
- Adapter les **offsets apmixed/topck MT8189** (différents) et la **table OPP** (fréquences, VGPU,
  VSRAM) depuis `clk-mt8189.c` et la config DVFS Tarkin. `[INCONNU]`.
- La DVFS est optionale (`mp_gpu_dvfs=0`) : pour le bring-up, on peut fixer une fréquence
  (`mp_gpu_freq`) et des rails fixes. `[DÉMONTRÉ]` (boot-args).

### 4.4 Power domains

- MTCMOS MFG0..MFG3 via SPM (`SPM_POWERON_CONFIG_EN` + `MFG_PWR_CON(n)` + `PWR_STATUS`/`_2ND`),
  sequence on `mtcmosOn` / off `mtcmosOff`, protection bus MFG1 via infra. `[DÉMONTRÉ]` MT6781.
- Retrouver les **offsets SPM MT8189** et le **nombre/ordre des domains MFG** dans le DT Tarkin /
  pilotes ChromeOS (`scp`/`spmc`). `[INCONNU]` — le découpage MFG0..MFG3 peut différer.

### 4.5 Régulateurs

- VGPU / VSRAM_GPU via `MTKPwrap` (`readPMIC`/`writeRegulator`), avec plafonds
  `VGPU_SEL_MAX`/`VSRAM_SEL_MAX`. `[DÉMONTRÉ]` MT6366.
- Le **PMIC MT8189 n'est pas un MT6366** : re-porter les adresses/bits des rails GPU, ou fournir un
  nouveau wrapper. `[À porter]` `[INCONNU]`. Si le preloadeur (depthcharge/TF-A) laisse déjà les
  rails GPU au niveau de LK (comme sur MT6781 avec `mp_gpu_lkrails=1`), le bring-up peut se faire
  **sans écriture PMIC** — stratégie recommandée pour la première mise sous tension. `[EXPÉRIMENTAL]`.

### 4.6 Mémoire GPU / page size

- `GET_PARAM` rapporte une page GPU de **16384** (16 KiB) ; les BOs sont à des adresses GPU
  32 MiB–4 GiB, pages GPU 4 KiB sous les pages XNU 16 KiB. `[DÉMONTRÉ]` (`docs/uapi.md`).
- La granularité DMA/IOMUV MediaTek (SMI/M4U, 4 KiB) avec les pages 16 KiB de XNU est un **risque
  majeur** (verrou V3 de `macos-cm1406`). `[INCONNU]` sur MT8189 — à mesurer.

---

## 5. Patchs Device Tree (DTS) pour exposer le Mali-G57 à XNU

Le DT de Tarkin n'est **pas cuit dans le firmware** : il voyage avec le noyau, donc on peut le
extraire sans la machine : `macos-cm1406/tools/device-tree/extract_dtb.py` + `dts_scan.py`.
`[DÉMONTRÉ]` (mécanisme).

### 5.1 Démarrage : extraire et inspecter le DT Tarkin

```sh
# sur un PC (pas besoin de la machine)
git clone https://github.com/lino739815-ai/macos-cm1406
cd macos-cm1406
python3 tools/device-tree/extract_dtb.py <image-chromeos>.bin --out dtb/
python3 tools/device-tree/dts_scan.py dtb/dtb-XXXXXXXX.dtb
# → génération GIC, nœuds mmc/usb/i2c/wifi, panneau, ramoops, chosen, et le nœud mali
```

### 5.2 Transformer le DT ChromeOS en DT Apple

Le noyau Apple attend un DT au **format Apple** (`/device-tree/...`, `/chosen/dram-size`,
`random-seed`, `nvram-*`, `boot-args`, nœuds `arm-io/*`). La conversion est à écrire (Pectin a
`platform/device-tree/appledt.py` ; Open Mapple a un shim qui parse le DT et construit les
`boot_args`). `[THÉORIQUE]` — aucun de ces éléments n'est implémenté sur MT8189.

### 5.3 Exemple de nœud GPU (template à adapter — **valeurs MT8189 à remplir**)

Ce template reproduit la forme attendue par `MappleGPU` (6 plages MMIO + 3 IRQ + DT pour
power/clocks/régulateurs). **Il ne contient aucune adresse MT8189 valide** : chaque `reg`,
`interrupts`, `clocks`, `power-domains` et `regulator` doit être relevé dans
`mt8189-skywalker-tarkin.dts` et `clk-mt8189.c`.

```dts
// mt8189-skywalker-tarkin-mapple.dtsi  —  TEMPLATE, valeurs [INCONNU]
/ {
    compatible = "mediatek,mt8189-mali", "mapple,gpu";

    gpu: mali-gpu {
        compatible = "mediatek,mt8189-mali", "arm,mali-valhall";

        /* 6 plages MMIO numérotées : mapDeviceMemoryWithIndex(0..5) */
        // index 0 : base contrôleur Mali (MALI)
        // index 1 : mfgcfg
        // index 2 : spm (MTCMOS)
        // index 3 : topckgen
        // index 4 : apmixedsys (MFGPLL)
        // index 5 : infracfg_ao
        // À remplir depuis le DT Tarkin :
        reg = <0x0 0x0>, <0x0 0x0>, <0x0 0x0>, <0x0 0x0>, <0x0 0x0>, <0x0 0x0>;

        /* 3 interruptions SPI GICv3 : gpu(0), mmu(1), job(2) */
        interrupts = <GIC_SPI 0 IRQ_TYPE_LEVEL_HIGH>,
                     <GIC_SPI 1 IRQ_TYPE_LEVEL_HIGH>,
                     <GIC_SPI 2 IRQ_TYPE_LEVEL_HIGH>;

        /* Clocks : mfgpll, mfg_sel, gates — à remplir depuis clk-mt8189 */
        clocks = <&mfgpll>, <&mfg_sel>;
        clock-names = "mfgpll", "mfg-sel";

        /* Power domains MFG0..MFG3 via SPM — à remplir */
        power-domains = <&spm_mfg 0>, <&spm_mfg 1>, <&spm_mfg 2>, <&spm_mfg 3>;

        /* Régulateurs VGPU / VSRAM_GPU — à remplir depuis le PMIC MT8189 */
        vgpu-supply = <&pwrap_vgpu>;
        vsram-gpu-supply = <&pwrap_vsram_gpu>;

        status = "okay";
    };
};
```

### 5.4 Nœuds auxiliaires à exposer

- `mapple,display` (AppleCLCD / `MappleFramebuffer`) pour le scanout via IOSurface.
- `mediatek,mt8189-pwrap` (MTKPwrap) → adaptateur PMIC MT8189.
- `mediatek,mt8189-gpio`, `mediatek,mt8189-i2c`, etc. pour les périphériques.
- Nœud `ramoops` (pstore) pour le journal de boot.

### 5.5 Matching noyau

Le pilote est matché par personalité dans `KernelConfigTables.board.h` :
`IONameMatch = 'mediatek,mt6781-mali'`. Pour MT8189, ajouter une personalité
`'mediatek,mt8189-mali'` (ou renommer le compatible du DT) et inscrire `MappleGPU.cpp` /
`MappleGPUUserClient.cpp` dans `files.arm64.board`. `[DÉMONTRÉ]` (mécanisme MT6781).

---

## 6. Séquence de boot

### 6.1 Chaîne réelle du CM1406 (documentée)

```
BootROM → coreboot → TF-A BL31 (EL3) → depthcharge (vboot2 / FIT) → noyau
```

**Il n'y a pas d'UEFI** sur cette plateforme `[DÉMONTRÉ]`
(`macos-cm1406/docs/BOOT_PROCESS.md`, TF-A MT8189). ⇒ OpenCore / Anathema / EDK2 exclus.

### 6.2 Séquence cible pour XNU

```
BootROM → coreboot → TF-A BL31 → depthcharge
        → [payload] shim/handoff (stage0 → handoff)  → XNU kernelcache (MappleGPU inclus)
```

Deux voies envisageables :

**Voie A — payload depthcharge (recommandée, compatible « ne pas flasher le firmware »)** :
depthcharge, en **Developer Mode** (`dev_boot_usb=1`, `dev_boot_signed_only=0`), charge une image
FIT/vboot depuis USB (`Ctrl+U`). La preuve que depthcharge charge un noyau ARM64 signé-en-dev
depuis USB existe (Arch Linux ARM sur CM1406, `boot-arch-cm1406`). `[DÉMONTRÉ]` (mécanisme).
La question à trancher en premier : **depthcharge accepte-t-il un « noyau » FIT qui n'est pas un
noyau Linux** ? `[THÉORIQUE]`. Si refus : garder un FIT conforme (noyau Linux minimal) qui **chaîne**
sur le payload. `[THÉORIQUE]`.

**Voie B — U-Boot** : U-Boot ARM n'est **pas** présent sur CM1406 (pas de UEFI, pas de U-Boot
public pour ce Chromebook ARM). Cela nécessiterait un flash de firmware, **exclu** par les règles
de sécurité du projet (write-protect, irréversible sans programmateur). `[INCOMPATIBLE]`.

### 6.3 Format d'image (FIT / vboot)

```
[ en-tête vboot (keyblock + preamble) ]   ← signé avec les clés de dev, ou ignoré si non signé
[ données : FIT ]
    /images/kernel        = payload (stage0, puis shim+XNU)
    /images/fdt-tarkin    = mt8189-skywalker-tarkin.dtb (ou DT Apple)
    /configurations/default = kernel + fdt + bootargs
```

Outils : `futility` / `vboot_reference` (ChromeOS) pour l'enveloppe. `[THÉORIQUE]` — construction
à écrire.

### 6.4 Contrat d'entrée vers XNU

- `boot_args` **ARM64** versionnés (structure exacte dans `macos-cm1406/tools/handoff/boot_args.py`,
  testé sans matériel ; 1152 octets, `CommandLine` à l'offset 108). `[DÉMONTRÉ]` (format).
- `macos-cm1406/tools/handoff/macho.py` lit un Mach-O ARM64 / fat / fileset (kernelcache). `[DÉMONTRÉ]`.
- Shim EL1 pour les instructions Apple absentes du CPU (FlagM/FCMA/FHM/LSE2/PAC). `[À porter]`.
- DT Apple, trust cache (AMFI), mappings/framebuffer. `[THÉORIQUE]` — non implémenté.

### 6.5 Référence Open Mapple (téléphone, pour le modèle)

Sur les téléphones, Open Mapple utilise : **LK → shim** (viva's shim, démarre XNU à la place du
noyau Linux) ou **LK → mtkloader** (dual boot Android/XNU). Le shim lit `/chosen` du DT (ABL),
construit les `boot_args` (layout 608 ou 1024 selon xnu-8796/xnu-11215) et passe la main au
kernelcache. `[DÉMONTRÉ]` (`mapple_loader`). Le CM1406 n'a pas de LK : le **shim/handoff** reste
réutilisable, mais l'**encapsulage** change (FIT/vboot depthcharge au lieu de boot.img).

---

## 7. Commandes de compilation croisée

### 7.1 Outillage

Open Mapple construit avec **macOS + Xcode 15.4** + **Kernel Debug Kit 13.5 (22G74)** + `zig`.
Le noyau cible **xnu-8796.141.3** (Release 1, iOS 16.7.16) ou **xnu-11215** (iOS 18.7, manifeste
`ipados-18.7-xnu11215`). `[DÉMONTRÉ]` (build guide Open Mapple).

### 7.2 Checkout du manifeste Open Mapple (référence)

```sh
mkdir open-mapple && cd open-mapple
repo init -u https://github.com/open-mapple/manifest -b ipados-18.7-xnu11215
repo sync
. build/envsetup.sh
lunch mapple_spaced_single-userdebug
mka
# → out/target/product/spaced/{root.img, mapple-...-PERSONAL.zip}
```

`mka` télécharge iOS 16.7.16 et vérifie SHA-256 ; `KERNEL=path` permet d'utiliser un noyau déjà
construit. `[DÉMONTRÉ]` (build guide).

### 7.3 Compilation du noyau XNU (clang arm64-apple-darwin, SDK XNU)

```sh
# Outils requis sur un Mac : Xcode 15.4 + Kernel Debug Kit 13.5 (22G74)
export XCODE_DEVELOPER_DIR=/Applications/Xcode_15.4.app/Contents/Developer
export KDK=/Library/Developer/KDKs/KDK_13.5_22G74.kdk
export SDK="$KDK/Contents/Developer/Platforms/MacOSX.platform/Developer/SDKs/MacOSX.sdk"

# Arbre XNU avec les patches MediaTek (xnu_kernel_mediatek_common + xnu_kernel_mediatek_mt6781)
cd kernel/mapple   # = xnu_kernel_mediatek_common

# Clang croisé vers arm64-apple-darwin, sysroot = SDK XNU
clang --target=arm64-apple-darwin \
      --sysroot="$SDK" \
      -isysroot "$SDK" \
      -ffreestanding -fno-pic -mgeneral-regs-only \
      -DKERNEL_ARM64 -DMACH -DARM64 -DXNU_KERNEL_DEBUG \
      -I. -I./osfmk -I./iokit -I./pexpert -I./bsd \
      -c iokit/Kernel/arm/MappleGPU.cpp -o MappleGPU.o
```

(Ajuster les `-D` et include au `Makedefs`/`config/MASTER.arm64.mt6781` du noyau ; la construction
normale passe par `make ARCH=arm64 PLATFORM=Mac64` ou `mka`, qui gère ces détails.)
`[EXPÉRIMENTAL]` — la commande raw est indicative ; la build officielle est via `mka`/`make`.

### 7.4 Compilation du pilote Metal Mali (`mapple_gpu_mali`)

```sh
cd mapple/gpu/mali

# 1) Mesa Panfrost + Valhall, libdrm-xnu, packaging (host macOS)
./mesa/build.sh macos          # → mesa/out/macos/{libmesa_mapple.a, cflags.txt, ldflags.txt}

# 2) Front-end Metal + tests (driver/Makefile)
make -C driver                 # → driver/out/macos/libMappleMetal.dylib, test_vmg, ...
make -C driver test            # llvmpipe + panfrost sur le mock vgpu
make -C driver metal           # tests métal (nécessite ../shim)

# 3) libdrm-xnu stand-in
#    (déjà construit par mesa/build.sh : libdrm-xnu/out/libdrm-xnu.a)
```

Le plugin est empaqueté en `MappleMTLDriver.bundle` (Info.plist dans `ios/` ; sur macOS le layout
de bundle est similaire). `[DÉMONTRÉ]` (scripts `mesa/build.sh`, `driver/Makefile`).

### 7.5 Empaquetage du payload de boot

```sh
# stage0 (macos-cm1406) : mesure registres/DT, journal UART/ramoops, reset PSCI
cd macos-cm1406/boot/architecture/stage0
make            # [DÉMONTRÉ] code écrit, mais jamais compilé ni exécuté sur CM1406

# FIT/vboot
futility sign   --key key.vb --data data.vb   # enveloppe vboot (clés de dev)
# construction du FIT : kernel=stage0.bin, fdt=tarkin.dtb, bootargs
```

---

## 8. Plan étape par étape (jalons)

> Chaque jalon est conditionné au précédent. Le projet `macos-cm1406` autorise le développement
> jusqu'à « XNU en console série » et **ne doit pas supposer un bureau fonctionnel**.

### J0 — Inventaire (réversible, sans la machine)

- [ ] Extraire et scanner le DT Tarkin (`tools/device-tree/*`).
- [ ] Noter la génération GIC, nœuds `mmc/usb/i2c/wifi/mali`, `ramoops`, `chosen`.
- [ ] Récupérer `clk-mt8189.c`, `mtk-sd.c`, `irq-mtk-sysirq.c`, `pinctrl-mt8189.c` (ChromeOS, citation
      seulement).
- [ ] **Sortie** : DT Tarkin + matrice matérielle. `[DÉMONTRÉ]` (outils).

### J1 — Mesurer la plateforme (stage0, 100 % réversible)

- [ ] Compiler stage0 (`boot/architecture/stage0/`).
- [ ] Encapsuler en FIT/vboot, boot USB (`Ctrl+U`).
- [ ] Lire `CurrentEL`, `MIDR_EL1`, `ID_AA64ISAR0/1_EL1`, `ID_AA64MMFR0_EL1`, `/memory`, version GIC,
      `GPU_ID`, `SHADER_PRESENT`.
- [ ] **Décision** : lever les verrous V1 (EL2), V2 (GICv3), V3 (DMA 16 KiB). Sinon arrêt documenté.
- [ ] `[JAMAI FAIT]` sur CM1406 — c'est la première chose à faire.

### J2 — Contrat d'entrée XNU (handoff)

- [ ] `boot_args` ARM64 (outil `boot_args.py` testé), DT Apple, trust cache, mappings/framebuffer,
      shim EL1.
- [ ] `[THÉORIQUE]` — non implémenté.

### J3 — Port noyau minimal XNU sur MT8189

- [ ] GICv3 service d'interruption (ICC registres système, GICR, IROUTER, quirk sysirq).
- [ ] Timer generic, UART 8250, MMC/eMMC (`msdc`), PCIe, USB xHCI, GPIO, I2C, PMIC.
- [ ] `[À porter]` `[JAMAI FAIT]` sur MT8189.

### J4 — Affichage minimal (avant le GPU)

- [ ] Pilote eDP/DSI minimal (mode unique, double buffer) via `MappleFramebuffer`/AppleCLCD.
- [ ] Voir une image. `[RESEARCH]` — le seul chemin sans GPU.

### J5 — Port de `MappleGPU` sur MT8189

- [ ] Adapter les 6 plages MMIO + 3 IRQ via DT (§4.1–4.2).
- [ ] Adapter clocks/OPP/MFGPLL/mfg_sel (§4.3).
- [ ] Adapter power domains MFG (§4.4) et régulateurs PMIC MT8189 (§4.5).
- [ ] Boot-args : `mp_gpu=1` (bring-up, `gpu probe`), puis `mp_gpu=2` (alimente et publie).
- [ ] Vérifier `GET_PARAM` (GPU ID, page size 16384), `CREATE_BO`, `SUBMIT` (triangle via
      `driver/tests`).
- [ ] `[EXPÉRIMENTAL]` — le pilote est validé sur MT6781, pas sur MT8189.

### J6 — Metal

- [ ] Charger `MappleMTLDriver.bundle` (iOS : backboardd ; macOS desktop : **`[INCONNU]`**).
- [ ] Tests Metal (`driver/tests/*`), puis composition.
- [ ] `[EXPÉRIMENTAL]` — preuve existante sur iOS, **jamais faite sur macOS desktop**.

---

## 9. Vérifications avant flash / avant première mise sous tension

### 9.1 Backup et points de restauration

- [ ] **Créer une clé de récupération ChromeOS** sur une autre machine (modèle « ASUS Chromebook
      CM14 »). `[DÉMONTRÉ]` (recommandation `macos-cm1406`).
- [ ] **Sauvegarde complète des données** ChromeOS.
- [ ] **Batterie chargée > 50 %** avant toute manipulation.
- [ ] **Ne jamais toucher l'eMMC interne** (`/dev/mmcblk0`) : boot sur USB uniquement.
- [ ] **Backup du firmware** : noter `crossystem fwid`, `board_id`, `sku_id`, `wp_status` ; si possible
      dump du SPI via un programmeur (hors de la portée du boot USB ; write-protect rend cela
      difficile). `[INCONNU]` — le dump du SPI n'est pas documenté pour Tarkin sans programmateur.
- [ ] Préparer une **clé USB dédiée** (≥ 8 Go, tout sera effacé).

### 9.2 Mode développeur et flags

```sh
# Dans ChromeOS, vérifier / modifier les flags (retour possible)
crossystem dev_boot_usb=1        # boot USB autorisé
crossystem dev_boot_signed_only=0   # charge des images dev non-signées
crossystem dev_boot_usb=0        # ← à restaurer quand on n'a plus besoin du boot USB
```

`[DÉMONTRÉ]` (mécanisme ChromeOS, `boot-arch-cm1406`).

### 9.3 Liste de vérification avant le premier flash

- [ ] Clé de recovery ChromeOS créée et testée (reboot en recovery).
- [ ] Clé USB de boot prête (image FIT/vboot signée avec les clés de dev).
- [ ] Documenté : hash du payload, flags `crossystem`, canal de journal (UART Servo/CCD ou pstore).
- [ ] Plan de retour : comment revenir à ChromeOS (débrancher la clé, `Ctrl+D`, restaurer les flags).
- [ ] Accès à un terminal série / Servo si disponible (sinon pstore/ramoops).
- [ ] Journal de bord pour chaque essai : `date, hash, flags, canal, sortie brute, conclusion`.

---

## 10. Risques de brique et points de restauration

| Risque | Cause | Gravité | Atténuation / retour |
|---|---|---|---|
| **Écraser l'eMMC** | payload ou installateur écrit sur `mmcblk0` | Critique (brique partielle) | Ne jamais target l'eMMC ; boot USB uniquement ; installateurs qui refusent `mmcblk0`. `[DÉMONTRÉ]` (mécanisme de refus) |
| **Bouton de puissance / reset inefficace** | GPU/PMIC coincé dans un état bad | Ne tient pas le reset | Décharger la batterie (si possible) ; le GPU doit avoir un chemin de reset ; `mfgOff` avec vérification. `[EXPÉRIMENTAL]` |
| **Écriture PMIC irréversible** | mauvais rail VGPU/VSRAM | Événementiel (PMIC) | Commencer **sans écriture PMIC** (`mp_gpu_lkrails=1`, rails laissés par le preloadeur). `[EXPÉRIMENTAL]` |
| **Corruption du firmware SPI** | flash coreboot/UEFI | **Brique totale** (write-protect) | **Ne pas flasher** le firmware ; rester sur payload depthcharge USB. `[DÉMONTRÉ]` (contrainte) |
| **Verrou vboot** | depthcharge refuse un payload non-Linux | Boot bloqué (pas de brique) | Fallback : FIT Linux qui chaîne sur le payload. `[THÉORIQUE]` |
| **Panique XNU non redémarrable** | kernelcache panique au démarrage | Ne démarre pas (réversible) | Recovery ChromeOS (`Ctrl+D`/clé recovery), restaurer flags. `[DÉMONTRÉ]` (mécanisme) |
| **Panne GPU après power-on raté** | domaines MFG laissés allumés | Ne tient pas le reset | `mfgOff` vérifié ; décharge batterie ; stage0 peut re-initialiser. `[EXPÉRIMENTAL]` |
| **DMA/IOMUV 16 KiB** | pages XNU 16 KiB vs granularité MediaTek 4 KiB | Paniques / corruption mémoire | Mesurer (verrou V3) avant de dépendre du GPU. `[INCONNU]` |

**Points de restauration sûrs** : recovery ChromeOS (clé), mode développeur + `Ctrl+D`,
désactivation du boot USB (`dev_boot_usb=0`), débranchage de la clé USB. **Aucun de ces points
n'protège contre un flash du firmware SPI** — d'où l'interdiction de flasher.

---

## 11. Distinction finale : documenté / expérimental / jamais fait

### Documenté (présent dans un dépôt ou une source citeable)

- La chaîne boot CM1406 : coreboot → TF-A → depthcharge, pas d'UEFI. `[DÉMONTRÉ]`
- Le matériel Tarkin et sa matrice. `[DÉMONTRÉ]`
- L'existence et le fonctionnement de `mapple_gpu_mali` + `MappleGPU` sur **Mali-G57 MC2 / MT6781**.
  `[DÉMONTRÉ]`
- Le contract UAPI, les boot-args `mp_gpu*`, les 6 plages MMIO, 3 IRQ, power/clocks/régulateurs
  **tels qu'implémentés sur MT6781**. `[DÉMONTRÉ]`
- Le mécanisme de boot USB via depthcharge Developer Mode (`Ctrl+U`). `[DÉMONTRÉ]`
- Les outils de parsing Mach-O / boot_args / DTB de `macos-cm1406`. `[DÉMONTRÉ]`

### Expérimental (réalisable, partiellement validé ailleurs)

- L'adaptation de `MappleGPU` MT6781 → MT8189 : plausible mais **non entamée**, aucune mesure sur
  MT8189. `[EXPÉRIMENTAL]`
- Le bring-up GPU sans écriture PMIC (rails laissés par le preloadeur). `[EXPÉRIMENTAL]`
- Le port du service GICv3 / shim EL1 (code inspiré de Pectin/Open Mapple, pas testé sur MT8189).
  `[EXPÉRIMENTAL]`

### Inconnu / jamais fait sur MT8189

- **Démarrage de XNU** sur MT8189, même en console série. `[JAMAI FAIT]`
- **Affichage** (eDP/DSI) sous XNU. `[JAMAI FAIT]`
- **Accélération Metal** sur MT8189 (GPU alimenté, jobs, composition). `[JAMAI FAIT]`
- **Bureau macOS desktop** accéléré (seule preuve existante est iOS). `[JAMAI FAIT]`
- Les **valeurs exactes MT8189** : adresses Mali/mfgcfg/spm/topck/apmixed/infra, IRQ, table OPP,
  découpage MFG, adresses PMIC rails. `[INCONNU]`
- La **compatibilité du plugin Metal sous macOS** (vs iOS). `[INCONNU]`
- Le **dump/restauration du firmware SPI** sans programmateur. `[INCONNU]`

---

## 11.5 Relation avec le toolkit de compatibilité Linux du dépôt

Ce dépôt (`pilot-metal-macos`) contient déjà un **kit de compatibilité GPU** axé sur
**Linux + Mali-G57** (`docs/compatibility.md`, `docs/setup-guide.md`, `tools/pilot-*.sh`), qui
s'appuie sur le projet amont `boot-arch-linux-on-CM1406-asus-without-using-ssh` (v1.70) et qui
travaille **réellement sur la machine** (Hyprland, `gpuapp`, libmali/Mesa Zink). `[DÉMONTRÉ]`

Ce kit et le plan de portage présenté ici **ne se contredisent pas**, ils traitent deux choses
distinctes :

| | Toolkit Linux (dépôt) | Plan de portage (ce document) |
|---|---|---|
| **Cible** | Linux ARM sur CM1406 | XNU / **macOS ARM** sur CM1406 |
| **Pilote GPU** | libmali (blob ChromeOS) + Mesa/Zink | `mapple_gpu_mali` (Metal, open source) |
| **Statut** | **Fonctionne** sur la machine | **Non démontré** sur MT8189 (`[JAMAI FAIT]`) |
| **Preuve GPU** | Mali-G57 sous Linux | Mali-G57 MC2 sous **iOS** (MT6781), **pas macOS** |

La phrase absolue du README/`docs/compatibility.md` — « *aucune source n'est portable, et aucune
couche de compatibilité ne peut faire tourner macOS sur ce Chromebook* » — est **exacte pour la
pile Apple** (macOS/iOS et Metal d'Apple, verrouillés sur le matériel Apple). Elle ne doit pas
être lue comme un déni de l'existence d'un **pilote Metal open source pour Mali** : Open Mapple
en fournit un, validé sur le même GPU sous iOS. En revanche, **cela ne prouve pas macOS** : la
preuve existante est iOS, et le port XNU sur MT8189 reste inachevé.

**Conséquence pratique** : le toolkit Linux est la **seule voie graphique fonctionnelle aujourd'hui**
sur cette machine ; le plan de portage ci-dessus est une **voie de recherche**, réversible et
sans promesse, qui pourrait un jour aboutir à un macOS accéléré — mais rien n'est garanti, et
chaque étape (mesure, boot, port noyau, GPU) est conditionnée au résultat de la précédente.

---

## 12. Conclusion opérationnelle

Le pilote `mapple_gpu_mali` **existe et a déjà démontré Metal sur le même GPU** (Mali-G57 MC2),
mais sur un **autre SoC (MT6781) et sous iOS**. Faire tourner macOS accéléré sur le CM1406
consiste donc en :

1. **Mesurer** la plateforme MT8189 (stage0) pour lever les verrous EL2/GICv3/DMA — rien n'est
   garanti, et c'est la première étape.
2. **Porter XNU** sur MT8189 (GICv3, timer, eMMC, USB, PCIe, GPIO, I2C, PMIC).
3. **Re-porter `MappleGPU`** des constantes MT6781 aux constantes MT8189 (base, IRQ, clocks,
   power domains, régulateurs) via des patchs DTS, en gardant le mécanisme DT-driven existant.
4. **Alimenter et publier** le GPU, charger `MappleMTLDriver`, puis tenter un affichage/composition.

Le **GPU n'est plus le verrou absolu**, mais il reste une **tâche d'adaptation matérielle non
réalisée**, conditionnée à un port XNU complet qui, à ce jour, **n'a jamais été accompli sur ce
SoC**. Aucun résultat n'est garanti ; chaque étape doit être réversible et mesurée.
