# Flutter Go — Charte d'identité visuelle

_Mise à jour : novembre 2026 · À joindre à toute livraison (cession, partenaires presse, revendeurs)._

## Concept « Comet Link »

Deux appareils — un écran **desktop** (bas à gauche) et un **téléphone** (haut à droite) —
reliés par un **rayon ambre** : c'est la promesse tenue par le produit — relier votre
poste de développement aux appareils, se connecter sans câble, voir le résultat
**sur l'écran réel** immédiatement.

Le badge est un carré arrondi bleu nuit qui signe toutes les déclinaisons
(application, installateur, favicon, icônes bureau). Le glyphe reste lisible
à 16 px comme à 1024 px.

## Palette

| Rôle | Nom | Valeur |
|---|---|---|
| Primaire | Navy | `#102040` |
| Badge (dégradé vertical) | Navy clair → nuit | `#16264A` → `#0A1428` |
| Accent | Amber | `#FFB020` |
| Amber profond | Amber Deep | `#E09A00` |
| Amber lumière | Amber Highlight | `#FFD05C` |
| Glyphe (traits) | Blanc cassé | `#F8FAFF` |
| Statut OK / warn / échec | — | `#3DDC84` / `#FFC94D` / `#FF6B6B` |

Les couleurs de statut servent **uniquement** aux états (diagnostic, connexion,
partage). Elles ne sont jamais décoratives.

La « navy & amber » est **volontairement distincte du bleu Flutter** : Flutter Go
est un outil indépendant du framework Flutter (marque de son éditeur).

## Fichiers fournis (`brand/`)

| Fichier | Usage |
|---|---|
| `fluttergo_mark.svg` | Source vectorielle de référence |
| `fluttergo_mark.png` / `png/fluttergo_{16..1024}.png` | Marque matricielle (toutes tailles) |
| `fluttergo.ico` | Icône Windows multi-résolution (16→256) |
| `lockup_h_dark.png` | Lockup horizontal, fond sombre |
| `lockup_h_light.png` | Lockup horizontal, fond clair |
| `tools/generate_brand.py` | Générateur (Pillow), pour recréer chaque ressource |

## Règles d'usage

1. **Zone de protection** : un quart de la hauteur du badge de chaque côté. Rien d'autre n'y entre.
2. **Taille minimale** : 16 px (numérique) ; en dessous, ne pas afficher le wordmark.
3. **Fond sombre** → `lockup_h_dark.png` ; **fond clair** → `lockup_h_light.png`.
4. La marque isolée (sans badge) n'est pas autorisée hors des lockups officiels.
5. **Ne jamais** : étirer, pivoter, recolorer le rayon ou le glyphe, substituer
   les couleurs de la palette, appliquer de ombre portée/dégradé supplémentaire,
   placer la marque sur un fond qui casse son contraste.
6. Le favicon est `web/public/favicon.svg` (même géométrie, fond transparent).
7. Typographie : **Segoe UI** (interface Windows) ; titres en gras (800) ;
   wordmark en capitales espacées.
8. Toute nouvelle déclinaison doit être régénérée depuis `tools/generate_brand.py`
   pour rester synchronisée avec le SVG de référence.

## Vérification avant diffusion

- [ ] Le bon fichier pour le bon contexte (SVG ≠ ICO ≠ lockup)
- [ ] Contraste ≥ 4.5 sur fonds utilisés
- [ ] Mentions & licence préservées (MIT) sur les supports
