# pilot-metal-macos — Compatibilité GPU pour l'ASUS Chromebook CM1406

> ⚠️ **Pourquoi ce nom, et pourquoi pas macOS.** Ce dépôt s'appelle `pilot-metal-macos`
> mais il ne fait **pas** tourner macOS ni les pilotes « Metal » d'Apple. Explication en une
> phrase : l'ASUS Chromebook CM1406 est un PC **ARM** (MediaTek MT8189 / Mali‑G57), alors
> que macOS et « Metal » sont verrouillés sur le matériel Apple, et le projet *anathema*
> (macOS sur PC) ne vise que les PC **x86_64** (Intel/AMD). Aucune de ces deux voies ne peut
> démarrer sur ce Chromebook. Ce qui est **réellement possible** sur cette machine, c'est
> Linux avec accélération graphique matérielle via le GPU **Mali‑G57**. C'est l'équivalent
> « pilotes graphiques » de ce que tu cherchais — et c'est exactement ce que fait ce kit.

## Deux chemins, selon ton matériel

| Ton PC | Chemin | Résultat |
| --- | --- | --- |
| ASUS Chromebook CM1406 (ARM, MediaTek) — *ton matériel confirmé* | Linux + GPU Mali‑G57 (`docs/setup-guide.md`) | Accélération graphique réelle sur la machine |
| PC Intel/AMD 64 bits **séparé** (x86_64) | Anathema / macOS 27.3 (`docs/anathema-companion.md`) | macOS sur PC (Beta 1, expérimental) |

> ⚠️ **Anathema ne peut PAS démarrer sur le Chromebook** (ARM vs x86_64, et Coreboot vs UEFI).
> Si « mon PC » = le Chromebook, seul le chemin Linux GPU s'applique. (Tu as confirmé n'avoir
> *que* le Chromebook — le chemin Anathema ne sert que si tu as par ailleurs un PC x86_64.)

## Ce que ce dépôt contient

Un **kit de compatibilité** pour faire fonctionner la pile GPU du CM1406 sous Linux :

| Chemin | Rôle |
| --- | --- |
| `docs/compatibility.md` | Matrice matériel : qu'est-ce qui marche / ne marche pas sur le CM1406 |
| `docs/setup-guide.md` | Installation pas à pas (Linux + pilotes GPU Mali‑G57) |
| `tools/pilot-compat.sh` | Vérifie que la machine est bien un CM1406 (`google,tarkin`, aarch64) |
| `tools/pilot-gpu-report.sh` | Rapport d'état de la pile GPU (nœuds DRM, libmali, Vulkan, bureau sur GPU) |
| `tools/fetch-upstream.sh` | Télécharge la release v1.70 du projet amont sur le Chromebook |
| `docs/anathema-companion.md` | Guide compagnon Anathema (PC x86_64 uniquement, pas le Chromebook) |
| `tools/pilot-pc-compat.sh` | Vérifie qu'un PC est une cible x86_64 / UEFI / Secure Boot off |
| `tools/fetch-anathema.sh` | Télécharge le flasher Linux Anathema et vérifie son SHA‑256 |

La **vraie pile de pilotes GPU** (le blob `libmali` de ChromeOS + Mesa/Zink) est fournie par
le projet amont [`boot-arch-linux-on-CM1406-asus-without-using-ssh`](https://github.com/codebutnotnerd/boot-arch-linux-on-CM1406-asus-without-using-ssh)
(v1.70). Nous ne la réimplémentons pas : ses binaires propriétaires (extraits de ChromeOS)
ne peuvent pas être recréés ici, et sa licence (PolyForm Noncommercial) interdit la
redistribution de son code. Ce dépôt est donc un **compagnon** qui prépare, vérifie et
documente l'installation.

## Démarrage rapide (sur le Chromebook, depuis ChromeOS)

```bash
# 1. Récupère la release amont v1.70
bash tools/fetch-upstream.sh 1.70
cd boot-arch-linux-on-CM1406-asus-without-using-ssh-1.70

# 2. Vérifie la compatibilité matérielle
bash tools/pilot-compat.sh        # (ou : depuis le dossier extrait)

# 3. Installe Arch Linux ARM sur la clé USB
sudo bash install.sh

# 4. Premier démarrage, puis choisis un bureau GPU
tarkin-desktop --hyprland          # Hyprland sur le Mali‑G57

# 5. Active l'accélération GPU pour les apps Wayland (Firefox, etc.)
bash ~/install-gpuapp.sh
gpuapp --check                     # doit répondre « apps on the GPU: yes »
```

## Démarrage rapide — Anathema (PC x86_64 uniquement, PAS le Chromebook)

```bash
bash tools/pilot-pc-compat.sh     # vérifie x86_64 / UEFI / Secure Boot off / Resize BAR off
bash tools/fetch-anathema.sh      # télécharge le flasher Linux + vérifie SHA-256
tar xzf Anathema-linux-*.tar.gz && cd Anathema-linux-*/ && ./anathema-installer
# puis suis docs/anathema-companion.md (Beta 1 flasher)
```

## « Metal » sur ce PC, en réalité

Il n'y a pas d'API « Metal » sur un Chromebook. L'accélération graphique équivalente repose
sur :

- **Mali‑G57** (GPU ARM) + le pilote userspace **libmali** fourni par ChromeOS ;
- **Mesa Zink** qui traduit OpenGL vers **Vulkan** via le pilote Vulkan du libmali ;
- **Hyprland** / **niri** qui s'affichent directement sur le GPU ;
- **`gpuapp`** qui lance n'importe quelle app Wayland sur le GPU (ex. `gpuapp firefox`).

C'est le « pilote graphique » le plus proche du but initial, et il fonctionne réellement
sur ta machine.

## Avertissements

- Projet amont **expérimental** : utilise des comptes de test, pas tes vrais mots de passe.
- Pas de **décodage vidéo matériel** (le CPU s'en charge) ; **suspend** désactivé ; le
  **touchscreen / micro / jack** ne sont pas confirmés. Voir `docs/compatibility.md`.
- Ce dépôt (outils + docs) est sous **MIT** ; le projet amont reste sous sa propre licence.
