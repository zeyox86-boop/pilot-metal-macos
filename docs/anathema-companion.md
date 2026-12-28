# Compagnon Anathema — macOS sur PC x86_64

> ⚠️ **Ce chemin ne concerne PAS le Chromebook CM1406.** Anathema vise les **PC x86_64**
> (Intel/AMD). Le CM1406 est **ARM** (MediaTek MT8189) : Anathema ne peut pas y démarrer
> (ISA ARM vs x86_64, et firmware Coreboot/Depthcharge vs UEFI). Si « mon PC » = le
> Chromebook, utilise plutôt `docs/setup-guide.md` (Linux + GPU Mali‑G57). Ce document
> s'applique uniquement si tu as un **PC Intel/AMD 64 bits à part**.

Ce dépôt ne contient pas Anathema (son code n'est pas recopié ici). Il fournit un
**compagnon** original (MIT) qui prépare et vérifie une installation Anathema sur un PC
x86_64, inspiré de l'architecture du projet amont
[summythq/anathema](https://github.com/summythq/anathema) (installer 0.1.3 / macOS 27.3 26C62).

## Que fait Anathema

Son propre README : *« Anathema boots Apple's native x86_64 macOS 27.3 kernel on PCs from
our own Rust UEFI loader. No OpenCore, no ARM emulation. »* Un chargeur UEFI Rust
(`anathema-xboot`) démarre le noyau Intel d'Apple, patché en mémoire, avec une collection de
kext du projet ; les programmes arm64e sont recompilés en x86_64 à l'avance (`m27aot`).

## Prérequis matériels (extrait de `docs/hardware.md`)

- **Processeur** : Intel 4ᵉ–10ᵉ gen idéal ; AMD Ryzen expérimental ; 11ᵉ–14ᵉ gen = code neuf,
  testé en VM seulement ; Pentium/Celeron/Atom basse conso risquent de bloquer au démarrage.
- **BIOS/UEFI** : mode UEFI, **Secure Boot OFF**, **Resize BAR OFF** (BitLocker : sauve la clé
  de récupération d'abord).
- **Graphismes** : **non accélérés sur la plupart des PC** (pilotes GPU en développement,
  NVClean/NVIDIA en bêta). Rendu logiciel sinon.
- **Réseau** : **Ethernet conseillé**. Wi‑Fi intégré nouveau, lent, pour quelques cartes
  (Intel AC9260+, MediaTek MT7921/22, RTL8852CE…).
- **Portables** : pilotes clavier/pavé tactiles inclus mais testés en simulation ; garde un
  clavier/souris USB de secours.

## Chemin A — Beta 1 (flasher USB), recommandé pour les testeurs

Le plus simple : une petite clé USB live télécharge macOS depuis Apple et construit Anathema
sur le disque du PC. Les apps ne font que préparer la clé (vérifient SHA‑256 + signature de
release, écrivent la clé, relisent pour contrôler).

1. **Vérifie le PC** (x86_64, UEFI, Secure Boot off, Resize BAR off) :
   ```bash
   bash tools/pilot-pc-compat.sh
   ```
2. **Récupère le flasher Linux** et vérifie son intégrité :
   ```bash
   bash tools/fetch-anathema.sh
   ```
3. **Décompresse et lance** l'application (GTK4) :
   ```bash
   tar xzf Anathema-linux-*.tar.gz && cd Anathema-linux-*/ && ./anathema-installer
   ```
4. **Choisis la clé USB** dans l'app, laisse-la écrire et vérifier, puis démarre le PC
   dessus (menu de boot UEFI, Secure Boot off).
5. **Arrête-toi** à l'écran de connexion / bureau / iCloud pour un test de démarrage. N'utilise
   que des **identifiants de test jetables**.

## Chemin B — Build depuis les sources (Linux)

Nécessite un hôte **x86_64 Linux avec KVM**, ~**170 Go libres** au pic, Rust (rustup) +
`rustup target add x86_64-unknown-uefi`, clang ≥ 17, et **un Mac pour construire le runtime
AOT** (`m27aot --build-rt`, requis par l'étape 40). Voir `docs/m27-linux.md` du projet amont
(pipeline `tools/m27/r273/pipeline`, `TAHOE=none INSTALL=host`).

```bash
# Paquets (Arch) : base-devel clang lld make git curl python zstd openssl qemu-base edk2-ovmf socat netpbm dosfstools mtools
export WORK="$HOME/m27pipe-26C62" DEB=local DEBDIR="$WORK/deb" INSTALL=host M27_DMG=apple TAHOE=none M27_KEXT_LINUX=1
# récupère KDK 26C60 + headers, puis : cd tools/m27/r273/pipeline && ./run.sh
```

C'est un parcours de recherche ; le Beta 1 (chemin A) suffit pour tester le démarrage.

## Avertissements (du projet amont)

- **Expérimental, non audité.** Utilise des comptes/mots de passe de test jetables uniquement.
  Les vérifications de signature, d'entitlements et de sandbox restent relaxées ; le système
  n'est pas un Mac : traite la machine comme un environnement de test non fiable.
- macOS est téléchargé **depuis Apple, avec ton propre identifiant Apple** ; respecte la licence
  Apple. Ce compagnon n'héberge ni ne contourne aucun téléchargement Apple.
- Pour test/développement uniquement. Ne convient pas à un usage de production.
