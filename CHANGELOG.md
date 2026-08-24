# Changelog

Toutes les évolutions notables de Flutter Go sont documentées ici.
Le format s'inspire de [Keep a Changelog](https://keepachangelog.com/) ;
versionnement sémantique.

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
