# Flutter Go — État du projet

## Dernière mise à jour

- Date : 2026-11-14
- Session : 5
- Phase : 0.9.0 — Flutter Go Desktop (GUI Windows) livré + intégré à la distribution
- Statut global : code LIVRÉ & compilé (CI), validation terrain (PC Windows réel + téléphone) en attente

### Session 5 (2026-11-14) — Flutter Go Desktop v0.9.0

- **GUI Flutter for Windows** (`gui/`) : 10 écrans (Tableau de bord,
  Diagnostic, Appareils, Projet Flutter, Connexion USB, Connexion sans fil,
  Partage APK, Collaboration, Console, Paramètres), palette navy/ambre,
  NavigationRail, barre de session globale (Hot Reload/Restart/Arrêter).
- **CLI additif** : `doctor --json`, `devices --json` (sortie texte inchangée).
- **Pilote le vrai CLI** partout (détection PATH → installation standard →
  réglage manuel) ; aucun état simulé ; erreurs explicites si CLI absent.
- **Build Linux + X11 vérifié** (lancement réel, 12 captures d'écran réelles) ;
  `flutter analyze` 0/0, **16/16 tests GUI** ; CLI toujours **56/56**.
- **Distribution** : `build_gui_windows.ps1`, installateur embarque `gui\`
  (Menu Démarrer « Flutter Go Desktop » + raccourci Bureau), `--smoke-test`
  post-install, désinstallation symétrique ; `verify_installation.ps1`
  étendu ; zip portable inclut `gui\`.
- **CI** : job Windows compile le GUI Release + smoke test avant ISCC ;
  nouveau job `gui` (analyze + test, Ubuntu).
- **NON VALIDÉ sur réel** : poste Windows utilisateur, téléphone Android
  (run/Hot Reload/Wi-Fi/APK QR/Host-Join), iPhone (attach) — voir
  `docs/DUE_DILIGENCE.md` §Limites. Ne pas sur-vendre : la GUI est
  compilée+testée, pas déployée.
- Contenu historique ci-dessous : conservé tel quel (0.8.2 et avant).

## Tâche actuelle

### ID
PHASE-DIST-TASK-1

### Statut
DONE (côté code/pipeline) — validation finale de l'installateur en attente
d'une exécution CI Windows ou d'un PC Windows (voir « Limites actuelles »)

### Objectif
Distribution Windows réelle : `FlutterGo-Setup-<version>.exe` installable sur
n'importe quel PC Windows, commande `fluttergo` disponible dans
PowerShell/CMD (option PATH), désinstallation propre.

### Dernière action réalisée
Session 3 (2026-09-02) — pipeline de distribution complet implémenté :
- Correction test multi-plateforme (`team_test.dart`) → 33/33 verts sur Linux.
- `lib/src/version.dart` (source unique de version) + bump 0.8.0.
- `installer/fluttergo.iss` (Inno Setup 6, per-user, PATH optionnel sans
  doublons, uninstall propre).
- Scripts : `build_windows.ps1`, `package_windows.ps1`,
  `verify_installation.ps1`, `build_cli.sh`, `distribution_hook.ps1`.
- Workflows : `.github/workflows/ci.yml` (Windows + Linux) et
  `.github/workflows/release.yml` (tag v* → release + artefacts + SHA256 +
  hook distribution optionnel).
- `.env.example` (DISTRIBUTION_API_KEY / DISTRIBUTION_API_URL), .gitignore
  étendu (dist/, .env).
- Pipeline local exécuté RÉELLEMENT sur Linux : pub get, analyze (0 issue),
  test (33/33), `dart compile exe` (binaire 7.2 MB), smoke test `--version`
  et `doctor` HORS du dépôt source → OK.

### Prochaine action exacte
Pousser sur GitHub, vérifier que le job CI Windows passe (build + ISCC +
install silencieuse + uninstall vérifiés par `verify_installation.ps1`),
puis tagger `v0.8.0` pour produire la première release installable.

## Distribution Windows (v0.8.0)

### Décision de packaging
- **Compilation** : `dart compile exe` → binaire natif autonome
  (`fluttergo.exe`, ~7-8 MB, aucun runtime Dart requis, fonctionne hors du
  dépôt). Choisi car le projet est un CLI Dart pur : c'est le mécanisme
  officiel, zéro dépendance ajoutée.
- **Installateur** : **Inno Setup 6**. Choisi contre NSIS/WiX car :
  script unique lisible, support natif per-user (`PrivilegesRequired=lowest`,
  pas d'admin), gestion PATH utilisateur propre en Pascal (anti-doublons +
  retrait à la désinstallation), `ChangesEnvironment=yes` (broadcast
  WM_SETTINGCHANGE), désinstalleur généré automatiquement, disponible sur
  les runners GitHub `windows-latest` via `choco install innosetup`.
  WiX aurait exigé un MSI plus lourd pour zéro bénéfice ici ; NSIS gère
  moins bien le PATH per-user proprement.
- **Dépendances externes** (Flutter SDK, Android SDK, ADB, Java) : NON
  embarquées (plusieurs Go, versions propres à chaque dev). Détection et
  diagnostic actionnable par `fluttergo doctor` (déjà implémenté).

### Commandes de build
```powershell
# Windows (produit dist\FlutterGo-Setup-<v>.exe + zip portable)
powershell -ExecutionPolicy Bypass -File scripts\build_windows.ps1
powershell -ExecutionPolicy Bypass -File scripts\package_windows.ps1
powershell -ExecutionPolicy Bypass -File scripts\verify_installation.ps1 -Artifact dist\FlutterGo-Setup-0.8.0.exe -Uninstall
```
```bash
# Linux/macOS (binaire seul, sanité)
./scripts/build_cli.sh
```

### Artefacts
- `cli/fluttergo/build/fluttergo(.exe)` — binaire natif (généré, non versionné)
- `dist/FlutterGo-Setup-<version>.exe` — installateur (généré par ISCC)
- `dist/FlutterGo-Portable-<version>.zip` — zip portable

### Statut CI / Release
- `ci.yml` : créé, YAML validé, **pas encore exécuté sur GitHub** (sera
  déclenché par le push de cette session).
- `release.yml` : créé, YAML validé, déclenchement par tag `v*` uniquement,
  garde-fou tag ↔ pubspec, **jamais de release sur push normal**.
- Hook distribution externe : optionnel, gated sur les secrets
  `DISTRIBUTION_API_KEY` + `DISTRIBUTION_API_URL`, skip silencieux sinon.

### Tests réellement exécutés (session 3, sandbox Linux)
- `dart pub get` — OK
- `dart analyze` — No issues found!
- `dart test` — 33/33 passés (après correction multi-plateforme)
- `dart compile exe` — binaire 7.2 MB généré
- Smoke test binaire autonome copié dans /tmp (HORS dépôt) :
  `--version` → « Flutter Go CLI 0.8.0 » ; `doctor` → diagnostics corrects
- `./scripts/build_cli.sh` — pipeline complet OK de bout en bout
- Validation YAML des 2 workflows — OK

### Non testé (et pourquoi)
- **Compilation de l'installateur (ISCC)** : sandbox Linux, pas d'Inno
  Setup/Wine ni de PowerShell. Sera exécuté par le job CI `windows-latest`.
- **Install/uninstall réels sur Windows** : aucun hôte Windows dans cet
  environnement. Le job CI exécute `verify_installation.ps1 -Artifact ...
  -Uninstall` (install silencieuse + checks + désinstallation) sur un runner
  Windows propre — c'est le test « machine propre » automatisé.
- **Compilation croisée Windows depuis Linux** : `dart compile exe` ne
  supporte pas la cross-compilation → le .exe DOIT être produit sous Windows
  (CI ou PC local).

## Progression

### Phase 0 — Préparation
- [x] Étude de faisabilité (docs/phase-0-etude-faisabilite.md)
- [x] Protocole de continuité (FLUTTER_GO_CONTINUITE_OPENCODE.md)
- [x] Prompt de développement (FLUTTER_GO_PROMPT_DEVELOPPEMENT.md)
- [x] Vérification environnement Android SDK / ADB — RÉSOLU : C:\Android\sdk

### Phase 1 — CLI
- [x] Initialisation du package Dart `fluttergo` (cli/fluttergo)
- [x] `fluttergo doctor`
- [x] `fluttergo devices`
- [x] Structure de base de `fluttergo run` (daemon mode + watcher + hot reload/restart)
- [x] Boucle Hot Reload validée sur Chrome (projet démo, confirmation utilisateur)

### Phase 2 — Android
- [ ] Appareil détecté (aucun appareil branché pour l'instant)
- [ ] Session lancée sur Android
- [ ] Application affichée
- [ ] Hot Reload Android
- [ ] Hot Restart Android
- [ ] Logs
- [ ] Reconnexion

### Phase 3 — iOS
- [x] Prérequis documentés et vérifiés : build iPhone IMPOSSIBLE depuis Windows (macOS + Xcode requis) — garde-fou implémenté dans `run` et `doctor`
- [x] `fluttergo attach` implémenté (v0.7.0) : Hot Reload depuis Windows sur une app déjà installée (install initiale depuis macOS uniquement)
- [ ] Session Mac : build/signature du projet démo installé sur l'iPhone (compte Apple ID)
- [ ] Validation Windows → iPhone : app lancée sur l'iPhone, `fluttergo attach` sur le même Wi-Fi, Hot Reload < 3 s

### Phase 4 — Réseau / Pairing
- [x] `fluttergo wifi` implémenté (v0.3.0) : bascule USB→tcpip auto, connect/pair/disconnect/status, appairage Android 11+ sans câble
- [ ] Validation manuelle sur appareil physique + réseau local

### Phase 7 — QR code (« Expo Go »)
- [x] `fluttergo share` implémenté (v0.4.0) : build APK debug + serveur HTTP local + QR code dans le terminal, install sur le téléphone par simple scan
- [ ] Validation manuelle : scan réel depuis un téléphone sur le même Wi-Fi
- [ ] Évolution future : Hot Reload à distance sur l'APK partagé

### Phase 8 — Mode équipe
- [x] `fluttergo host` (v0.6.0) : session partagée + serveur d'équipe LAN tokenisé (SSE logs live, /push fichiers lib/**, /reload, /restart)
- [x] `fluttergo join` (v0.6.0) : logs live, reload/restart à la demande, `--watch` pousse les modifs locales de chaque coéquipier vers l'appareil partagé
- [ ] Validation manuelle avec 2 PC sur le même réseau

### Phase 5 — Reconnexion
- [x] Reconnexion automatique implémentée (`lib/src/reconnect.dart`) : polling `flutter devices` toutes les 2 s pendant 5 min max, relance de session auto quand l'appareil revient (exit 4 si timeout)
- [ ] Validation manuelle sur appareil physique (débrancher/rebrancher en session)

### Phase 6 — Optimisation
- [ ] ...

## Tâches terminées

| ID | Tâche | Preuve |
|---|---|---|
| PHASE-0-TASK-1 | Étude de faisabilité | docs/phase-0-etude-faisabilite.md |
| PHASE-1-TASK-1 | CLI fluttergo : doctor / devices / run | dart analyze OK, tests OK |
| PHASE-1-TASK-2 | Boucle Hot Reload validée sur Chrome | Confirmation utilisateur, session demo_app |
| PHASE-2-TASK-0 | Configuration environnement Android | flutter doctor : Android toolchain ✓ (SDK 36.0.0) |
| PHASE-5-TASK-1 | Reconnexion automatique (code + tests) | v0.2.0 — dart analyze OK, dart test 7/7 |

## Tâches en cours

| ID | Tâche | Statut | Prochaine action |
|---|---|---|---|
| PHASE-3-TASK-2 | Boucle Windows → iPhone via attach | IN_PROGRESS | Session Mac : installer l'app démo signée sur l'iPhone |

## Tâches bloquées

| ID | Blocage | Cause | Solution envisagée |
|---|---|---|---|
| PHASE-3-TASK-* | Build/sign iOS depuis Windows | Apple exige Xcode/macOS pour compiler et signer | Install initiale depuis le Mac (quelques heures dispo), ensuite quotidien 100 % Windows via `fluttergo attach` (compte gratuit : re-sign tous les 7 jours ; payant : 1×/an) |
| PHASE-3-TASK-2 | Validation réelle iPhone ↔ Windows | Aucun iPhone/Apple ID configuré pour l'instant | Session Mac prévue ; puis test `fluttergo attach` sur le même Wi-Fi |
| PHASE-2-TASK-1 | Test sur appareil physique | Aucun téléphone branché (adb devices : 0 device) | Brancher un appareil avec USB debugging, ou installer un émulateur |

## Tests réalisés

| Date | Test | Plateforme | Résultat | Mesure |
|---|---|---|---|---|
| 2026-08-23 | dart analyze | Windows | OK | No issues found! |
| 2026-08-23 | dart test (device_test.dart) | Windows | OK | 3/3 passés |
| 2026-08-23 | fluttergo doctor | Windows | PARTIEL | Flutter ✓ Dart ✓ ADB ✓ (1.0.41, 0 device) Android SDK ✓ (36.0.0, licences OK) Java ✓ Git ✓ iOS toolchain ✗ (attendu sans macOS) |
| 2026-08-23 | fluttergo devices | Windows | PARTIEL | Windows/Chrome/Edge listés ; aucun mobile branché |
| 2026-08-23 | flutter doctor | Windows | OK sauf VS | Android toolchain ✓ — Visual Studio ✗ (inutile pour Android/iOS) |
| 2026-08-23 | Boucle Hot Reload Chrome (demo_app) | Web | OK | Confirmé par l'utilisateur |

## Fichiers importants modifiés

| Fichier | Modification | Pourquoi |
|---|---|---|
| cli/fluttergo/lib/src/environment.dart | findAdb : + FLUTTERGO_ADB, ANDROID_HOME, C:\Android\sdk | Trouver adb du SDK existant |
| cli/fluttergo/lib/src/commands/doctor.dart | + check Android SDK (platforms/build-tools/licences), + comptage appareils ADB, + check iOS toolchain honnête | Doctor complet Android/iPhone |
| cli/fluttergo/lib/src/commands/run.dart | Garde-fou : appareil iOS depuis Windows → message BLOCKED clair, exit code 3 | Ne jamais simuler un support impossible |
| cli/fluttergo/lib/src/commands/devices.dart | Annotation « detection only — build requires macOS » sur les iPhone | Transparence utilisateur |
| Flutter config système | flutter config --android-sdk C:\Android\sdk ; setx ANDROID_HOME | Activer la chaîne Android |

## Décisions techniques

### Décision 1
CLI Dart pur, dépendance dev unique (`test`). Daemon protocol officiel piloté via `flutter run --machine`.

### Décision 2
Hot Reload = RPC daemon `app.restart` avec `fullRestart:false`. Watcher polling mtimes `lib/**/*.dart` (800 ms) + debounce 600 ms.

### Décision 3
iOS depuis Windows : détection seule (via `flutter devices`, nécessite iTunes). Tout build → BLOCKED explicite avec explication (guideline Apple, JIT/signature développeur). Conforme à l'étude de faisabilité §3.

### Décision 4
Le SDK Android existant `C:\Android\sdk` est réutilisé tel quel (pas de réinstallation) ; déclaré via `flutter config --android-sdk` + `ANDROID_HOME`.

## Problèmes connus

- `platformType` parfois absent de la sortie machine de `flutter devices --machine` (affiché « ? »).
- Visual Studio absent : apps desktop Windows impossibles (hors périmètre MVP).
- Mémoire machine limitée (8 Go, pics d'OOM lors de gros builds).

## Limites actuelles

- Aucun appareil Android branché → boucle non validée sur cible mobile.
- iOS : détection seulement ; build/sign exigent macOS.
- Watcher limité à `lib/`.
- Pas encore de reconnexion automatique (Phase 5).

## Prochaine session

### Objectif unique
Hot Reload Android mesuré < 3 s sur projet démo.

### Première action
Brancher le téléphone Android (activer « Débogage USB ») puis vérifier `adb devices`.

### Commande éventuelle

```bash
cd <chemin-du-dépôt>\cli\fluttergo
dart pub global activate --source path .
fluttergo doctor
cd <chemin-du-projet-demo>
fluttergo run
```

## Journal des dernières actions

### 2026-09-02 (session 3 — distribution Windows)
- Action : pipeline de distribution complet (Inno Setup, scripts PS1/sh,
  CI + release workflows, hook distribution optionnel, version unique 0.8.0,
  correction test multi-plateforme, README installation Windows +
  troubleshooting, CHANGELOG 0.8.0).
- Résultat : build local Linux 100 % vert (analyze 0 issue, 33/33 tests,
  binaire natif fonctionnel hors dépôt). Installateur non compilable dans le
  sandbox Linux (ISCC = Windows) → délégué au job CI windows-latest qui
  inclut une vérification install/uninstall silencieuse automatisée.
- Test : dart pub get / analyze / test / compile exe / smoke tests /tmp,
  build_cli.sh de bout en bout, YAML workflows validé.
- Prochaine action : push GitHub → surveiller le run CI Windows → tag v0.8.0.

### 2026-08-23T00:00Z (session 1)
- Action : création CLI, validation boucle Chrome, configuration Android (SDK existant détecté et déclaré), préparation iPhone (détection + BLOCKED explicite).
- Résultat : doctor 6/7 ✓ (iOS ✗ attendu sans macOS) ; Android toolchain opérationnelle ; tests unitaires 3/3.
- Test : dart analyze, dart test, fluttergo doctor/devices, flutter doctor.
- Prochaine action : brancher un appareil Android et valider le Hot Reload mobile.

### 2026-11-09 (session 4 — audit complet + nettoyage + manuel)
- Action : audit complet des tests (CLI + portail web), correction des bugs
  trouvés, activation réelle des workflows CI/CD, ajout de tests manquants,
  génération du manuel d'installation et d'utilisation
  (`docs/MANUEL.md` + `docs/FlutterGo-Manuel.pdf`).
- Résultat : analyze propre, 47/47 tests Dart, 13/13 tests web,
  `npm audit` 0 vulnérabilité, `build_cli.sh` de bout en bout OK
  (binaire 7.4 MB, version 0.8.1 cohérente).
- **CI GitHub Actions entièrement verte sur `ecdd0e2`** (Windows build &
  package : compile exe + Inno Setup + install/uninstall silencieuse
  vérifiée ; Linux sanity ; portail web — 3/3 jobs OK). Correctifs CI :
  PowerShell 5.1 vs UTF-8 (scripts .ps1 en ASCII pur), `$PSNativeCommandUseErrorActionPreference`
  implicite (stderr natif → erreur terminante sous EAP=Stop), découverte du
  comportement pwsh 5.1/7 vérifiée empiriquement sur runner réel.
- Bugs corrigés : `doctor` exigé en exit 0 par `verify_installation.ps1`
  mais retournait 1 sous Windows (check iOS désormais optionnel) ;
  crash possible sur SDK Android partiel ; `findAdb()` Windows-only
  (`adb.exe`) ; `timingSafeEqual` sur buffers de longueurs différentes
  (500 → 401 propre) ; `secrets.*` interdit dans `if:` de step
  (release.yml) ; préfixe trop permissif `/app.apk*` dans `share`.
- CI/CD : `.github/workflows/` contient désormais le pipeline Windows
  complet + worker Linux + portail ; `workflows-pending/` et
  `ACTIVATION.md` supprimés ; version bumpée en 0.8.1.
- Reste à faire côté Windows : tagger `v0.8.1` puis pousser le tag pour
  déclencher la release installable (le CI Windows doit valider
  build + Inno Setup + install/uninstall silencieuse).

### 2026-11-12 (session 5 — site public + vente)
- Tag `v0.8.1` poussé après CI verte (3/3) : workflow Release OK —
  installateur Windows + zip portable + SHA256SUMS.txt publiés sur la
  GitHub Release v0.8.1.
- Dépôt public `emstronglezin-cmd/fluttergo-site` créé (GitHub Pages,
  https://emstronglezin-cmd.github.io/fluttergo-site/) : landing FR,
  installateur + SHA-256 + manuel PDF accessibles publiquement.
  Le dépôt `fluttergo` reste privé.
- `docs/DEMO.md` (script de démo commerciale), `docs/DUE_DILIGENCE.md`
  (dossier de cession honnête), `docs/COMMENT-TESTER.md` ajoutés.
- Correctif réel : mode équipe SSE n'émettait AUCUN message
  (`bufferOutput` dart:io + `flush()`) ; watcher `--watch` poussait tous
  les fichiers `lib/` au premier scan ; tests 56/56 Dart, 17/17 web.

### 2026-11-13 (session 6 — installateur 100 % automatique → v0.8.2)
- Installateur : PATH utilisateur ajouté automatiquement (plus de case
  « Add Flutter Go to PATH »), racine du dossier d'install + aucun doublon ;
  raccourci Menu Démarrer créé par défaut ; vérification `--version` post-install.
- `scripts/verify_installation.ps1` : installation silencieuse standard
  (paramètre `/TASKS=addtopath` supprimé).
- Version bumpée 0.8.2 (`pubspec.yaml`, `version.dart`) ; Release v0.8.2
  reconstruite via Windows CI (build + Inno Setup + install/uninstall vérifiées).

### 2026-11-13 (session 7 — GUI planifiée, pas livrée)
- Demande propriétaire : interface graphique Flutter for Windows pilotant
  le CLI (boutons au lieu de commandes). Choix actés : GUI Flutter desktop,
  périmètre complet (doctor/run/wifi/share/equipe/attach), livraison
  post-lancement/cession (v0.9.0).
- `docs/GUI-FLUTTER-DESKTOP.md` : spec complète (architecture, écrans,
  packaging Inno Setup, tests, jalons ; P0 = drapeau `--json` du CLI ;
  effort estimé 6–9 jours-homme). README (roadmap) et DUE_DILIGENCE
  (actif inexistant — upside seulement) mis à jour en conséquence.
