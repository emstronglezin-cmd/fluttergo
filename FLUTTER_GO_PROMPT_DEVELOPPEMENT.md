# Flutter Go — Prompt de développement

## Vision

Construire **Flutter Go**, un outil de développement offrant une expérience proche d’Expo Go, mais pour les projets Flutter.

Le développeur travaille sur Windows, connecte un téléphone Android ou un iPhone, puis visualise directement son application Flutter sur le téléphone. Une modification Dart doit apparaître via Hot Reload sans générer manuellement un APK ou un IPA à chaque modification.

```text
CODE
  ↓
FLUTTER GO
  ↓
TÉLÉPHONE
  ↓
APPLICATION
  ↓
MODIFICATION DART
  ↓
HOT RELOAD
  ↓
APPLICATION MISE À JOUR
```

## Architecture

Ne pas réimplémenter Flutter. Réutiliser au maximum :

- `flutter run --machine`
- `flutter attach`
- VM Service
- Hot Reload
- Hot Restart
- DevFS lorsqu'il est accessible via les mécanismes officiels.

Architecture MVP :

```text
Flutter Go → Flutter Tool → Device
```

Architecture future :

```text
Flutter Go → Flutter Go Runtime → Device
```

Ne pas développer le runtime futur avant validation complète du MVP.

## Commandes

Fournir :

```bash
fluttergo doctor
fluttergo devices
fluttergo run
```

### fluttergo doctor

Vérifier réellement Flutter, Dart, Android SDK, ADB, Java, outils iOS disponibles, réseau, appareils, Developer Mode et signing lorsque pertinent.

### fluttergo devices

Détecter les appareils Android USB/Wi-Fi, émulateurs Android et appareils iOS disponibles.

### fluttergo run

Dans un projet Flutter :

1. détecter `pubspec.yaml` ;
2. vérifier le projet Flutter ;
3. vérifier Flutter/Dart ;
4. détecter les appareils ;
5. sélectionner un appareil ;
6. démarrer la session ;
7. lancer l'application ;
8. afficher les logs ;
9. Hot Reload ;
10. Hot Restart ;
11. watcher de fichiers ;
12. maintien de session.

Exemple :

```text
Flutter Go 🚀

Project: my_app

Devices:
1. iPhone
2. Pixel

Select device:
>
```

Puis :

```text
✓ Device connected
✓ Development session started
✓ Application running

[r] Hot Reload
[R] Hot Restart
[l] Logs
[d] DevTools
[q] Quit

Watching files...
```

## Hot Reload

Une modification Dart simple ne doit pas déclencher un build natif complet.

```text
Dart changed
   ↓
File watcher
   ↓
Debounce
   ↓
Flutter Tool / incremental compilation
   ↓
VM Service / reloadSources
   ↓
Flutter reassemble
   ↓
UI updated
```

Exemple :

```dart
Text('Hello')
```

devient :

```dart
Text('Hello Flutter Go')
```

Résultat :

```text
⚡ Hot Reload
✓ Updated in 0.82s
```

L'état doit être conservé lorsque Flutter le permet.

## Watcher

Surveiller notamment `lib/` et `assets/`. Utiliser un debounce pour éviter les reloads multiples.

Distinguer :

```text
lib/*.dart       → Hot Reload
pubspec.yaml     → action adaptée
ios/*            → native rebuild requis
android/*        → native rebuild requis
```

## Android

Supporter :

- Android USB ;
- Android Wi-Fi lorsque disponible ;
- Android Emulator ;
- Hot Reload ;
- Hot Restart ;
- logs ;
- reconnexion.

Une installation initiale peut être nécessaire, mais les modifications Dart doivent ensuite utiliser Hot Reload.

## iOS

Supporter le développement iOS sans contourner les protections Apple.

Vérifier :

- iPhone détecté ;
- Developer Mode ;
- outils Apple disponibles ;
- signature de développement ;
- environnement Flutter compatible.

Ne jamais prétendre qu'une application App Store unique peut exécuter n'importe quel projet Flutter comme Expo Go. Le MVP vise un environnement développeur correctement signé.

## Pairing

Préparer un pairing local :

```text
Windows
  ↓
QR code
  ↓
Flutter Go Companion
  ↓
Secure pairing
  ↓
Registered device
```

Messages minimum :

```text
hello
pair
status
start
reload
restart
stop
log
error
device_info
heartbeat
disconnect
```

Utiliser des modèles Dart typés.

## Session

Créer :

```dart
abstract class FlutterRuntime {
  Future<void> start();
  Future<void> attach();
  Future<void> reload();
  Future<void> restart();
  Future<void> stop();
  Stream<FlutterRuntimeEvent> get events;
}
```

Implémentation MVP :

```text
OfficialFlutterToolRuntime
```

Future :

```text
FlutterGoRuntime
```

États :

```text
disconnected
pairing
connecting
starting
running
reloading
restarting
error
stopped
```

## Reconnexion

Après perte réseau :

```text
Connection lost
   ↓
Retry
   ↓
Device found
   ↓
Session restored
```

Utiliser heartbeat, timeout, retry et exponential backoff.

Objectif : reconnexion < 10 secondes lorsque l'environnement le permet.

## Performance

Objectif :

> modification UI simple → affichage < 3 secondes.

Mesurer réellement :

```text
file change
incremental compilation
transfer
VM reload
reassemble
total
```

Ne jamais inventer une mesure.

## Sécurité

Ne pas :

- exposer inutilement le serveur sur Internet ;
- accepter n'importe quel appareil ;
- stocker inutilement les tokens en clair ;
- contourner les protections iOS ;
- simuler une fonctionnalité non fonctionnelle.

## Hors périmètre MVP

Ne pas développer maintenant :

- marketplace ;
- compte cloud ;
- abonnement ;
- analytics cloud ;
- backend distant ;
- éditeur de code ;
- IDE complet ;
- déploiement App Store ;
- release APK/IPA comme fonctionnalité centrale ;
- microservices ;
- runtime Flutter Go complet.

## Critères de validation

### Android

- [ ] appareil détecté
- [ ] session lancée
- [ ] application affichée
- [ ] Hot Reload
- [ ] Hot Restart
- [ ] logs
- [ ] reconnexion

### iOS

- [ ] iPhone détecté
- [ ] prérequis développeur vérifiés
- [ ] session lancée
- [ ] application affichée
- [ ] Hot Reload
- [ ] Hot Restart
- [ ] logs
- [ ] reconnexion

### Performance

- [ ] modification UI simple < 3 s
- [ ] état conservé pendant Hot Reload
- [ ] pas de rebuild natif inutile
- [ ] reconnexion < 10 s

## Méthode

Travailler par étapes :

1. `fluttergo doctor`
2. `fluttergo devices`
3. `fluttergo run` Android
4. Hot Reload Android
5. transport réseau
6. iOS
7. pairing
8. reconnexion
9. optimisation

Après chaque étape : tester réellement, documenter les limites et mettre à jour le fichier d'état du projet.

## Règle absolue

Une fonctionnalité n'est terminée que lorsqu'elle fonctionne réellement.

Le premier objectif est :

```text
Windows
  ↓
fluttergo run
  ↓
Android/iPhone
  ↓
Flutter application
  ↓
Dart modification
  ↓
Hot Reload
  ↓
UI mise à jour
```
