# Flutter Go — Présentation commerciale

_Base factuelle : dépôt au 2026-11-17, v0.10.0, CI publique verte sur `main`._
Aucune statistique d'usage, aucun faux témoignage, aucune promesse non vérifiée —
ce document ne contient que des faits reproductibles.

## En une phrase

Flutter Go est un **poste de pilotage Flutter pour Windows** : un CLI open source
et une application graphique qui détectent l'environnement, connectent un téléphone
(USB ou Wi-Fi), lancent l'app avec **Hot Reload / Hot Restart**, partagent une
**APK via QR code** et synchronisent l'équipe sur un même appareil — sans
comprendre les commandes du terminal.

## Public visé

- Développeurs Flutter **débutants** (la GUI les guide étape par étape) ;
- Développeurs Flutter **avancés** (CLI en premier lieu, terminal toujours
  accessible) ;
- Équipes pédagogiques / bootcamps (un appareil partagé, plusieurs élèves).

## Fonctionnalités — état réel

| Fonctionnalité | CLI | GUI | Preuve |
|---|---|---|---|
| Diagnostic d'environnement complet | ✅ | ✅ | `doctor` ; JSON ; tests CI |
| Liste des appareils (même non autorisés) | ✅ | ✅ | `devices --json` ; tests |
| Hot Reload / Hot Restart automatique | ✅ | ✅ | watcher + stdin `r`/`R` |
| Reconnexion automatique après débranchement | ✅ | — | `reconnect.dart`, tests |
| Connexion Wi-Fi Android 11+ (appairage) | ✅ | ✅ | `wifi pair/connect`, guidée |
| Bascule USB → TCP/IP (5555) | ✅ | ✅ | `wifi` |
| Lancement sur plusieurs appareils | ✅ | ✅ | `run` |
| Partage APK par QR code (LAN réel) | ✅ | ✅ | `share` — IP LAN, pas de localhost |
| Session d'équipe (Host/Join, token, lib/**) | ✅ | ✅ | `host`/`join`, allowlist |
| Attach iOS depuis Windows (app déjà installée) | ✅ | ✅ | `attach` — honnête sur macOS |
| Build iOS | ❌ (macOS requis) | ❌ | limite Apple, documentée |
| Recherche de fuites / profilage / DevTools | hors périmètre | hors périmètre | idem docs |

## Prérequis

- **Windows 10/11 x64** pour la GUI ; le CLI fonctionne aussi sous macOS/Linux
  (détection Flutter/ADB générique ; certaines fonctions — installateur,
  chemins — sont spécifiques à Windows).
- **Flutter SDK stable** (≥ 3.24) sur le PATH (`flutter`).
- **Android SDK + platform-tools** (`adb`) pour la détection et l'exécution Android.
- Un téléphone Android avec **Options développeur** + **Débogage USB** pour la
  validation réelle (matériel requis).
- Compilation du CLI en `.exe` Windows via `scripts/build_windows.ps1`.

## Limites assumées (ne sont pas des bugs)

1. GUI Windows uniquement (pas de build macOS/Linux de la GUI à ce stade).
2. Installation/signature **iOS** exigent macOS — Windows ne gère que `attach`.
3. Partage APK / équipe : HTTP local, réseau de confiance, sans TLS.
4. Installateur **non signé** (SmartScreen).
5. Aucune vérification du rendu réel sur téléphone dans l'environnement de
   développement — voir « Validation terrain » ci-dessous.
6. Le canal Pro (`web/`) n'est pas branché à un processeur de paiement réel
   tant que le contrat SasPay n'est pas signé (voir `web/README.md`).

## Inventaire logiciel (SBOM direct + composants clés)

| Composant | Licence | Notes |
|---|---|---|
| Flutter SDK / Dart | BSD-3-Clause | build toolchain, moteur de rendu |
| Inno Setup 6 | Gratuit (licence Inno Setup) | installateur — pas de royalties |
| CLI — `qr` 3.0.3 | MIT | rendu QR terminal |
| GUI — `qr_flutter` 4.1.0 | MIT | QR bitmap local |
| GUI — `file_selector` 1.1.0 | BSD-3-Clause | sélection de dossiers |
| Tests | package:test / flutter_test | 61 + 16 tests |
| Portail Pro (`web/`, auxiliaire) | dépendances npm (voir `web/package-lock.json`) | hors distribution Windows |
| Flutter Go (ce dépôt) | **MIT** | voir LICENSE |

Régénération : `dart pub outdated` / lockfiles présents (`pubspec.lock` ×2,
`web/package-lock.json`). Aucune dépendance propriétaire ou avec clause virale
(copyleft) dans le produit distribué.

## Procédure de démonstration (15 minutes, sans téléphone)

1. `fluttergo doctor --json` — montrer le diagnostic JSON réel.
2. Ouvrir **Flutter Go Desktop** — le même diagnostic en feux tricolores.
3. Écran Appareils → « Actualiser » — affichage vide honnête (pas d'invention).
4. Project → pub get → tenter un run : expliquer que sans appareil, le CLI
   l'indique proprement (message, pas de crash).
5. Partage APK → QR : expliquer l'URL LAN (`http://192.168.x:PORT/app.apk`).
6. Console : journaux colorés, copie presse-papier.
7. Host/Join : démarrer un Host sur le poste, rejoindre en local (2 machines idéal).
8. Désinstaller/réinstaller via l'artefact CI (voir § Vérifications).
9. Montrer la CI publique GitHub Actions (4 jobs verts) + releases.

_En présence d'un téléphone_ : brancher en USB → autoriser le débogage →
« Détecter mon téléphone » → lancer un compteur → sauvegarder → Hot Reload visible.

## Ce qui distingue Flutter Go (honnêtement)

- **Zéro terminal requis** pour le cycle courant — le moteur reste le CLI.
- **Jamais d'appareil inventé** : chaque état provient d'adb/Flutter réels.
- **100 % local** : aucun compte obligatoire, aucune donnée envoyée dans le
  cloud pour le développement au quotidien.
- **Open source (MIT)** : un acquéreur peut forker, auditer, réhéberger.

## Validation terrain à faire (matériel réel)

Toujours **chez vous**, avant toute mise en avant commerciale :
installation depuis le Release GitHub sur Windows propre →
`doctor` vert sous votre config → USB réel (options développeur) →
Wi-Fi Android 11+ réel → pub get + run + hotkey `r` → QR → téléphone voisin
télécharge → Host/Join à 2 postes → iPhone attach (si macOS dispo).
