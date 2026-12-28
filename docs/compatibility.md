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
  matériel Apple. **Aucune source de la pile Apple n'est portable**, et aucune couche de
  compatibilité ne peut faire tourner **macOS** sur ce Chromebook.

> **Nuance (à titre de recherche, sans promesse).** Cette affirmation concerne la pile **Apple**.
> Elle n'exclut pas l'existence d'un **pilote Metal open source pour Mali** : le projet
> [`open-mapple/mapple_gpu_mali`](https://github.com/open-mapple/mapple_gpu_mali) en fournit un,
> **déjà validé sur le même GPU (Mali‑G57 MC2)** — mais sous **iOS**, sur un autre SoC
> (MT6781), **jamais sous macOS** et **jamais sur MT8189**. Porter XNU + ce pilote sur le CM1406
> est une voie de recherche **non démontrée**, conditionnée à un port noyau complet qui n'a jamais
> été accompli sur ce SoC. C'est un objet d'étude, **pas une fonctionnalité** de ce kit.

L'accélération graphique réelle disponible ici est le **Mali‑G57** + **libmali** + **Mesa Zink**
(documenté dans `docs/setup-guide.md`).

## Voies théoriques non démontrées (recherche)

**macOS accéléré sur CM1406 par portage de `mapple_gpu_mali`** — voie documentée dans
`portage-mapple-gpu-mali-cm1406.md`. Statut honnête :

- **Fait** : le pilote Metal Mali existe et a démontré Metal sur un Mali‑G57 MC2 (sous iOS, MT6781).
- **À faire** : port XNU sur MT8189 (GICv3, timer, eMMC, USB, PCIe, GPIO, I2C, PMIC) + adaptation
  des constantes GPU MT6781 → MT8189 (base, IRQ, clocks, power domains, régulateurs).
- **Jamais fait** : démarrage de XNU, affichage, ou accélération Metal sur MT8189 ; macOS desktop
  accéléré (la preuve existante est iOS uniquement).

Ce n'est **pas** une alternative fonctionnelle au toolkit Linux ci-dessus : c'est un plan de
recherche réversible (boot USB, sans flash de firmware), sans garantie de résultat.

## Notes de test

- Les tests automatisés du projet amont utilisent des mocks ; ils ne remplacent pas un test
  matériel réel.
- Les installations « propres » complètes (1ʳᵉ fois) et `tarkin-desktop` sur clé neuve ne
  sont pas toutes enregistrées comme testées ; les clés déjà configurées démarrent.
- N'utilise que des comptes et mots de passe jetables pour les tests.
