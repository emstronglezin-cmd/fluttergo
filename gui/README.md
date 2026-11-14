# Flutter Go Desktop (`fluttergo_desktop`)

Application **Flutter for Windows** — le centre de contrôle graphique de
**Flutter Go** pour les développeurs Flutter débutants. Elle pilote le
**vrai CLI `fluttergo`** (jamais un moteur simulé) : chaque bouton déclenche
la commande correspondante, dont la sortie est affichée en direct.

## Prérequis (développement)

- Windows 10/11 x64
- Flutter SDK stable (canal `stable`) avec support desktop Windows
- Le CLI `fluttergo` installé (le GUI le détecte dans l'ordre : réglage
  manuel → variable `FLUTTERGO_CLI` → PATH → installation standard
  `%LOCALAPPDATA%\Programs\FlutterGo\fluttergo.exe`)

## Développer

```powershell
cd gui
flutter pub get
flutter analyze --no-fatal-infos
flutter test          # 16 tests : parseurs JSON + widget tests
flutter run -d windows
```

## Build Release + smoke test

```powershell
powershell -ExecutionPolicy Bypass -File ..\scripts\build_gui_windows.ps1
```

produit `build\windows\x64\runner\Release\fluttergo_desktop.exe` et vérifie
`--smoke-test` (démarrage + 4 s de vie + exit 0).

## Architecture

```
lib/
  main.dart               point d'entrée (+ `--smoke-test` pour la CI)
  src/
    brand.dart            palette & thème (navy #102040 / ambre #FFB020)
    shell.dart            NavigationRail (10 écrans) + barre de session globale
    state.dart            AppState (détection CLI, doctor, devices, journal)
    state_scope.dart      AppStateScope (InheritedNotifier)
    run_controller.dart   session `fluttergo run` (hot reload r / restart R / quit q)
    cli/cli_service.dart  localisation + Process.start/run du CLI (stdin/stdout)
    cli/cli_models.dart   parseurs `doctor --json` / `devices --json`
    widgets.dart          Panel, LogView, StatusDot, bannière CLI introuvable
    screens/              dashboard, diagnostic, devices, usb_connect,
                          wireless_connect, project, share, collaboration,
                          attach, console, settings
test/                     cli_models_test (unit), widget_test (navigation + écrans)
windows/                  runner CMake/Win32 (généré par flutter create)
```

## Honnêteté & limites

- La GUI est **Windows-only** en pratique (le build Linux existe pour le
  développement ; non distribué).
- iOS depuis Windows : build/signature exigent macOS ; seule la connexion
  `attach` à une app déjà installée fonctionne depuis Windows.
- Aucun état simulé : si le CLI est introuvable, une bannière le dit.
- La GUI ne remplace pas le CLI — `fluttergo` reste le point d'entrée
  canonique et fonctionne seul.

Licence : MIT (voir `../LICENSE`).
