# Kit de portage concret — `mapple_gpu_mali` sur CM1406 (MT8189)

> **Statut : EXPERIMENTAL / NON BOOTANT.** Ce kit **ne fait pas booter macOS** sur le CM1406.
> Il contient la tentative réelle et structurée : les pièces compilables qu'on peut écrire
> **sans matériel ni valeurs mesurées**, plus des marqueurs explicites pour les blocages.
> Aucune promesse de résultat. Voir `../portage-mapple-gpu-mali-cm1406.md` pour le plan complet.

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

## Ce qui est encore impossible à faire ici

- **Compiler XNU** pour MT8189 : le kernelcache Apple est fermé ; la build nécessite l'SDK XNU /
  KDK et des patches MediaTek qui n'existent pas pour MT8189.
- **Mesurer** : sans le matériel et un dump de firmware, aucune adresse/IRQ/clock MT8189 valide.
- **Démarrer** : pas de chaîne boot fonctionnelle macOS sur ce SoC.

Ce kit est une **base de travail**, pas un système bootable.
