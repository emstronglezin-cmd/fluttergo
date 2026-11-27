# Dossier technique

**Projet :** Flutter Go Desktop v0.11.0
**Date :** 27 novembre 2026
**Référence :** Phase 6 — Mission de préparation commerciale
**Public :** directeur technique, ingénieur logiciel, responsable produit

---

## 1. Le problème

Le développement d'applications Flutter requiert l'usage intensif de la ligne
de commande (`flutter`, `adb`, `dart`) et de multiples outils épars. Le
développeur doit :

- Vérifier que Flutter, ADB, Java et le SDK Android sont installés et
  configurés correctement (variables d'environnement).
- Connecter un appareil Android en USB, autoriser le débogage, vérifier
  qu'ADB le détecte.
- Pour le débogage sans fil (Android 11+), appairer l'appareil avec un code
  distinct du port de connexion (5555) — une étape que beaucoup d'outils
  confondent ou contournent.
- Lancer `flutter run`, surveiller les logs, déclencher le Hot Reload (r) et
  le Hot Restart (R) manuellement.
- Partager un APK pour test : construire, démarrer un serveur HTTP, générer
  un QR code, communiquer l'URL.
- Collaborer à plusieurs sur le même appareil : pas de solution native dans
  Flutter pour relay de Hot Reload entre développeurs.

Chaque étape est source d'erreurs, de perte de temps et de frustration,
surtout pour les développeurs débutants ou les équipes qui rejoignent
l'écosystème Flutter.

## 2. Proposition de valeur

Flutter Go Desktop rassemble **tous ces flux de travail** dans une interface
graphique Windows unifiée, avec un CLI sous-jacent utilisable en
automatisation. L'utilisateur :

- Lance un **diagnostic** en un clic qui vérifie réellement la présence et la
  configuration de Flutter, ADB, Java et des variables d'environnement.
- Voit les **appareils détectés** (USB, Wi-Fi, émulateur) avec leur état réel
  (autorisé, non autorisé, hors ligne) — jamais de faux « connecté ».
- Connecte un appareil **USB** ou **sans fil** via un assistant guidé qui
  distingue correctement le port d'appairage (Android 11+) du port 5555.
- Lance un projet Flutter et déclenche le **Hot Reload / Hot Restart** depuis
  l'interface.
- **Partage un APK** via un serveur HTTP local avec QR code généré
  automatiquement.
- **Collabore** en mode Host/Join : un développeur host lance le projet,
  les teammates rejoignent via un token et reçoivent les modifications de
  `lib/` en temps réel (SSE).

## 3. Architecture technique

```
┌─────────────────────────────────────────────┐
│           Flutter Go Desktop (GUI)           │
│         Application Flutter (Dart)           │
│   10 écrans · shell navigation latérale      │
├─────────────────────────────────────────────┤
│  gui/lib/src/                                │
│  ├── cli/cli_service.dart  ← JSON parsing    │
│  ├── cli/cli_models.dart   ← data models     │
│  ├── state.dart / state_scope.dart           │
│  ├── run_controller.dart                     │
│  └── screens/ (10 écrans)                    │
├───────────┬─────────────────────────────────┤
│  La GUI    │   Le CLI (fluttergo)             │
│  invoque   │   Application Dart autonome      │
│  le CLI    │   cli/fluttergo/lib/src/         │
│  via       │   ├── cli.dart (routeur)         │
│  Process   │   ├── commands/                  │
│  + JSON    │   │   ├── doctor.dart            │
│            │   │   ├── devices.dart           │
│            │   │   ├── wifi.dart              │
│            │   │   ├── run.dart (host)        │
│            │   │   ├── join.dart              │
│            │   │   ├── attach.dart            │
│            │   │   └── share.dart             │
│            │   ├── device.dart                │
│            │   ├── environment.dart           │
│            │   ├── team.dart                  │
│            │   └── reconnect.dart             │
├────────────┴─────────────────────────────────┤
│  Outils externes (non embarqués)              │
│  flutter · adb · dart (SDK)                   │
├──────────────────────────────────────────────┤
│  Windows (Inno Setup installer)               │
│  Portail web membres (Node.js/Express)        │
└──────────────────────────────────────────────┘
```

### Principes architecturaux

1. **GUI ≠ moteur** : la GUI ne réimplémente jamais la logique de Flutter ou
   d'ADB. Elle invoque le CLI (`fluttergo`) via `Process.run` et parse sa
   sortie JSON. Le CLI est l'unique source de vérité.
2. **CLI additif** : le CLI ne modifie jamais les outils sous-jacents. Il
   encapsule `flutter` et `adb` avec une sortie JSON structurée, sans les
   remplacer.
3. **Pas de localhost vers téléphone** : la communication appareil↔PC passe
   toujours par ADB, jamais par un socket direct.
4. **Pas de double moteur** : un seul `flutter run` par appareil. La GUI
   surveille le processus, ne lance pas un second.

## 4. Fonctionnement du CLI

Le CLI (`fluttergo`) est une application Dart autonome compilée en binaire
natif. Commandes disponibles :

| Commande | Rôle | Sortie |
|---|---|---|
| `fluttergo --version` | Version du CLI | `Flutter Go CLI 0.11.0` |
| `fluttergo doctor` | Diagnostic environnement | Texte ou `--json` |
| `fluttergo devices` | Liste des appareils détectés | Texte ou `--json` |
| `fluttergo run [--all] [device]` | Lance un projet sur un appareil | Logs flutter |
| `fluttergo host [--all] [device]` | Run + mode collaboration (serveur SSE) | Logs + token/URL |
| `fluttergo join host:port --token=T` | Rejoint une session host | Logs live + push |
| `fluttergo attach [device]` | Attache à un run existant | VM Service URI |
| `fluttergo wifi [pair IP:PORT CODE]` | Connexion sans fil | Étapes guidées |
| `fluttergo share [--no-build]` | Partage APK + QR code | URL + QR ASCII |

Le CLI produit du **JSON additif** (`--json`) que la GUI parse via
`cli_service.dart`. Le format est documenté dans `cli_models.dart`.

## 5. Fonctionnement de l'application desktop

L'application est écrite en Flutter, compilée pour Windows (runner C++).
Elle se compose de :

- **Shell** (`shell.dart`) : navigation latérale avec 10 entrées, bandeau de
  contexte permanent (diagnostic, appareils, console).
- **State management** (`state.dart`, `state_scope.dart`) : état global
  partagé (appareils, diagnostic, session en cours).
- **CLI service** (`cli_service.dart`) : invoque le CLI via `Process.run`,
  parse le JSON, expose des modèles typés.
- **10 écrans** : tableau de bord, diagnostic, appareils, projet Flutter,
  connexion USB, connexion sans fil, partage APK, collaboration, console,
  paramètres.

## 6. Mécanismes de communication

### GUI ↔ CLI
- `Process.run('fluttergo', ['doctor', '--json'])` → JSON parsé.
- Le CLI est trouvé via PATH (configuré par l'installateur) ou via un chemin
  manuel vérifié dans les paramètres.

### CLI ↔ Flutter SDK
- `Process.run('flutter', ['devices', '--machine'])` → JSON.
- `Process.run('flutter', ['run', ...])` → logs streamés.

### CLI ↔ ADB
- `Process.run('adb', ['devices', '-l'])` → parsing texte.
- `Process.run('adb', ['pair', ip:port, code])` → appairage Android 11+.
- `Process.run('adb', ['connect', ip:port])` → connexion TCP.
- `Process.run('adb', ['shell', 'ip', '-f', 'inet', 'addr', 'show', 'wlan0'])`
  → extraction IP.

### Collaboration (Host ↔ Join)
- **Host** démarre un serveur HTTP (Express/Node.js embarqué via Dart) sur un
  port libre. Token généré avec `Random.secure()` (base64url, 16 octets).
- **Join** se connecte via SSE (`/events`), reçoit les logs en temps réel.
- **Push de fichiers** : `POST /push` avec token, chemin sanitizé (`lib/`
  uniquement, pas de traversal).
- **Reload/Restart** : `POST /reload` et `POST /restart` avec token →
  déclenche `r` ou `R` dans le processus `flutter run` du host.

## 7. Détection USB

1. `adb devices -l` → parsing des lignes (serial, state, model).
2. `flutter devices --machine` → JSON (id, name, platform, emulator).
3. **Fusion** (`mergeDeviceLists` dans `device.dart`) : combine les deux
   sources, annote chaque appareil avec son état ADB réel
   (`device` = autorisé, `unauthorized`, `offline`).
4. Les appareils `unauthorized` ou `offline` sont affichés avec l'instruction
   correspondante (autoriser le débogage sur le téléphone / reconnecter).

## 8. Connexion sans fil

### Android 11+ (appairage)
1. L'utilisateur active « Débogage sans fil » sur le téléphone.
2. L'utilisateur ouvre « Appairer avec code » → affiche IP:PORT (port
   d'appairage, ≠ 5555) et un code à 6 chiffres.
3. Le CLI exécute `adb pair IP:PORT CODE`.
4. Puis `adb connect IP:5555` (port de connexion standard).
5. Le port d'appairage et le port de connexion sont **explicitement
   distingués** dans l'interface.

### Android 10 et inférieur (TCP/IP)
1. Connecter en USB d'abord.
2. `adb tcpip 5555` → bascule le daemon en mode TCP.
3. Extraire l'IP wlan0 via `adb shell ip -f inet addr show wlan0`.
4. `adb connect IP:5555`.
5. Débrancher le câble.

### Reconnexion
`reconnect.dart` implémente un polling : tant que l'appareil n'est pas
retrouvé, la détection est relancée à intervalles réguliers, avec timeout
configurable.

## 9. Hot Reload et Hot Restart

- **Hot Reload** : envoie la touche `r` sur l'entrée standard du processus
  `flutter run` actif. Le CLI le fait via `stdin.writeln('r')`.
- **Hot Restart** : envoie `R` (majuscule).
- En mode collaboration, le host reçoit les commandes via HTTP (`/reload`,
  `/restart`) et les relaye au processus `flutter run`.

## 10. Partage APK

1. `flutter build apk --release` (ou skip avec `--no-build` si l'APK existe).
2. Détection de l'IP LAN locale (`pickLanIp()` : préfère 192.168.x.x).
3. Démarrage d'un serveur HTTP servant l'APK.
4. Génération d'un QR code (`package:qr`) encodant l'URL
   `http://IP:PORT/app.apk`.
5. Le QR est rendu en ASCII (CLI) et en widget (GUI).
6. Test TCP réel avant d'afficher le QR (la GUI vérifie que le serveur
   répond).
7. Serveur arrêté en quittant l'écran.

## 11. Collaboration Host/Join

- **Host** : `fluttergo host` lance `flutter run` + un serveur HTTP.
  Génère un token et affiche l'URL de connexion.
- **Join** : `fluttergo join IP:PORT --token=T` se connecte en SSE,
  reçoit les logs en temps réel. Avec `--watch`, pousse les modifications
  de `lib/` au host.
- **Sécurité** : token requis pour `/reload`, `/restart`, `/push`.
  Les chemins sont sanitizés (`lib/` uniquement, pas de `..`).

## 12. Plateformes prises en charge

| Plateforme | Support | Note |
|---|---|---|
| Windows 10/11 (x64) | Production | Installateur Inno Setup, GUI Flutter Windows |
| Linux | Compilation/test | Non distribué commercialement (utilisé pour CI et captures) |
| macOS | Non supporté | Flutter supporte macOS mais Flutter Go n'est pas compilé pour |
| Appareils Android | Cible de débogage | USB (toutes versions) + sans fil (Android 11+) |

## 13. Dépendances

Voir `docs/ownership/inventaire-licences.md` (SBOM complet).

Résumé : 2 dépendances Dart (CLI), 3+Flutter SDK (GUI), 2 NPM (web).
Toutes sous licences permissives (MIT/BSD-3-Clause/Apache 2.0).

## 14. Limites techniques

1. **ADB requis** : Flutter Go ne fonctionne pas sans ADB installé. Le
   diagnostic le détecte et guide l'installation.
2. **Flutter SDK requis** : non embarqué dans l'installateur. L'utilisateur
   doit avoir Flutter installé.
3. **Windows uniquement** : l'installateur et la GUI sont compilés pour
   Windows x64. Pas de macOS.
4. **Pas de signature de code** : l'exe n'est pas signé avec un certificat
   Authenticode. Windows SmartScreen affiche un avertissement au premier
   lancement.
5. **Collaboration en LAN uniquement** : le mode Host/Join fonctionne sur le
   réseau local. Pas de relay internet.
6. **Partage APK en LAN uniquement** : le serveur HTTP est accessible sur le
   réseau local uniquement.
7. **Hot Reload via stdin** : la méthode repose sur l'envoi de caractères au
   processus `flutter run`. Si Flutter change son protocole interne, une
   adaptation sera nécessaire.
8. **Tests matériels non exécutés** : voir `docs/testing/registre-resultats.md`.

## 15. Résultats de tests

Voir `docs/testing/registre-resultats.md` pour le détail complet.

- **111 tests automatisés** : 111 RÉUSSI (61 CLI + 18 GUI + 17 web + 15 CI Windows)
- **Tests fonctionnels** : 27 RÉUSSI / 39 NON TESTÉ (matériel requis)
- **CI v0.11.0** : 4/4 jobs success

## 16. Exigences système

| Exigence | Minimum | Recommandé |
|---|---|---|
| OS | Windows 10 (x64) | Windows 11 |
| RAM | 4 Go | 8 Go |
| Disque | 100 Mo (Flutter Go) | + 2 Go (Flutter SDK + ADB) |
| Flutter SDK | 3.x | Dernière stable |
| ADB | Platform Tools récent | Dernière version |
| Android | 5.0+ (USB) / 11+ (sans fil) | Android 13+ |
| Réseau | — | Wi-Fi pour débogage sans fil |
