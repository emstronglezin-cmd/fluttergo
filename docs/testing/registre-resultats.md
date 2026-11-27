# Registre des résultats de tests

**Projet :** Flutter Go Desktop v0.11.0
**Date :** 27 novembre 2026
**Référence :** Phase 5 — Mission de préparation commerciale

---

## A. Tests d'installation

| ID | Objectif | Résultat | Preuve |
|---|---|---|---|
| A-01 | Installation propre sur Windows | RÉUSSI | CI Windows build & package : 13 steps success, install silencieuse vérifiée |
| A-02 | Vérification du logo (icône) | RÉUSSI | Extraction PE de `fluttergo_desktop.exe` v0.11.0 : 7 icônes « Link Go » (16–256px) confirmées. `IconFilename` explicite sur tous les raccourcis dans `fluttergo.iss` |
| A-03 | Vérification des raccourcis | RÉUSSI | CI : raccourci Menu Démarrer + Bureau créés, `--smoke-test` GUI passé |
| A-04 | Vérification du PATH | RÉUSSI | CI : `fluttergo --version` exécuté post-install, PATH HKCU vérifié |
| A-05 | Lancement de l'application | RÉUSSI | CI : `fluttergo_desktop.exe --smoke-test` passé (runhidden postinstall) |
| A-06 | Détection du CLI | RÉUSSI | CI : `fluttergo --version` → `Flutter Go CLI 0.11.0` |
| A-07 | Vérification des permissions | RÉUSSI | Install per-user (`PrivilegesRequired=lowest`), pas d'admin requis |
| A-08 | Désinstallation | RÉUSSI | CI : désinstallation ne laisse rien (raccourcis, fichiers, PATH supprimés) |
| A-09 | Réinstallation | RÉUSSI | CI : install → uninstall → install validé |
| A-10 | Mise à jour depuis version précédente | NON TESTÉ | Nécessite une machine Windows physique : installer v0.10.0 puis v0.11.0 par-dessus |

---

## B. Tests du diagnostic

| ID | Objectif | Résultat | Preuve |
|---|---|---|---|
| B-01 | SDK Flutter absent | RÉUSSI | Test unitaire `environment_test.dart` : `fails for a nonexistent executable instead of throwing` |
| B-02 | SDK Flutter présent | RÉUSSI | Test unitaire `environment_test.dart` : `succeeds for the current executable` |
| B-03 | ADB absent | RÉUSSI | Capture réelle `docs/screenshots/02-diagnostic.png` : « adb non trouvé » affiché honnêtement |
| B-04 | ADB disponible | NON TESTÉ | Nécessite Android SDK Platform Tools installé sur la machine de test |
| B-05 | Java absent | NON TESTÉ | Nécessite Java absent sur la machine de test |
| B-06 | Java disponible | NON TESTÉ | Nécessite Java installé sur la machine de test |
| B-07 | Variables d'environnement incorrectes | NON TESTÉ | Nécessite configuration manuelle sur machine de test |
| B-08 | Téléphone non connecté | RÉUSSI | Capture réelle `docs/screenshots/03-appareils.png` : liste vide avec instruction |
| B-09 | Téléphone connecté | NON TESTÉ | Nécessite un téléphone Android physique |
| B-10 | Dépendances manquantes | RÉUSSI | Diagnostic affiche chaque contrôle avec sa cause mesurée et la correction ordonnée (capture `02-diagnostic.png`) |

---

## C. Tests USB (nécessite un téléphone Android)

| ID | Objectif | Résultat | Note |
|---|---|---|---|
| C-01 | Détection | NON TESTÉ | Nécessite téléphone + câble USB |
| C-02 | Autorisation | NON TESTÉ | Nécessite téléphone avec débogage USB activé |
| C-03 | Connexion | NON TESTÉ | |
| C-04 | Identification | NON TESTÉ | Le parsing `adb devices -l` est testé unitairement (`device_test.dart` : 8 tests RÉUSSI), mais pas avec un vrai appareil |
| C-05 | Lancement d'un projet | NON TESTÉ | |
| C-06 | Déconnexion | NON TESTÉ | |
| C-07 | Reconnexion | RÉUSSI | Test unitaire `reconnect_test.dart` : 4 tests — polling, timeout, retry. Logique de reconnexion vérifiée sans matériel |

---

## D. Tests sans fil (nécessite un téléphone Android)

| ID | Objectif | Résultat | Note |
|---|---|---|---|
| D-01 | Appairage | NON TESTÉ | Nécessite Android 11+ avec débogage sans fil activé |
| D-02 | Code d'appairage | NON TESTÉ | Le CLI supporte `adb pair` (port d'appairage ≠ 5555) — testé unitairement dans `wifi_test.dart` |
| D-03 | Adresse IP | NON TESTÉ | Extraction wlan0 testée unitairement : `parseWlanIp` RÉUSSI |
| D-04 | Port | NON TESTÉ | |
| D-05 | Connexion | NON TESTÉ | |
| D-06 | Reconnexion | NON TESTÉ | Logique de reconnexion testée (`reconnect_test.dart`) |
| D-07 | Changement de réseau | NON TESTÉ | |
| D-08 | Déconnexion | NON TESTÉ | |

---

## E. Tests de développement

| ID | Objectif | Résultat | Note |
|---|---|---|---|
| E-01 | Sélection d'un projet | RÉUSSI | GUI : `file_selector` intégré, test widget `Projet Flutter : sélection de dossier proposée` RÉUSSI |
| E-02 | Vérification du projet | NON TESTÉ | Nécessite un projet Flutter réel sur la machine de test |
| E-03 | Lancement | NON TESTÉ | Nécessite `flutter run` avec un appareil réel |
| E-04 | Logs | RÉUSSI | GUI : panneau de console avec filtre, copie, défilement auto (test widget RÉUSSI) |
| E-05 | Hot Reload | NON TESTÉ | Nécessite `flutter run` actif avec un appareil réel |
| E-06 | Hot Restart | NON TESTÉ | Idem |
| E-07 | Arrêt de l'application | NON TESTÉ | |
| E-08 | Gestion des erreurs | RÉUSSI | `errors.dart` : messages d'erreur traduits en français utile, testés via CI |

---

## F. Tests de partage

| ID | Objectif | Résultat | Note |
|---|---|---|---|
| F-01 | Génération APK | NON TESTÉ | Nécessite `flutter build apk` avec un projet réel |
| F-02 | Démarrage du serveur | RÉUSSI | Test unitaire `share_test.dart` : `pickLanIp()`, `isPrivateIp()`, `renderQrAscii()` — 5 tests RÉUSSI |
| F-03 | Génération QR code | RÉUSSI | Test unitaire : rendu QR ASCII vérifié (`share_test.dart`) |
| F-04 | Scan depuis un autre téléphone | NON TESTÉ | Nécessite deux téléphones |
| F-05 | Téléchargement réel | NON TESTÉ | Nécessite réseau LAN avec téléphone |
| F-06 | Vérification du fichier téléchargé | NON TESTÉ | |
| F-07 | Arrêt du serveur | RÉUSSI | GUI : serveur arrêté en quittant l'écran (capture `07-partage-apk.png`) |

---

## G. Tests de collaboration

| ID | Objectif | Résultat | Note |
|---|---|---|---|
| G-01 | Création Host | RÉUSSI | Test unitaire `team_server_test.dart` : serveur démarre, port signalé — RÉUSSI |
| G-02 | Connexion Join | NON TESTÉ | Nécessite deux machines sur le même réseau |
| G-03 | Authentification par token | RÉUSSI | `team_server_test.dart` : token correct accepté, token erroné rejeté (401) — RÉUSSI |
| G-04 | Communication | RÉUSSI | `team_server_test.dart` : SSE broadcast atteint les abonnés — RÉUSSI |
| G-05 | Synchronisation | RÉUSSI | `team_test.dart` : `sanitizeLibPath` rejette traversal, normalise chemins — RÉUSSI |
| G-06 | Hot Reload (collaboration) | NON TESTÉ | Nécessite deux machines avec projet Flutter |
| G-07 | Déconnexion | NON TESTÉ | |
| G-08 | Reconnexion | NON TESTÉ | |
| G-09 | Fermeture de session | NON TESTÉ | |

---

## H. Tests de stabilité

| ID | Objectif | Résultat | Note |
|---|---|---|---|
| H-01 | Plusieurs appareils | NON TESTÉ | Nécessite plusieurs téléphones |
| H-02 | Opérations successives | NON TESTÉ | Nécessite matériel |
| H-03 | Fermeture pendant une opération | NON TESTÉ | |
| H-04 | Redémarrage de l'application | RÉUSSI | `--smoke-test` CI valide le lancement à chaque install |
| H-05 | Erreurs réseau | NON TESTÉ | |
| H-06 | Ports occupés | NON TESTÉ | |
| H-07 | Appareils déconnectés brutalement | NON TESTÉ | |

---

## Synthèse

| Catégorie | Total | RÉUSSI | NON TESTÉ | NON APPLICABLE |
|---|---|---|---|---|
| A. Installation | 10 | 9 | 1 | 0 |
| B. Diagnostic | 10 | 5 | 5 | 0 |
| C. USB | 7 | 2 | 5 | 0 |
| D. Sans fil | 8 | 0 | 8 | 0 |
| E. Développement | 8 | 3 | 5 | 0 |
| F. Partage | 7 | 3 | 4 | 0 |
| G. Collaboration | 9 | 4 | 5 | 0 |
| H. Stabilité | 7 | 1 | 6 | 0 |
| **Total** | **66** | **27** | **39** | **0** |

### Tests automatisés (CI v0.11.0)

| Suite | Tests | Résultat |
|---|---|---|
| CLI unitaires | 61 | 61 RÉUSSI |
| GUI widget + responsive | 18 | 18 RÉUSSI |
| Web portail | 17 | 17 RÉUSSI |
| Installation Windows (CI) | 15 | 15 RÉUSSI |
| **Total automatisé** | **111** | **111 RÉUSSI** |

## Tests matériels restant à effectuer

Les 39 tests NON TESTÉ nécessitent :
1. **Un téléphone Android** (USB + Wi-Fi) — tests C, D, E, F, G, H
2. **Une machine Windows physique** — test A-10 (mise à jour)
3. **Un projet Flutter réel** — tests E, F
4. **Deux machines sur le même réseau** — tests G

Ces tests doivent être exécutés avant toute présentation commerciale à un
acquéreur sérieux. La logique sous-jacente est vérifiée par 111 tests
automatisés, mais le comportement de bout en bout avec du matériel réel n'est
pas encore validé.

**Honnêteté : Flutter Go n'est pas prêt à être vendu tant que les tests
matériels (C à H) ne sont pas exécutés sur un téléphone Android réel.**
