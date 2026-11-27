# Notes de version — Flutter Go v0.11.0

**Date de publication :** 21 novembre 2026
**Tag :** v0.11.0
**Commit :** 1cb1939

---

## Téléchargements

| Fichier | Taille | SHA-256 |
|---|---|---|
| `FlutterGo-Setup-0.11.0.exe` | 13,0 Mo | 166f0f89... |
| `FlutterGo-Portable-0.11.0.zip` | 15,1 Mo | 30a23dd5... |
| `SHA256SUMS.txt` | 191 o | — |

## Principaux changements

### Identité visuelle : nouvelle marque « Link Go »
- Remplacement du logo « Comet Link » (v0.10.0) par « Link Go » : anneau
  hexagonal + chevron ambre sur badge navy.
- Rasterisation depuis le vecteur (CairoSVG) — netté à 16 px comme à 1024 px.
- Nouvelles variantes et charte documentée (`brand/GUIDELINES.md`).

### Finition de l'application desktop
- Thème unifié avec typographie explicite dans chaque style.
- Bandeau de contexte permanent (diagnostic, appareils, console).
- Tableau de bord repensé avec bandeau de synthèse.
- Diagnostic actionnable : cause mesurée + corrections ordonnées.
- Appareils : transport déduit (USB/Wi-Fi/émulateur), états traités.
- Partage APK : test TCP réel avant d'afficher le QR code.
- Console : filtre, copie, défilement automatique.
- Paramètres : chemin CLI vérifié (`--version`) avant d'être retenu.
- Collaboration : états de session lisibles.

### Installateur
- `IconFilename` explicite sur **tous** les raccourcis (Bureau inclus).
- Suppression déterministe à la désinstallation (aucun fichier restant).

### Tests
- `responsive_test.dart` : 10 écrans rendus à 3 largeurs (1500, 1240, 980 px).
- Captures générées depuis le moteur Flutter réel.
- Garde-fou de version (CLI, GUI, Brand, tag doivent coïncider).

## CI

- **4/4 jobs success** (run 44915819836) :
  - Windows build & package (13 steps)
  - Flutter Go Desktop analyze + test (9 steps)
  - Linux sanity analyze + test + compile (6 steps)
  - Membership portal (9 steps)

## Tests automatisés

| Suite | Tests | Résultat |
|---|---|---|
| CLI unitaires | 61 | 61 RÉUSSI |
| GUI widget + responsive | 18 | 18 RÉUSSI |
| Web portail | 17 | 17 RÉUSSI |
| Installation Windows | 15 | 15 RÉUSSI |
| **Total** | **111** | **111 RÉUSSI** |

## Compatibilité

- Windows 10/11 (x64)
- Flutter SDK 3.x
- Android 5.0+ (USB) / Android 11+ (sans fil)

## Versions précédentes

| Version | Date |
|---|---|
| v0.8.1 | 2026-11-10 |
| v0.8.2 | 2026-11-13 |
| v0.9.0 | 2026-11-15 |
| v0.10.0 | 2026-11-17 |
| v0.11.0 | 2026-11-21 |
