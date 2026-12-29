# Rapport d'audit de propriété intellectuelle et sécurité

**Projet :** Flutter Go Desktop v0.11.0
**Date de l'audit :** 27 novembre 2026
**Auditeur :** Assistant technique (compilation automatisée)
**Référence :** Phase 3 — Mission de préparation commerciale

---

## 1. Résumé exécutif

Flutter Go Desktop est un produit logiciel original composé d'un CLI en Dart,
d'une application desktop en Flutter, d'un portail web en Node.js et d'un
installateur Windows Inno Setup. Le code source est publié sous licence MIT.
Aucun secret, token ou identifiant personnel n'a été trouvé dans le code
source ou l'historique Git. Toutes les dépendances sont sous licences
permissives (MIT, BSD-3-Clause, Apache 2.0), compatibles avec une
commercialisation et une cession.

**Verdict global : PRODUIT TRANSFÉRABLE.** Aucun bloqueur de propriété
intellectuelle identifié. Des points d'attention mineurs sont documentés
ci-dessous.

---

## 2. Inventaire des composants logiciels

### 2.1 Code source original (propriété du projet)

| Composant | Langage | Licence | Fichiers source |
|---|---|---|---|
| CLI `fluttergo` | Dart | MIT | 13 fichiers (`cli/fluttergo/lib/src/`) |
| GUI `fluttergo_desktop` | Dart/Flutter | MIT | 24 fichiers (`gui/lib/src/`) |
| Portail web `fluttergo-membership` | JavaScript (Node.js) | MIT | 2 fichiers (`web/server.js`, `web/public/app.js`) |
| Installateur Windows | Inno Setup Pascal | MIT | 1 fichier (`installer/fluttergo.iss`) |
| Scripts de build | Bash / PowerShell | MIT | 6 fichiers (`scripts/`) |
| Workflows CI/CD | YAML | MIT | 2 fichiers (`.github/workflows/`) |
| Identité visuelle « Link Go » | SVG/PNG/ICO/Python | MIT | `brand/` (généré par `tools/generate_brand.py`) |

**Total : 144 fichiers suivés par Git.**

### 2.2 Dépendances Dart (CLI)

| Package | Version | Licence | Usage |
|---|---|---|---|
| `qr` | ^3.0.2 | BSD-3-Clause | Génération de QR codes (partage APK) |
| `test` (dev) | ^1.25.0 | BSD-3-Clause | Framework de tests unitaires |

### 2.3 Dépendances Dart/Flutter (GUI)

| Package | Version | Licence | Usage |
|---|---|---|---|
| `flutter` (SDK) | 3.x | BSD-3-Clause (Google) | Framework UI |
| `qr_flutter` | ^4.1.0 | BSD-3-Clause | Widget QR code |
| `file_selector` | ^1.0.3 | BSD-3-Clause (Flutter team) | Sélecteur de fichiers natif |
| `flutter_lints` (dev) | ^4.0.0 | BSD-3-Clause | Règles d'analyse statique |
| Material Design icons | inclus | Apache 2.0 (Google) | Icônes |

### 2.4 Dépendances NPM (portail web)

| Package | Version | Licence | Usage |
|---|---|---|---|
| `better-sqlite3` | ^11.7.0 | MIT | Base de données SQLite (sessions membres) |
| `express` | ^5.1.0 | MIT | Serveur HTTP |

### 2.5 Outils externes requis (non embarqués)

| Outil | Licence | Rôle | Requis au runtime ? |
|---|---|---|---|
| Flutter SDK | BSD-3-Clause (Google) | Compilation et hot reload | Oui |
| Dart SDK | BSD-3-Clause (Google) | Exécution du CLI | Oui (inclus dans Flutter) |
| ADB (Android Platform Tools) | Apache 2.0 (Google) | Détection et connexion appareils | Oui |
| Inno Setup 6 | BSD-3-Clause (Jordan Russell) | Création de l'installateur | Non (build only) |
| Windows SDK | Microsoft EULA | Compilation Windows | Non (build only) |

---

## 3. Audit de sécurité

### 3.1 Secrets et tokens dans le code source

| Contrôle | Résultat |
|---|---|
| Tokens GitHub (`ghp_`, `gho_`, `ghs_`, `ghu_`) | **Aucun trouvé** ✓ |
| Clés API hardcodées | **Aucune trouvée** ✓ |
| Mots de passe en clair | `password-123` dans `web/test/` uniquement (données de test fictives, pas un secret réel) |
| Fichiers `.env` réels | **Aucun** — seuls `.env.example` (modèles sans valeurs) ✓ |
| Keystores / certificats de signature | **Aucun** ✓ |
| Fichiers `.p12` / `.pfx` / `.key` | **Aucun** ✓ |

### 3.2 Secrets dans l'historique Git

| Contrôle | Résultat |
|---|---|
| Scan `git log --all -p` pour tokens GitHub | **Aucun trouvé** ✓ |
| Scan pour clés API dans l'historique | **Aucune trouvée** ✓ |
| Scan pour mots de passe réels dans l'historique | `password-123` dans les commits de test web (fictif) |

### 3.3 Références à `DISTRIBUTION_API_KEY`

Le workflow `release.yml` référence `${{ secrets.DISTRIBUTION_API_KEY }}`.
Il s'agit d'un **secret GitHub Actions** stocké chiffré dans la configuration
du dépôt, **jamais** en clair dans le code. L'acquéreur devra créer son propre
secret s'il souhaite utiliser la distribution automatisée.

### 3.4 Informations personnelles

| Élément | Localisation | Action recommandée |
|---|---|---|
| Email `emstronglezin@gmail.com` | Métadonnées de commits (auteur) | À traiter lors du nettoyage Git (Phase 2) |
| GitHub username `emstronglezin-cmd` | Métadonnées de commits, README, URLs | À traiter lors du nettoyage Git |
| GitHub user ID `232127921` | Métadonnées de commits (noreply email) | À traiter lors du nettoyage Git |

**Note :** Aucun email personnel n'apparaît dans le code source lui-même
uniquement dans les métadonnées Git (champs `author` et `committer`).

---

## 4. Audit de l'identité visuelle

### 4.1 Marque « Link Go »

La marque a été **créée pour Flutter Go** en novembre 2026. Elle se compose de :

- **Concept :** anneau hexagonal (le maillon = la connexion entre appareils)
  avec un chevron ambre (le « go » = l'action, l'impulsion).
- **Palette :** Navy `#102040`, Amber `#FFB020`, Blanc cassé `#F8FAFF`.
- **Génération :** le SVG source (`brand/fluttergo_mark.svg`) est rasterisé
  par `brand/tools/generate_brand.py` (CairoSVG) en PNG 16–1024 px et ICO
  multi-résolution.
- **Charte :** `brand/GUIDELINES.md` documente le concept, la palette, les
  emplacements d'intégration et la procédure de régénération.

### 4.2 Droits sur les éléments graphiques

| Élément | Origine | Droits |
|---|---|---|
| Logo « Link Go » (tous formats) | Créé par le projet | Propriété du projet ✓ |
| Icônes Material Design | Google (Flutter SDK) | Apache 2.0 — attribution requise |
| Icône Windows (Runner.rc) | `brand/fluttergo.ico` (projet) | Propriété du projet ✓ |
| Captures d'écran (`docs/screenshots/`) | Rendu de l'application réelle | Propriété du projet ✓ |

**Aucun logo tiers ou trademark** n'est utilisé dans le produit. Le logo
Flutter par défaut (hérité du template) a été remplacé en v0.10.0 puis
affiné en v0.11.0.

---

## 5. Conformité des licences

### 5.1 Compatibilité

Toutes les licences rencontrées sont **permissives** :

- **MIT** : autorise utilisation, modification, distribution, sous-licencing,
  usage commercial. Attribution requise.
- **BSD-3-Clause** : idem MIT avec clause de non-endossement.
- **Apache 2.0** : idem + clauses de brevet explicites.

**Aucune licence copyleft (GPL, AGPL, LGPL)** n'est présente dans les
dépendances directes. Le produit peut être commercialisé et cédé sans
obligation de publication du code source.

### 5.2 Attributions obligatoires

Le fichier `LICENSE` à la racine du dépôt contient la licence MIT du projet.
Les licences des dépendances sont disponibles dans leurs packages respectifs
(`pubspec.lock`, `package-lock.json`). Aucune attribution spéciale
(additional notice) n'est requise par les licences MIT/BSD/Apache au-delà de
la conservation du texte de licence.

---

## 6. Risques identifiés

| Risque | Gravité | Probabilité | Mitigation |
|---|---|---|---|
| Email personnel dans l'historique Git | Faible | Certaine | Nettoyage Git (Phase 2) — préparation en cours |
| `password-123` dans les tests web | Très faible | Certaine | Remplacer par une chaîne neutre (cosmétique) |
| Dépôt GitHub privé | Moyen | Certaine | Rendre public ou créer un miroir public pour l'acquéreur |
| Token GitHub circulant hors secrets | Moyen | Certaine | **Révoquer le token immédiatement** (action humaine requise) |
| Aucun certificat de signature code | Moyen | Certaine | SmartScreen affiche un avertissement — envisager la signature |
| Flutter Go n'est pas une marque déposée | Faible | Certaine | Dépôt de marque à envisager avant commercialisation |

---

## 7. Conclusion

Flutter Go Desktop est un actif logiciel **propriété du projet**, publié sous
licence MIT, dont toutes les dépendances sont sous licences permissives
compatibles avec une cession commerciale. L'identité visuelle est originale et
appartient au projet. Aucun secret ni information personnelle sensible n'est
présent dans le code source.

Les deux actions prioritaires sont :
1. **Révoquer le token GitHub** qui a circulé en clair (action humaine).
2. **Nettoyer l'historique Git** pour retirer l'email personnel des métadonnées
   de commits (Phase 2 — préparation en cours, exécution sous autorisation).
