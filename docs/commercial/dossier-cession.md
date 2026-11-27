# Dossier de cession

**Projet :** Flutter Go Desktop v0.11.0
**Date :** 27 novembre 2026
**Référence :** Phase 7 — Mission de préparation commerciale
**Public :** acquéreur potentiel

---

## 1. Présentation du produit

Flutter Go Desktop est une application Windows qui unifie tous les flux de
travail du développement Flutter en une interface graphique professionnelle :
diagnostic de l'environnement, détection et connexion d'appareils Android
(USB et sans fil), lancement de projets avec Hot Reload/Hot Restart, partage
d'APK via QR code, et collaboration temps réel entre développeurs (Host/Join).

Le produit comprend :
- Un **CLI** (`fluttergo`) en Dart, compilé en binaire natif.
- Une **application desktop** (`fluttergo_desktop`) en Flutter, 10 écrans.
- Un **installateur Windows** (Inno Setup).
- Un **portail web** (Node.js/Express) pour la gestion des membres.
- Une **identité visuelle** originale (« Link Go »).

## 2. Problème de marché

Le développement Flutter souffre d'une fragmentation des outils : le
développeur jongle entre `flutter`, `adb`, des scripts ad hoc, et des
extensions VS Code qui ne couvrent qu'une partie du flux. La connexion sans
fil (Android 11+) reste mal comprise — beaucoup d'outils confondent le port
d'appairage et le port de connexion. La collaboration à plusieurs sur un même
appareil n'a pas de solution native dans Flutter. Le partage d'APK pour test
requiert des étapes manuelles fastidieuses.

L'écosystème Flutter compte **plus de 1,5 million de développeurs mensuels**
(source : Google, mai 2026, +50% en un an). Un outil qui simplifie ces flux
adresse un marché en croissance rapide.

## 3. Proposition de valeur

**Un seul outil, tous les flux Flutter, une interface graphique.**

Flutter Go élimine la friction de la ligne de commande pour les développeurs
 Flutter (débutants comme expérimentés) et les équipes qui rejoignent
l'écosystème. La valeur réside dans :
- La **fiabilité** : détection réelle des appareils, jamais de faux « connecté ».
- La **guidance** : diagnostic actionnable, assistants de connexion pas à pas.
- La **collaboration** : Host/Join natif, pas de solution tierce nécessaire.
- La **distribution** : installateur Windows professionnel, prêt à déployer.

## 4. Fonctionnalités disponibles

| # | Fonctionnalité | État | Tests |
|---|---|---|---|
| 1 | Diagnostic environnement (Flutter, ADB, Java, env) | Livré | Tests unitaires + CI |
| 2 | Détection appareils (USB/Wi-Fi/émulateur, état réel) | Livré | Tests unitaires + CI |
| 3 | Connexion USB (détection, autorisation, identification) | Livré | Logique testée, matériel NON TESTÉ |
| 4 | Connexion sans fil (appairage Android 11+, TCP/IP, reconnexion) | Livré | Logique testée, matériel NON TESTÉ |
| 5 | Gestion de projets Flutter (sélection, lancement) | Livré | Test widget |
| 6 | Hot Reload / Hot Restart | Livré | NON TESTÉ (nécessite matériel) |
| 7 | Partage APK (build, serveur HTTP, QR code) | Livré | Logique testée, bout-en-bout NON TESTÉ |
| 8 | Collaboration Host/Join (SSE, token, push lib/) | Livré | Tests unitaires serveur |
| 9 | Console (filtre, copie, défilement auto) | Livré | Test widget |
| 10 | Paramètres (détection CLI, à propos) | Livré | Test widget |

## 5. Architecture

Voir `docs/technical/dossier-technique.md` pour le détail complet.

Résumé : GUI Flutter (10 écrans) → CLI Dart (binaire natif) → outils externes
(flutter, adb). Communication via `Process.run` + JSON. Collaboration via
serveur HTTP/SSE. Portail web Node.js/Express séparé.

## 6. État de développement

**Version : 0.11.0** (publiée le 21 novembre 2026).

Le développement principal est **terminé**. Les fonctionnalités listées
ci-dessus sont implémentées et compilées. L'identité visuelle est finale
(« Link Go »).

**Ce qui reste à valider :** les tests de bout en bout avec du matériel réel
(téléphone Android, câble USB, réseau Wi-Fi). La logique est couverte par
111 tests automatisés, mais le comportement matériel n'est pas encore validé.

## 7. Résultats de tests

Voir `docs/testing/registre-resultats.md`.

- 111 tests automatisés : **111 RÉUSSI**
- 27 tests fonctionnels : **27 RÉUSSI**
- 39 tests matériels : **NON TESTÉ** (nécessite téléphone Android)

## 8. Documentation existante

| Document | Contenu |
|---|---|
| `README.md` | Présentation, galerie de captures, installation |
| `docs/MANUEL.md` | Manuel utilisateur complet |
| `docs/technical/dossier-technique.md` | Architecture et fonctionnement |
| `docs/ownership/rapport-audit-ip.md` | Audit propriété intellectuelle |
| `docs/ownership/inventaire-licences.md` | SBOM complet |
| `docs/testing/plan-de-tests.md` | Plan de tests structuré |
| `docs/testing/registre-resultats.md` | Résultats détaillés par test |
| `brand/GUIDELINES.md` | Charte d'identité visuelle |
| `CHANGELOG.md` | Historique des versions |
| `SECURITY.md` | Rapport de sécurité |

## 9. Inventaire des dépendances

Voir `docs/ownership/inventaire-licences.md`.

Résumé : 7 dépendances directes (2 Dart CLI, 3+SDK Dart/Flutter GUI,
2 NPM web). Toutes sous licences permissives.

## 10. Licences

- **Code source du projet :** MIT (Copyright © 2026)
- **Flutter SDK / Dart SDK :** BSD-3-Clause (Google)
- **ADB / Android Platform Tools :** Apache 2.0 (Google)
- **Dépendances Dart :** BSD-3-Clause
- **Dépendances NPM :** MIT
- **Inno Setup :** BSD-3-Clause

**Aucune licence copyleft. Compatible cession commerciale.**

## 11. Propriété intellectuelle

- **Code source :** propriété du projet, licence MIT.
- **Identité visuelle « Link Go » :** créée pour le projet, propriété du
  projet. Logo, icônes, charte documentés.
- **Captures d'écran :** rendu de l'application réelle, propriété du projet.
- **Aucun logo ou trademark tiers** utilisé dans le produit.

**Note :** Flutter et Android sont des marques de Google. Flutter Go n'est pas
affilié à Google. La marque « Flutter Go » n'est pas déposée — un dépôt est à
envisager avant commercialisation.

## 12. Dépôt GitHub

- **URL :** https://github.com/emstronglezin-cmd/fluttergo
- **Visibilité :** Privée (à rendre publique ou transférer à l'acquéreur)
- **Branche :** `main`
- **Commits :** 45 (nettoyage de l'historique proposé — voir
  `docs/technical/plan-nettoyage-git.md`)
- **CI/CD :** GitHub Actions (4 workflows : CI, Release)

## 13. Versions publiées

| Version | Date | Installateur | Portable |
|---|---|---|---|
| v0.8.1 | 2026-11-10 | 4,5 Mo | 3,2 Mo |
| v0.8.2 | 2026-11-13 | 4,5 Mo | 3,2 Mo |
| v0.9.0 | 2026-11-15 | 12,9 Mo | 15,0 Mo |
| v0.10.0 | 2026-11-17 | 12,9 Mo | 15,1 Mo |
| v0.11.0 | 2026-11-21 | 13,0 Mo | 15,1 Mo |

Chaque release inclut : `FlutterGo-Setup-{version}.exe`,
`FlutterGo-Portable-{version}.zip`, `SHA256SUMS.txt`.

## 14. Installateur

- **Technologie :** Inno Setup 6
- **Type :** per-user (pas d'admin requis)
- **Installation :** `%LOCALAPPDATA%\Programs\FlutterGo`
- **PATH :** intégré automatiquement (HKCU\Environment)
- **Raccourcis :** Menu Démarrer + Bureau (icône explicite sur tous)
- **Vérification post-install :** `fluttergo --version` + `--smoke-test` GUI
- **Désinstallation :** supprime fichiers, raccourcis et entrée PATH

## 15. Site de distribution

- **Releases GitHub :** assets téléchargeables (public si dépôt public)
- **Portail web membres :** application Node.js/Express (`web/`)
  - Gestion des sessions (SQLite via better-sqlite3)
  - Page d'accueil avec branding « Link Go »
  - Non déployé sur un domaine public (à héberger)

## 16. Coûts techniques connus

| Poste | Coût | Note |
|---|---|---|
| Hébergement GitHub | 0 € (plan gratuit) | Dépôt privé, CI 2000 min/mo gratuit |
| Compilation Windows | 0 € (CI GitHub Actions) | Windows runners gratuits pour dépôts privés (limité) |
| Domaine web | ~10–15 €/an | À acheter pour le portail |
| Hébergement web | ~5–10 €/mois | Pour le portail membres |
| Certificat signature code | ~200–400 €/an | Optionnel mais recommandé |

## 17. Services externes nécessaires

| Service | Rôle | Alternatives |
|---|---|---|
| GitHub | Dépôt, CI/CD, releases | GitLab, Bitbucket |
| Flutter SDK (Google) | Compilation et runtime | Aucune alternative |
| ADB (Google) | Communication appareils | Aucune alternative |
| npm registry | Dépendances web | Aucune alternative |

## 18. Limites et risques connus

1. **Tests matériels non exécutés** : les flux USB, sans fil, Hot Reload,
   partage et collaboration n'ont pas été testés avec un téléphone réel.
2. **Pas de signature de code** : SmartScreen affiche un avertissement.
3. **Windows uniquement** : pas de macOS ni de Linux distribué.
4. **Collaboration en LAN** : pas de relay internet.
5. **Token GitHub circulant** : doit être révoqué.
6. **Email personnel dans l'historique Git** : nettoyage proposé.
7. **Marque non déposée** : « Flutter Go » n'est pas une marque enregistrée.
8. **Dépendance au protocole interne de Flutter** : si `flutter run` change
   son interface stdin, une adaptation sera nécessaire.

## 19. Possibilités d'évolution

| Évolution | Effort | Valeur |
|---|---|---|
| Support macOS | Moyen | Élargit le marché (Flutter supporte macOS) |
| Signature de code (Authenticode) | Faible | Supprime l'avertissement SmartScreen |
| Extension VS Code | Moyen | Intégration dans l'IDE le plus utilisé |
| Collaboration internet (relay) | Élevé | Élimine la contrainte LAN |
| Support iOS | Élevé | Élargit aux développeurs iOS |
| Auto-installation Flutter SDK | Moyen | Réduit la friction d'onboarding |
| Store d'appareils virtuels | Moyen | Gestion d'émulateurs intégrée |
| Télemétrie d'usage anonyme | Faible | Métriques produit pour l'acquéreur |

## 20. Actifs transférables

| Actif | Description |
|---|---|
| Code source complet | 144 fichiers (CLI, GUI, web, installateur, scripts, brand) |
| Dépôt GitHub | https://github.com/emstronglezin-cmd/fluttergo (transfert de propriété) |
| 5 releases publiées | Assets installateur + portable + SHA256SUMS |
| Identité visuelle | « Link Go » : SVG, PNG 16–1024, ICO multi-rés, charte |
| Documentation | Manuel, dossier technique, audit IP, SBOM, plan de tests |
| Captures d'écran | 10 captures réelles des 10 écrans |
| CI/CD | Workflows GitHub Actions (build, test, release automatisés) |
| Portail web | Application Node.js/Express avec gestion de sessions |
| Sauvegarde complète | Bundle Git + archive (historique de développement préservé) |
