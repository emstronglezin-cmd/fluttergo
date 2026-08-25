# Flutter Go — État du projet

## Dernière mise à jour

- Date : 2026-08-25
- Session : 2
- Phase : Phase 3 — iOS (attach v0.7.0 prêt, validation Mac en attente)
- Statut global : IN_PROGRESS

## Tâche actuelle

### ID
PHASE-3-TASK-2

### Statut
IN_PROGRESS

### Objectif
Valider la boucle **Windows → iPhone** : installation initiale depuis macOS
(quelques heures de Mac disponibles), puis Hot Reload quotidien depuis
Windows via `fluttergo attach` (v0.7.0).

### Dernière action réalisée
Implémentation de `fluttergo attach` (v0.7.0) : connexion à une app déjà
installée/lancée sur l'appareil via `flutter attach --machine`, découverte
réseau auto ou `-d <id>`, Hot Reload/Restart + watcher lib/**, reconnexion
en boucle. `FlutterDaemon` étendu (spawn générique + relais stderr).
dart analyze OK, dart test 33/33, binaire recompilé.

### Prochaine action exacte
Sur le Mac : Xcode + Apple ID + Developer Mode iPhone, cloner le repo,
`flutter run -d <iphone>` sur le projet démo (signature), noter le comportement.
De retour sur Windows : lancer l'app sur l'iPhone, puis `fluttergo attach`
sur le même Wi-Fi et mesurer le Hot Reload (< 3 s visé).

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
cd "C:\Users\lezin\logiciel by planapp\flutter GO\cli\fluttergo"
.\fluttergo.exe doctor
cd C:\Users\lezin\AppData\Local\Temp\opencode\demo_app
& "C:\Users\lezin\logiciel by planapp\flutter GO\cli\fluttergo\fluttergo.exe" run
```

## Journal des dernières actions

### 2026-08-23T00:00Z (session 1)
- Action : création CLI, validation boucle Chrome, configuration Android (SDK existant détecté et déclaré), préparation iPhone (détection + BLOCKED explicite).
- Résultat : doctor 6/7 ✓ (iOS ✗ attendu sans macOS) ; Android toolchain opérationnelle ; tests unitaires 3/3.
- Test : dart analyze, dart test, fluttergo doctor/devices, flutter doctor.
- Prochaine action : brancher un appareil Android et valider le Hot Reload mobile.
