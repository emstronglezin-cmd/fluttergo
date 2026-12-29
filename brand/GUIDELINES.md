# Flutter Go — Charte d'identité visuelle

_Dernière mise à jour : novembre 2026 · v0.11.0 · À joindre à toute livraison
(cession, partenaires, revendeurs)._

## Concept « Link Go »

Un **anneau hexagonal** — la forme d'un maillon, donc du lien entre deux
appareils : votre PC et votre téléphone. Au centre, un **chevron ambre** : le
« go », l'action, l'impulsion d'un rechargement à chaud.

Le chevron pointe vers le haut, dans le sens où l'application se lance sur
l'écran réel. L'anneau reste ouvert : ce vide central évite que la marque ne
devienne une tache lorsque l'icône tombe à 16 px, dans la barre des tâches ou
le menu Démarrer.

Le badge est un carré arrondi bleu nuit. Il isole la marque sur n'importe quel
fond (clair, sombre, barre des tâches Windows) sans dépendre de la couleur du
support.

## Palette

| Rôle | Nom | Valeur |
|---|---|---|
| Primaire | Navy | `#102040` |
| Badge (dégradé vertical) | Navy clair → Nuit | `#1B2E58` → `#0A1428` |
| Rail de navigation | Nuit profond | `#0B1730` |
| Accent | Amber | `#FFB020` |
| Tracé | Blanc cassé | `#F8FAFF` |
| Statut OK | Green | `#1E9E57` |
| Statut vigilance | Amber | `#C98A00` |
| Statut échec | Red | `#D64545` |

Les couleurs de statut servent **uniquement** aux états (diagnostic,
connexion, partage) : jamais de façon décorative, jamais seules — chaque
pastille est accompagnée d'un texte.

Le couple navy/ambre est **volontairement distinct du bleu Flutter** : Flutter
Go est un outil indépendant du framework, qui n'appartient pas à son éditeur.

## Fichiers fournis (`brand/`)

| Fichier | Usage |
|---|---|
| `fluttergo_mark.svg` | Source vectorielle de référence (à utiliser pour tout nouveau support) |
| `fluttergo_mark.png` | Marque 1024 px avec badge, fond transparent |
| `png/fluttergo_{16..1024}.png` | Déclinaisons matricielles, chacune rasterisée depuis le vecteur |
| `fluttergo.ico` | Icône Windows multi-résolution (16 → 256), une image par taille |
| `fluttergo_mark_on_light.png` | Marque seule, tracé navy — pour fond clair |
| `fluttergo_mark_on_dark.png` | Marque seule, tracé blanc — pour fond sombre |
| `lockup_h_light.png` | Logo horizontal + « Flutter Go DESKTOP », fond clair |
| `lockup_h_dark.png` | Logo horizontal + « Flutter Go DESKTOP », fond sombre |
| `tools/generate_brand.py` | Générateur (CairoSVG + Pillow) : recrée **toutes** les ressources |

### Où la marque est intégrée

| Emplacement | Fichier alimenté |
|---|---|
| Fenêtre de l'application, barre des tâches, `Alt+Tab` | `gui/windows/runner/resources/app_icon.ico` |
| En-tête de la barre latérale de l'application | `gui/assets/brand/fluttergo_mark.png` |
| Raccourcis Menu Démarrer et Bureau, entrée de désinstallation | icône de `fluttergo_desktop.exe` (via `installer/fluttergo.iss`) |
| Assistant d'installation (icône du programme) | `SetupIconFile=..\brand\fluttergo.ico` |
| « Applications installées » de Windows | `UninstallDisplayIcon` |
| README et dossier de présentation | `brand/lockup_h_*.png` |
| Site public (favicon, marque) | `web/public/favicon.svg`, `web/public/brand-mark.png` |

## Règles d'usage

1. **Zone de protection** : au moins un quart de la hauteur du badge, de chaque
   côté. Rien d'autre n'y entre.
2. **Taille minimale** : 16 px. En dessous de 64 px, ne pas afficher le
   wordmark (« Flutter Go »).
3. Fond sombre → `lockup_h_dark.png` ; fond clair → `lockup_h_light.png`.
4. La marque seule ne s'utilise que sur un fond dont le contraste est vérifié
   (≥ 4.5) ; sinon, utiliser la version avec badge.
5. **Ne jamais** : étirer, pivoter, recolorer le chevron, substituer les
   couleurs de la palette, ajouter une ombre ou un dégradé supplémentaire,
   poser la marque sur un fond qui casse son contraste.
6. Typographie de l'interface : **Segoe UI** (Windows), titres en gras (800),
   wordmark en capitales espacées. Police de code : **Consolas**.
7. Toute nouvelle déclinaison doit être **régénérée** depuis
   `tools/generate_brand.py`, jamais retouchée à la main : le SVG, les PNG et
   l'ICO restent ainsi rigoureusement identiques.

## Régénérer les ressources

```bash
pip install cairosvg pillow
python3 brand/tools/generate_brand.py
```

Le script réécrit `brand/*`, `brand/png/*` et le favicon du site. Après
régénération, recopier l'icône du runner Windows :

```bash
cp brand/fluttergo.ico gui/windows/runner/resources/app_icon.ico
```

## Vérification avant diffusion

- [ ] Le bon fichier pour le bon contexte (SVG ≠ ICO ≠ lockup)
- [ ] Contraste vérifié sur tous les fonds utilisés (clair, sombre, barre des tâches)
- [ ] Mentions et licence (MIT) présentes sur les supports distribués
- [ ] Aucune ressource graphique issue du framework Flutter dans le paquet livré
