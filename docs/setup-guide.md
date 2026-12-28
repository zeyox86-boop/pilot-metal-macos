# Guide d'installation — Linux + pilotes GPU sur le CM1406

Objectif : installer Arch Linux ARM sur une clé USB et faire tourner le bureau (**Hyprland**)
sur le GPU **Mali‑G57**, puis activer l'accélération GPU pour les applications Wayland.

> Prérequis matériels
> - ASUS Chromebook CM1406 en **Developer Mode**.
> - Clé USB / SSD USB ≥ 8 Go (tout le contenu sera effacé).
> - Connexion Wi‑Fi (un partage de connexion smartphone fonctionne).
> - Utilise une machine que tu possèdes (un Chromebook géré peut bloquer le Developer Mode).

## Étape 0 — Vérifier la compatibilité

Depuis ChromeOS, ouvre `crosh` (`Ctrl+Alt+T`) → `shell`, puis (après avoir récupéré ce dépôt) :

```bash
bash tools/pilot-compat.sh
```

Doit répondre `COMPATIBLE` (carte `google,tarkin`, architecture `aarch64`).

## Étape 1 — Récupérer le projet amont

```bash
bash tools/fetch-upstream.sh 1.70
cd boot-arch-linux-on-CM1406-asus-without-using-ssh-1.70
```

(Ou télécharge la source ZIP de la release v1.70 depuis GitHub dans « Téléchargements ».)

## Étape 2 — Installer la clé USB

Depuis ChromeOS, décompresse le ZIP et lance l'installateur depuis VT2
(`Ctrl+Alt+Refresh`, login `chronos`) :

```bash
cd /var/tmp
bsdtar -xf ~/MyFiles/Downloads/<zip>.zip
cd <dossier-extrait>
sudo bash install.sh
```

- Vérifie le périphérique cible affiché ; retape son chemin pour confirmer avant effacement.
  L'installateur **refuse** le disque interne.
- L'installateur télécharge la racine Arch Linux ARM, écrit la clé et demande un mot de passe
  pour `alarm`. Un mot de passe court (8+ caractères, sans « alarm ») est imposé hors `--keymap us`.
- Une installation interrompue reprend avec la même commande.

## Étape 3 — Premier démarrage

Reboote avec la clé connectée ; à l'écran de vérification ChromeOS, `Ctrl+U`.

- Le 1ʳᵉ démarrage installe la pile GPU, l'audio et les fichiers Hyprland (Wi‑Fi requis,
  20–60 min), puis redémarre vers un terminal.
- Choisis un bureau (sans `sudo`) :

```bash
tarkin-desktop --hyprland     # Hyprland sur le Mali‑G57 (recommandé)
tarkin-desktop --niri         # niri + Vitrum Plus
tarkin-desktop --none         # sans bureau
```

Raccourcis : `Super+Enter` terminal, `Super+D` menu, `Super+E` fichiers, `Super+Q` fermer,
`Super+L` verrouiller. `F6/F7` luminosité, `F8` rétro-éclairage clavier, `F13/F14` volume.

## Étape 4 — Activer l'accélération GPU des applications

Depuis un terminal du bureau Hyprland (utilisateur `alarm`, sans `sudo`) :

```bash
bash ~/install-gpuapp.sh
gpuapp --check        # « apps on the GPU: yes (...zink...Mali...) »
gpuapp firefox        # Firefox rendu sur le GPU (ferme d'abord le Firefox normal)
```

`gpuapp` utilise **Mesa Zink** au-dessus du pilote **Vulkan** du libmali ChromeOS.
Limitations : applications **Wayland** uniquement (X11 échoue), Chromium/Electron et Qt Quick
retombent sur le CPU, le décodage vidéo reste sur le CPU.

## Étape 5 — Vérifier la pile GPU

```bash
bash tools/pilot-gpu-report.sh
```

Doit montrer `/dev/mali0`, `/dev/dri/renderD128`, le module Mali, `libmali.so.0` présent, et
un bureau détecté « sur libmali ». `sudo tarkin-diag` produit un rapport complet.

## Dépannage rapide

| Symptôme | Action |
| --- | --- |
| ChromeOS démarre au lieu de la clé | `sudo bash scripts/repair-boot.sh` (depuis le dossier extrait) |
| Écran noir / bloqué sur le logo | Boot ChromeOS → VT2 → `sudo bash scripts/check-usb.sh` |
| « No usable libmali » | `bash ~/install-hyprland.sh --mali-source /chemin/libmali.so --no-autostart` |
| Premier démarrage bloqué | `tail -n 40 /var/log/tarkin-firstboot.log` ; motif dans `/var/lib/tarkin/firstboot.reason` |

Référence complète : dépôt amont, fichiers `docs/` et `README.md` (v1.70).
