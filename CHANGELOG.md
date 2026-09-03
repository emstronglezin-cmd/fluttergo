# Changelog

Toutes les évolutions notables de Flutter Go sont documentées ici.
Le format s'inspire de [Keep a Changelog](https://keepachangelog.com/) ;
versionnement sémantique.

## [0.8.0] - 2026-09-02

### Ajouté — Pipeline de distribution Windows
- **Installateur Windows (Inno Setup)** : `installer/fluttergo.iss` produit
  `FlutterGo-Setup-<version>.exe` — installation par utilisateur
  (`%LOCALAPPDATA%\Programs\FlutterGo`, aucun droit admin), option explicite
  « Add Flutter Go to PATH » (PATH utilisateur uniquement, sans doublons,
  broadcast `WM_SETTINGCHANGE`), entrée de désinstallation propre qui retire
  aussi le PATH, raccourci Menu Démarrer optionnel.
- **Binaire natif autonome** : `dart compile exe` — `fluttergo.exe` fonctionne
  hors du dépôt source, sans SDK Dart installé.
- **Scripts de build reproductibles** :
  - `scripts/build_windows.ps1` — clean → pub get → analyze → test →
    compile exe → smoke test → contrôle de cohérence de version ;
  - `scripts/package_windows.ps1` — installateur + zip portable dans `dist/` ;
  - `scripts/verify_installation.ps1` — install silencieuse, vérification
    `--version`/`doctor`/PATH/doublons, désinstallation vérifiée ;
  - `scripts/build_cli.sh` — même pipeline pour Linux/macOS.
- **CI GitHub Actions** (`.github/workflows/ci.yml`) : job Windows complet
  (build + packaging Inno Setup + vérification de l'installateur par install
  silencieuse + upload des artefacts) et job Linux de sanité, sur push /
  pull_request / workflow_dispatch.
- **Workflow de release** (`.github/workflows/release.yml`) : déclenché par tag
  `v*` (ou dispatch manuel), vérifie la cohérence tag ↔ pubspec, rebuild,
  re-teste, package, vérifie l'artefact, calcule les SHA256 et publie la
  GitHub Release avec `FlutterGo-Setup-<version>.exe` +
  `FlutterGo-Portable-<version>.zip`.
- **Hook de distribution externe optionnel** : `scripts/distribution_hook.ps1`
  + `.env.example` — activé uniquement si les secrets `DISTRIBUTION_API_KEY`
  et `DISTRIBUTION_API_URL` existent ; jamais bloquant quand non configuré ;
  aucun secret dans le dépôt.
- **Version unique** : `lib/src/version.dart` est la source de vérité,
  vérifiée contre `pubspec.yaml` par les scripts et contre le tag git par la
  release. Alias `fluttergo version` ajouté.

### Corrigé
- `test/team_test.dart` : le test « normalizes backslashes » supposait le
  séparateur Windows et échouait sur Linux/macOS — rendu multi-plateforme
  (CI Linux verte).

## [0.7.0] - 2026-08-25

### Ajouté
- Commande **`fluttergo attach`** — la boucle quotidienne **Windows → iPhone**
  après une installation initiale faite sur macOS :
  - Se connecte à une application **déjà installée et lancée** sur
    l'appareil (aucun build, aucune signature : pas besoin de Mac).
  - Découverte automatique de l'app sur le réseau local (`flutter attach
    --machine`, mDNS) ou ciblage explicite via `fluttergo attach <deviceId>`.
  - Hot Reload `[r]` / Hot Restart `[R]` / watcher `lib/**` auto-reload,
    comme `run`.
  - Reconnexion automatique en boucle : si l'app ou le réseau tombe, la CLI
    réessaie dès que possible.
  - Garde-fou levé pour l'attach : contrairement au build, la connexion à
    une app existante fonctionne depuis n'importe quel OS.

### Modifié
- `FlutterDaemon` : méthode générique `spawn()` + fabrique `attach()`
  avec relais optionnel de stderr (messages d'erreur Flutter visibles).

### Notes
- Le **build/signature iOS reste impossible hors macOS** (contrainte
  Apple) ; l'install initiale d'un projet se fait donc depuis un Mac
  (`flutter run -d <iphone>`), puis le quotidien se fait depuis Windows.
- Compte Apple gratuit : app valable 7 jours ; compte payant (99 $/an) :
  365 jours. Toute modification native (plugins, permissions) exige un
  nouveau build → retour Mac ponctuel.
- Tests : arguments d'attach + parseur d'URI VM Service — 33/33 passants.

## [0.6.0] - 2026-08-24

### Ajouté
- **Mode équipe** : toute l'équipe travaille en même temps sur LE même
  appareil partagé.
  - `fluttergo host` — lance la session sur l'appareil partagé et démarre
    un serveur d'équipe LAN (token généré automatiquement).
  - `fluttergo join <ip>:<port> --token T` — le coéquipier voit les logs
    live de l'appareil, peut déclencher Hot Reload `[r]` / Restart `[R]`.
  - `--watch` — chaque fichier `lib/**` modifié localement par un
    coéquipier est **poussé vers l'hôte** qui écrit le fichier puis recharge
    l'app : sa modif apparaît instantanément sur l'appareil partagé.
  - Sécurité : token requis, seuls les fichiers sous `lib/` sont acceptés,
    traversée de chemin (`../`) bloquée.
- Sortie de session diffusée aux coéquipiers via SSE (reconnexion auto).
- Tests : sanitization des chemins + génération de tokens — 27/27.

## [0.5.0] - 2026-08-24

### Ajouté
- **Multi-appareils simultanés** : `fluttergo run` peut désormais piloter
  plusieurs appareils à la fois — `flutter run --machine` ne le permet pas.
  - `fluttergo run --all` : cible tous les appareils utilisables
  - Sélection interactive : `1` ou `1,2,3`
  - Un seul appareil détecté → sélection automatique sans question
  - Les Hot Reload / Hot Restart sont diffusés sur **tous** les appareils
  - Reconnexion automatique **par appareil** : si un téléphone se déconnecte,
    les autres continuent ; il réintègre la session quand il revient
  - Lancement séquentiel : chaque build attend la fin du précédent (verrous
    Gradle), puis les sessions tournent en parallèle

### Modifié
- Refonte de `run.dart` : sessions (`DeviceSession`) indépendantes par
  appareil avec superviseur (`_monitorLoop`) chacune.
- Tests : parseur de sélection multi-appareils — 20/20 tests passants.

## [0.4.0] - 2026-08-24

### Ajouté
- Commande **`fluttergo share`** (« Expo Go style ») :
  - Compile l'APK debug (`flutter build apk --debug`) avec sortie en direct.
  - Démarre un serveur HTTP local et affiche un **QR code dans le terminal**.
  - Le téléphone scanne → télécharge → installe l'app. Aucun câble, aucun
    outil requis sur le téléphone.
  - `--no-build` pour réutiliser le dernier APK compilé.
- Nouvelle dépendance runtime : `qr` (génération QR, MIT, pure Dart).
- Tests : rendu QR ASCII, détection IP LAN privée — 16/16 tests passants.

### Notes
- Le SDK Android reste nécessaire **sur le PC** pour compiler l'APK
  (contrainte technique incontournable) ; rien n'est requis sur le téléphone.

## [0.3.0] - 2026-08-24

### Ajouté
- Commande **`fluttergo wifi`** : connexion téléphone ↔ PC **sans câble**.
  - `fluttergo wifi` — configuration initiale : bascule l'appareil USB en mode
    tcpip (port 5555), lit son IP Wi-Fi et s'y connecte automatiquement.
  - `fluttergo wifi connect <ip>[:5555]` — connexion directe sur le réseau.
  - `fluttergo wifi pair <ip>:<port>` — appairage Android 11+ (code à 6
    chiffres affiché sur le téléphone), aucun câble requis du tout.
  - `fluttergo wifi status` / `wifi disconnect`.
- Tests : parseurs `parseAdbDevices` / `parseWlanIp` — 11/11 tests passants.

## [0.2.0] - 2026-08-24

### Ajouté
- **Reconnexion automatique** : si l'appareil se déconnecte en plein
  développement (câble USB retiré, adb qui redémarre), la CLI passe en mode
  attente et relance automatiquement la session quand l'appareil revient
  (timeout 5 min, code de sortie 4 si échec). Phase 5 validée par tests
  unitaires (4 nouveaux tests).
- Tests : `reconnect_test.dart` — 7/7 tests passants au total.
- Injection du détecteur d'appareils dans `Reconnection.waitForDevice`
  pour la testabilité.

### Modifié
- Boucle de session refactorée (`_runSession`) : fin de session détectée via
  `daemon.exit` OU fermeture du flux d'événements.
- Le watcher est suspendu pendant la reconnexion (aucun reload vers un
  daemon mort).

## [0.1.0] - 2026-08-23

### Ajouté
- Commandes `doctor`, `devices`, `run`.
- Hot Reload / Hot Restart via daemon officiel `flutter run --machine`.
- Watcher polling mtimes sur `lib/**/*.dart` (800 ms) + debounce 600 ms.
- Garde-fou iOS depuis Windows (exit code 3).
