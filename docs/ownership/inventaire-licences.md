# Inventaire des licences (SBOM)

**Projet :** Flutter Go Desktop v0.11.0
**Date :** 27 novembre 2026

---

## Logiciel original

| Composant | Langage | Licence | Copyright |
|---|---|---|---|
| Flutter Go CLI | Dart | MIT | © 2026 emstronglezin-cmd |
| Flutter Go Desktop (GUI) | Dart/Flutter | MIT | © 2026 emstronglezin-cmd |
| Portail web membres | JavaScript (Node.js) | MIT | © 2026 emstronglezin-cmd |
| Installateur Windows | Inno Setup Pascal | MIT | © 2026 emstronglezin-cmd |
| Identité visuelle « Link Go » | SVG/PNG/ICO/Python | MIT | © 2026 emstronglezin-cmd |
| Scripts de build et CI | Bash/PowerShell/YAML | MIT | © 2026 emstronglezin-cmd |

Texte intégral de la licence MIT : fichier `LICENSE` à la racine du dépôt.

---

## Dépendances directes

### CLI (`cli/fluttergo/pubspec.yaml`)

| Package | Version | Licence | Mainteneur | Source |
|---|---|---|---|---|
| `qr` | ^3.0.2 | BSD-3-Clause | Kevin Moore / Google | [pub.dev](https://pub.dev/packages/qr) |
| `test` (dev) | ^1.25.0 | BSD-3-Clause | Google | [pub.dev](https://pub.dev/packages/test) |

### GUI (`gui/pubspec.yaml`)

| Package | Version | Licence | Mainteneur | Source |
|---|---|---|---|---|
| `flutter` (SDK) | 3.x | BSD-3-Clause | Google LLC | [flutter.dev](https://flutter.dev) |
| `qr_flutter` | ^4.1.0 | BSD-3-Clause | Frederik Schack | [pub.dev](https://pub.dev/packages/qr_flutter) |
| `file_selector` | ^1.0.3 | BSD-3-Clause | Flutter team (Google) | [pub.dev](https://pub.dev/packages/file_selector) |
| `flutter_lints` (dev) | ^4.0.0 | BSD-3-Clause | Flutter team (Google) | [pub.dev](https://pub.dev/packages/flutter_lints) |

### Portail web (`web/package.json`)

| Package | Version | Licence | Mainteneur | Source |
|---|---|---|---|---|
| `better-sqlite3` | ^11.7.0 (résolu 11.10.0) | MIT | Joshua Wise | [npmjs.com](https://www.npmjs.com/package/better-sqlite3) |
| `express` | ^5.1.0 (résolu 5.2.1) | MIT | TJ Holowaychuck / Express contributors | [npmjs.com](https://www.npmjs.com/package/express) |

### Ressources graphiques intégrées

| Ressource | Licence | Source |
|---|---|---|
| Material Design Icons | Apache License 2.0 | Google (inclus dans Flutter SDK) |
| Logo « Link Go » (tous formats) | MIT (projet) | Créé par le projet |

---

## Outils externes requis au runtime

| Outil | Version | Licence | Mainteneur | Rôle |
|---|---|---|---|---|
| Flutter SDK | 3.x | BSD-3-Clause | Google LLC | Framework UI + hot reload |
| Dart SDK | 3.x | BSD-3-Clause | Google LLC | Exécution CLI (inclus dans Flutter) |
| ADB (Android SDK Platform Tools) | latest | Apache License 2.0 | Google | Détection et connexion appareils Android |

## Outils de build (non distribués)

| Outil | Licence | Rôle |
|---|---|---|
| Inno Setup 6 | BSD-3-Clause (Jordan Russell) | Création installateur Windows |
| Windows SDK | Microsoft EULA | Compilation C++ (runner Windows) |
| GitHub Actions | GitHub ToS | CI/CD |
| CairoSVG (Python) | MIT | Rasterisation du logo |
| Node.js | MIT | Build et test du portail web |

---

## Compatibilité des licences

Toutes les licences listées ci-dessus sont **permissives** :

- **MIT** : utilisation commerciale, modification, distribution autorisées.
  Attribution requise (conservation du texte de licence).
- **BSD-3-Clause** : idem MIT + clause de non-endossement.
- **Apache 2.0** : idem + grant de brevet explicite.

**Aucune licence copyleft (GPL/AGPL/LGPL)** n'est présente.
Le produit peut être commercialisé, sous-licencié et cédé sans obligation de
publication du code source modifié.

**Verdict : toutes les dépendances sont compatibles avec une cession
commerciale.**
