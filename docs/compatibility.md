# Compatibilité matériel — ASUS Chromebook CM1406

Source : notes du projet amont `boot-arch-linux-on-CM1406-asus-without-using-ssh` (v1.70),
device `google,tarkin` / MediaTek MT8189 / Mali‑G57. Résumé factuel des états connus.

## Récapitulatif

| Domaine | État sur le CM1406 | Notes |
| --- | --- | --- |
| Boot USB en Developer Mode | ✅ Testé | `Ctrl+U` ou « Boot from external disk » |
| Écran intégré | ✅ Testé | |
| Clavier / touchpad | ✅ Testés | |
| Wi‑Fi MT7925 + `pacman` | ✅ Testé | |
| Hyprland sur Mali‑G57 | ✅ Testé | accélération GPU |
| niri + Vitrum Plus | ✅ Configuré | |
| Firefox sur GPU (`gpuapp`) | ✅ Testé | via Mesa Zink + Vulkan libmali |
| Haut-parleurs + audio BT | ✅ Testés | |
| Mode « smooth » | ✅ Optionnel | monte la fréquence GPU mini 390→526 MHz |
| Décodage vidéo matériel | ❌ Absent | la vidéo utilise le CPU |
| Suspend | ❌ Désactivé | l'écran s'éteint seulement à la fermeture |
| GDM | ⚠️ Déconseillé | écran noir dès la 1ʳᵉ touche (désactivé par défaut) |
| XFCE + SDDM | ⚠️ Expérimental | |
| Touchscreen | ❓ Non confirmé | |
| Entrée micro | ❓ Non confirmée | |
| Commutation jack casque | ❓ Non confirmée | |

## macOS / Apple « Metal »

**Non applicable, par construction :**

- Le CM1406 est **ARM** (MediaTek MT8189). macOS ne démarre que sur Apple Silicon / Mac Intel.
- Le projet *anathema* (macOS sur PC) vise uniquement le **x86_64** (Intel/AMD) — pas l'ARM.
- « Metal » est une API graphique propriétaire d'Apple, livrée uniquement dans macOS/iOS sur
  matériel Apple. Aucune source n'est portable, et aucune couche de compatibilité ne peut
  faire tourner macOS sur ce Chromebook.

L'accélération graphique réelle disponible ici est le **Mali‑G57** + **libmali** + **Mesa Zink**
(documenté dans `docs/setup-guide.md`).

## Notes de test

- Les tests automatisés du projet amont utilisent des mocks ; ils ne remplacent pas un test
  matériel réel.
- Les installations « propres » complètes (1ʳᵉ fois) et `tarkin-desktop` sur clé neuve ne
  sont pas toutes enregistrées comme testées ; les clés déjà configurées démarrent.
- N'utilise que des comptes et mots de passe jetables pour les tests.
