# Kit de portage concret — `mapple_gpu_mali` sur CM1406 (MT8189)

> **Statut : EXPERIMENTAL / NON BOOTANT.** Ce kit **ne fait pas booter macOS** sur le CM1406.
> Il contient la tentative réelle et structurée : les pièces compilables qu'on peut écrire
> **sans matériel ni valeurs mesurées**, plus des marqueurs explicites pour les blocages.
> Aucune promesse de résultat. Voir `../portage-mapple-gpu-mali-cm1406.md` pour le plan complet.

## Autonomie

Le kit est **autonome** : il contient son propre **stage0** (`boot/stage0/`, vendored de
`macos-cm1406` sous MIT), ses scripts de build/empaquetage, son DT et ses squelettes GPU. Il ne
dépend d'aucun clone externe pour être construit. **Autonome ≠ bootable** : autonome signifie
qu'il est self-contained ; il reste **non bootant pour macOS**, car le payload XNU/macOS pour
MT8189 n'existe pas.

**Le stage0 est réellement construit** : le `Makefile` auto-détecte **Zig** (ou
`aarch64-linux-gnu-gcc`) et produit un binaire AArch64 bootable (`stage0.bin`, entry
`0x40080000`). C'est un **payload de diagnostic** qui boote, mesure la plateforme et
journalise — **pas macOS**.

## Pourquoi ce kit ne boote pas (aussi)

Pour que macOS démarre sur le CM1406, il faut, **dans l'ordre**, des pièces qui **n'existent pas**
aujourd'hui :

1. **Un payload depthcharge** qui accepte un noyau qui n'est pas Linux — question non tranchée.
2. **Un XNU porté sur MT8189** : GICv3, timer, eMMC, USB, PCIe, GPIO, I2C, PMIC. Aucun noyau XNU
   n'a jamais démarré sur ce SoC (`[JAMAI FAIT]`).
3. **Les valeurs MT8189 mesurées** : adresses Mali/mfgcfg/spm/topck/apmixed/infra, 3 IRQ, clocks,
   découpage MFG, rails PMIC. Toutes `[INCONNU]`, à lire dans `mt8189-skywalker-tarkin.dts`.
4. **Un pilote d'affichage** eDP/DSI + AppleCLCD.
5. **Le chemin Metal sous macOS** (la preuve existante est iOS, `[INCONNU]`).

Ce kit fournit les **outils et squelettes** pour 1–3 ; il ne fournit **pas** 2 (XNU porté) et **pas**
les valeurs mesurées de 3.

## Contenu

| Chemin | Rôle | Statut |
|---|---|---|
| `dts/mt8189-skywalker-tarkin-mapple.dtsi` | Template DTS exposant le GPU au noyau Apple (6 plages MMIO + 3 IRQ + power/clocks/régulateurs) | Skeleton — valeurs `[INCONNU]` à remplir |
| `boot/build-fit-tarkin.sh` | Empaquette stage0/XNU + DTB Tarkin en FIT/vboot signé (depthcharge, `Ctrl+U`) | `[EXPÉRIMENTAL]` — besoin de `futility` et des clés de dev |
| `boot/prepare-usb.sh` | Prépare la clé USB pour le dual-boot (gardes-fous contre l'eMMC interne) | `[EXPÉRIMENTAL]` — mécanisme prêt, payload manquant |
| `boot/stage0-build.sh` | Construit le stage0 **autonome** du kit et empaquette en FIT/vboot | `[EXPÉRIMENTAL]` — code vendored MIT, jamais exécuté sur Tarkin |
| `boot/stage0/` | Code stage0 **autonome** (vendored de `macos-cm1406`, MIT) : `start.S`, `main.c`, `fdt_min.*`, `log.*`, `linker.ld`, `Makefile` | `[DÉMONTRÉ]` (code) / `[JAMAI FAIT]` (exécuté sur Tarkin) |
| `boot/BOOT_CHAIN.md` | Chaîne de boot adaptée + les 4 portes (P1–P4) et leurs blocages | `[DÉMONTRÉ]` (structure) / `[JAMAI FAIT]` (P4 XNU) |
| `kernel/mapple_gpu_mt8189_cfg.h` | Configuration MT8189 de MappleGPU : constantes à remplir depuis le DT Tarkin | Skeleton — `TODO` explicites |
| `kernel/mtk_gpu_probe_mt8189.c` | Probe GPU MT8189 (identité, power, clocks) inspiré du MT6781, à adapter | `[EXPÉRIMENTAL]` — `TODO` |

## Comment utiliser (sur un PC, sans la machine)

```sh
# 1. Inventaire du DT Tarkin (depuis une image ChromeOS)
git clone https://github.com/lino739815-ai/macos-cm1406
cd macos-cm1406
python3 tools/device-tree/extract_dtb.py <image-chromeos>.bin --out dtb/
python3 tools/device-tree/dts_scan.py dtb/dtb-XXXXXXXX.dtb

# 2. Remplir les TODO des fichiers de ce kit avec les valeurs mesurées/extraites
#    - dts/mt8189-skywalker-tarkin-mapple.dtsi
#    - kernel/mapple_gpu_mt8189_cfg.h
#    - kernel/mtk_gpu_probe_mt8189.c

# 3. Empaqueter le payload (nécessite futility + clés de dev ChromeOS)
bash ../portage/boot/build-fit-tarkin.sh stage0.bin dtb/tarkin.dtb
```

## Dual-boot macOS / ChromeOS via clé USB

Le CM1406 **dual-boote via clé USB** : depthcharge, en **Developer Mode**, charge une image
depuis une clé USB à l'écran de vérification ChromeOS avec **`Ctrl+U`** (ou « Boot from external
disk »). C'est le **même mécanisme déjà prouvé** par le projet Arch Linux ARM
(`boot-arch-linux-on-CM1406` v1.70) sur cette machine. **ChromeOS reste intact** sur l'eMMC : on
ne touche **jamais** `/dev/mmcblk0`.

**Mécanisme = OK. Payload = manquant.** La clé USB et le flux de boot existent ; ce qui manque
pour que ça démarre en **macOS**, c'est le **payload XNU/macOS bootable pour MT8189** (voir plus
bas). Deux options de dual-boot :

| Action | Résultat |
|---|---|
| Clé retirée / pas de `Ctrl+U` | ChromeOS démarre normalement (eMMC intact) |
| Clé branchée + `Ctrl+U` | depthcharge charge le payload FIT/vboot sur la clé |

### Étapes (dès qu'un payload XNU/macOS existe)

```sh
# 1. Empaqueter le payload + DTB Tarkin en image FIT/vboot
bash portage/boot/build-fit-tarkin.sh stage0.bin dtb/tarkin.dtb fit-tarkin.bin

# 2. Préparer la clé USB (garde-fou : refuse l'eMMC interne)
bash portage/boot/prepare-usb.sh fit-tarkin.bin /dev/sdX

# 3. Boot dual :
#    - clé retirée  → ChromeOS
#    - clé + Ctrl+U → le payload XNU/macOS
```

> **Statut honnête** : `build-fit-tarkin.sh` et `prepare-usb.sh` préparent **le mécanisme**. Le
> payload bootable **n'existe pas** pour MT8189, donc le dual-boot macOS n'est **pas fonctionnel
> aujourd'hui**. La seule chose dual-boot **réellement fonctionnelle** sur cette machine est
> Linux (Mali-G57) via le toolkit amont.

## Ce qui est encore impossible à faire ici

- **Compiler XNU** pour MT8189 : le kernelcache Apple est fermé ; la build nécessite l'SDK XNU /
  KDK et des patches MediaTek qui n'existent pas pour MT8189.
- **Mesurer** : sans le matériel et un dump de firmware, aucune adresse/IRQ/clock MT8189 valide.
- **Démarrer** : pas de chaîne boot fonctionnelle macOS sur ce SoC.

Ce kit est une **base de travail**, pas un système bootable.
