# Chaîne de boot adaptée — CM1406 (MT8189) → XNU/macOS

> **Objectif** : adapter la chaîne de boot pour que le CM1406 puisse dual-booter
> macOS via clé USB. **Statut : mécanisme adapté ; payload manquant.** Ça ne boote pas
> macOS aujourd'hui. Aucune promesse de résultat.

## La chaîne cible

```
BootROM → coreboot → TF-A BL31 (EL3) → depthcharge
        → [payload FIT/vboot sur clé USB, Ctrl+U]
        → stage0 (mesure)  → handoff (boot_args + DT Apple + trust cache)
        → XNU kernelcache (MappleGPU inclus)
```

## Les 4 portes de la chaîne (toutes bloquées sans matériel/artifacts)

| Porte | Ce qu'il faut | État réel |
|---|---|---|
| **P1 — depthcharge accepte un payload non-Linux** | Un FIT dont « kernel » n'est pas un noyau Linux | `[THÉORIQUE]` — non tranché. Si refus : un noyau Linux minimal chaîne sur le payload |
| **P2 — stage0** | Mesurer `CurrentEL`, `MIDR`, `ID_AA64*`, GIC, `/memory`, `GPU_ID` | Code existant (`macos-cm1406/boot/architecture/stage0/`), **jamais compilé ni exécuté sur Tarkin** |
| **P3 — handoff** | `boot_args` ARM64, DT Apple, trust cache (AMFI), shim EL1 | `[THÉORIQUE]` — non implémenté |
| **P4 — XNU pour MT8189** | GICv3, timer, eMMC, USB, PCIe, GPIO, I2C, PMIC + kernelcache | `[JAMAI FAIT]` — **aucun XNU n'a démarré sur MT8189** |

**Porte critique = P4.** Tant qu'il n'y a pas de XNU bootable pour MT8189, la chaîne
s'arrête à stage0. Aucune adaptation de code ne peut franchir P4 sans le noyau et le
matériel.

## Ce qui est adapté dans ce kit

- `build-fit-tarkin.sh` — empaquette stage0/XNU + DTB Tarkin en FIT/vboot (porte P1/P2).
- `stage0-build.sh` — compile le stage0 de `macos-cm1406` pour Tarkin et l'empaquette.
- `prepare-usb.sh` — clé USB de dual-boot (`Ctrl+U`), ChromeOS préservé.
- `../dts/mt8189-skywalker-tarkin-mapple.dtsi` — DT exposant le GPU (porte P4, GPU).
- `../kernel/*` — adaptation MT8189 de MappleGPU (porte P4, GPU).

## Ce qui manque pour que ça boote (irréductible ici)

1. **Un XNU/macOS bootable pour MT8189** — kernelcache Apple fermé, aucun port existant.
2. **Les valeurs MT8189 mesurées** — adresses/IRQ/clocks/PMIC (toutes `TODO`).
3. **Un dump de firmware / le matériel** — pour mesurer et valider P1–P4.

## Flux de test (quand les artefacts existent)

```sh
# 1. stage0 : mesurer la plateforme (réversible, UART/pstore)
bash portage/boot/stage0-build.sh
# → produit stage0.bin ; empaqueter + clé
bash portage/boot/build-fit-tarkin.sh stage0.bin dtb/tarkin.dtb
bash portage/boot/prepare-usb.sh fit-tarkin.bin /dev/sdX
# boot → Ctrl+U → lire le journal stage0 (CurrentEL, GIC, GPU_ID, mémoire)

# 2. handoff → XNU : une fois P1–P4 franchies
#    (boot_args + DT Apple + kernelcache MappleGPU)
bash portage/boot/build-fit-tarkin.sh xnu-payload.bin dtb/tarkin-apple.dtb
```

## Verdict

La **chaîne est adaptée au maximum** : empaquetage, clé, DT, squelettes GPU. Ce qui
empêche le boot est **l'absence du payload XNU/macOS pour MT8189** et des valeurs
mesurées — pas le code de ce kit.
