# Comment tester Flutter Go vous-même

> Guide pratique — tout ce qu'il faut pour vérifier le projet, du zéro à la
> CI verte. Aucun secret requis pour les tests ; les commandes sont en FR.

## Prérequis

| Outil | Version | Pour quoi |
|---|---|---|
| Git | quelconque | cloner / pousser |
| SDK Dart (ou Flutter SDK, qui l'inclut) | ≥ 3.5 | CLI `fluttergo` |
| Node.js | **22.x** (verrouillé) | portail Pro (`web/`) — `better-sqlite3` refuse les versions récentes |
| npm | 10.x | installer les deps du portail |
| Windows 10/11 | — | seulement pour tester l'installateur de bout en bout |

Le dépôt est privé : le clone se fait avec votre compte/invitation GitHub.

```bash
git clone https://github.com/emstronglezin-cmd/fluttergo.git
cd fluttergo
```

## 1. Tests de la CLI (Dart) — résultat attendu : 61/61 ✅

```bash
cd cli/fluttergo
dart pub get      # installe les dépendances (première fois)
dart analyze      # (optionnel) doit afficher "No issues found!"
dart test         # lance les 61 tests (unitaires + intégration HTTP)
```

Ce que couvrent les tests :

- dispatcher CLI (`--version`, `help`, exit codes) ;
- parseurs (appareils `flutter --machine`, sélection multi-appareils,
  sélection `devices`, IP `pickLanIp`, `parseFlutterDevicesJson`…) ;
- reconnexion automatique (`reconnect_test.dart`) ;
- serveur d'équipe en HTTP réel (`team_server_test.dart`) : 401 sans token,
  rejet de `lib/../`, 404, et **broadcast SSE reçu par un abonné `/events`** ;
- watcher `--watch` (`join_test.dart`) : baseline prise au démarrage ;
- diagnostic d'environnement (`environment_test.dart`) ;
- TeeSink (copie stdout ↔ logs/SSE).

## 2. Tests du portail Pro (Node) — résultat attendu : 17/17 ✅

```bash
cd web
npm ci            # installation reproductible depuis package-lock.json
npm test          # node --test : 17 tests API + page statique
```

Couvre : inscription (400/409/401), session, webhook HMAC (401 sans/avec
mauvaise signature en production, 200 si valide, **rejeu idempotent**),
`payment_failed`, déconnexion (204 → `/api/me` 401), checkout démo (dev) /
503 en prod sans clés SasPay, page `/` servie.

## 3. Vérifier l'installateur Windows (poste Windows requis)

```powershell
# Compile + analyse + tests + binaire + smoke test :
powershell -ExecutionPolicy Bypass -File scripts\build_windows.ps1
# Packaging (installateur + zip portable dans dist\) :
powershell -ExecutionPolicy Bypass -File scripts\package_windows.ps1
# Install silencieuse + vérification (doctor exit 0, PATH, uninstall) :
powershell -ExecutionPolicy Bypass -File scripts\verify_installation.ps1 `
    -Artifact dist\FlutterGo-Setup-<version>.exe -Uninstall
```

Chaque tag `v*` refait ce pipeline en CI et publie la release : vous pouvez
comparer le SHA-256 de votre build local avec celui de
`SHA256SUMS.txt` (site + release) — ils doivent être **identiques** si les
mêmes sources et le même SDK sont utilisés.

## 4. Vérifier le site public et les téléchargements

Site : <https://emstronglezin-cmd.github.io/fluttergo-site/>

```powershell
certutil -hashfile FlutterGo-Setup-0.11.0.exe SHA256
# comparer avec la valeur publiée dans SHA256SUMS.txt
```

## 5. Suivre la CI GitHub Actions

Onglet **Actions** du dépôt `emstronglezin-cmd/fluttergo` :

- workflow **CI** — 3 jobs : *Windows build & package* (build + Inno Setup +
  install/vérification/désinstallation silencieuse), *Linux sanity*,
  *Membership portal* (`npm ci`, `npm test`, `node --check`).
- workflow **Release** — se déclenche sur un tag `v*` (ex. `v0.11.0`) :
  vérifie que tag == version `pubspec.yaml`, rebuild, re-tests, SHA256,
  publie la Release avec les binaires.

Règle maison : on ne taggue **qu'après** une CI verte sur `main`.

## 6. Ajouter un test à votre tour

- Un test CLI se met dans `cli/fluttergo/test/`, en suivant la forme
  `group('…', () { test('…', () async { … }); });`.
- Un test portail se met dans `web/test/server.test.js` (`node --test`).
- Avant toute PR : `dart analyze` propre + `dart test` vert
  (+ `npm test` si vous touchez `web/`). La CI refuse de merger du rouge.
