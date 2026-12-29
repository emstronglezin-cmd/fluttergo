# Changelog

Toutes les évolutions notables de Flutter Go sont documentées ici.
Le format s'inspire de [Keep a Changelog](https://keepachangelog.com/) ;
versionnement sémantique.

## [0.11.0] - 2026-11-21

### Modifié — Identité visuelle : nouvelle marque « Link Go »
- Le logo « Comet Link » de la 0.10.0 laissait le rayon traverser l'écran du
  moniteur et se lisait comme un « 0 » à 16 px. Il est **remplacé** par
  « Link Go » : anneau hexagonal (le maillon, donc la connexion entre les
  appareils) et chevron ambre (le « go », l'action).
- Chaque déclinaison est **rasterisée depuis le vecteur** (CairoSVG) au lieu
  d'être réduite depuis un bitmap unique : l'entaille centrale reste nette à
  16 px comme à 1024 px.
- Nouvelles variantes documentées : `fluttergo_mark_on_light.png`,
  `fluttergo_mark_on_dark.png` (marque seule, fonds clair et sombre).
- `brand/GUIDELINES.md` réécrit : concept, palette, tableau des emplacements
  d'intégration (fenêtre, barre des tâches, raccourcis, installateur,
  désinstalleur, site) et procédure de régénération.

### Modifié — Flutter Go Desktop : finition commerciale
- **Thème unifié** (`lib/src/brand.dart`) : palette unique, typographie
  explicite dans chaque style (un style de bouton n'hérite pas du `fontFamily`
  global — le rendu retombait sur une police de substitution hors Windows),
  états désactivés lisibles, thèmes de champs, de puces et de notifications.
- **Bandeau de contexte permanent** : état du diagnostic, appareils prêts et
  accès console visibles depuis n'importe quel écran.
- **Tableau de bord repensé** : bandeau de synthèse qui dit quoi faire
  ensuite (CLI absent → diagnostic → appareil → projet → tout est prêt), KPIs
  mesurés, liste des appareils réellement confirmés.
- **Diagnostic actionnable** : pour chaque contrôle en échec, la cause
  mesurée, ce que cela empêche, puis les corrections ordonnées. Une seule
  action est exécutable en un clic (redémarrer le serveur adb : effet sûr et
  réversible) ; les autres sont fournies comme commandes à copier, jamais
  lancées à votre place. Les URL de documentation sont présentées comme des
  liens, pas comme des commandes.
- **Appareils** : transport déduit de l'identifiant adb (USB / Wi-Fi /
  émulateur / navigateur), états « non autorisé » et « hors ligne » traités
  avec l'instruction correspondante, actualisation automatique toutes les 12 s
  tant que l'écran est ouvert (aucun sondage ailleurs).
- **Partage APK** : l'URL vient du CLI (jamais reconstruite), un test TCP réel
  vérifie que le serveur répond avant de laisser croire que le QR code
  fonctionne, et le serveur est arrêté en quittant l'écran.
- **Console** : filtre, inclusion de la sortie de session en cours, copie des
  lignes filtrées, défilement automatique.
- **Paramètres** : le chemin manuel du CLI est désormais **vérifié**
  (`--version`) avant d'être retenu, avec retour explicite en cas d'échec.
- **Collaboration** : états de session lisibles (démarrage, active, terminée,
  échec) au lieu d'une simple présence de processus ; jeton et adresse
  copiables.
- Messages d'erreur traduits en français utile (`lib/src/errors.dart`) au lieu
  d'exceptions brutes de processus.

### Corrigé — Mise en page
- Trois débordements réels (`RenderFlex overflowed`) sur les écrans Appareils,
  Console et Paramètres, révélés par le nouveau test responsive.
- Accès au contexte dans `dispose()` (écran Appareils) : référence conservée
  hors de l'arbre.
- Doublon d'étiquette « Émulateur » sur la liste des appareils.

### Ajouté — Tests
- `gui/test/responsive_test.dart` : les 10 écrans sont rendus à 1500, 1240 et
  980 px de large ; tout débordement fait échouer le test.
- `gui/test/_screenshots_test.dart` : génère les captures de documentation
  depuis le moteur Flutter réel (polices du SDK chargées), pour que les images
  publiées soient exactement le rendu du code.
- Garde-fou de version dans `scripts/build_gui_windows.ps1` et dans
  `release.yml` : CLI, GUI, `Brand.appVersion` et tag doivent coïncider.

### Modifié — Installateur
- `IconFilename` explicite sur **tous** les raccourcis (aucune icône générique
  possible), `UninstallDisplayIcon` conservé, `AppVerName` au nom du produit.

## [0.10.0] - 2026-11-17

### Ajouté — Identité visuelle Flutter Go (remplace l'héritage Flutter)
- **Logo original « Comet Link »** : deux appareils (écran desktop + téléphone)
  reliés par un rayon ambre sur badge bleu nuit. Créé pour Flutter Go —
  aucune ressemblance avec le logo Flutter (marque déposée).
  Source vectorielle `brand/fluttergo_mark.svg`, variantes PNG 16–1024,
  lockups horizontaux clair/sombre, `brand/fluttergo.ico` multi-résolution.
- **Charte** `brand/GUIDELINES.md` (concept, palette navy/amber, règles
  d'usage, fichiers fournis) ; générateur reproductible
  `brand/tools/generate_brand.py`.
- **Intégrations** : icône native du runner Windows (`.ico`), icône de
  l'installateur (`SetupIconFile`), raccourcis Menu Démarrer / Bureau
  (icône GUI), icône `UninstallDisplayIcon`, favicon + marque du portail
  web, en-tête README, marque embarquée dans la nav rail de la GUI.
- Métadonnées Windows (Runner.rc) : `ProductName`/`CompanyName`/
  `FileDescription`/`LegalCopyright` = « Flutter Go Desktop ».

### Ajouté — Fiabilité de la détection des appareils (priorité produit)
- `devices --json` / `fluttergo devices` **distinguent désormais les états
  adb** : `device` (autorisé), `unauthorized`, `offline`.
- Les appareils **non autorisés/hors ligne**, invisibles pour `flutter devices`,
  sont **affichés avec modèle** (parse de `adb devices -l`) au lieu d'une
  liste vide muette.
- GUI : colonne **État** avec pastilles colorées + bannière d'instructions
  (« Autorisez le débogage USB sur le téléphone » / « adb hors ligne :
  rebranchez / adb kill-server »).
- CLI : 5 nouveaux tests (`parseAdbDeviceDetails`, `mergeDeviceLists`) —
  suite CLI : **61/61 verte**.

### Ajouté — Sécurité & conformité
- **`SECURITY.md`** : modèle de menaces, contrôles vérifiés, limites
  connues, procédure de signalement et de révocation du token GitHub.
- **`docs/CESSION_HISTORIQUE.md`** : stratégie de présentation/cession
  (sauvegarde bundle, options historique, interdictions) — **aucune
  réécriture d'historique effectuée**.
- **`docs/COMMERCIALISATION.md`** : présentation produit factuelle,
  fonctionnalités réelles, prérequis, limites assumées, SBOM + licences,
  procédure de démonstration 15 min.
- Sauvegarde Git complète réalisée : `fluttergo-full-2026-11-17.bundle`.

### Modifié — Nettoyage du dépôt
- Supprimés (dev interne, préservés dans l'historique et les tags) :
  `FLUTTER_GO_PROMPT_DEVELOPPEMENT.md`, `FLUTTER_GO_CONTINUITE_OPENCODE.md`,
  `FLUTTER_GO_ETAT_PROJET.md`, `docs/phase-0-etude-faisabilite.md`.
- Vérifié : aucun secret dans l'arbre ni l'historique (`ghp_…` tronqué
  documenté dans la due diligence uniquement).

### Modifié — Versions
- CLI `0.10.0` (`pubspec.yaml`, `lib/src/version.dart`), GUI `0.10.0+1`,
  runner Windows `0.10.0` — vérification tag/pubspec active en release CI.

## [0.9.0] - 2026-11-14

### Ajouté — Flutter Go Desktop (GUI Windows)
- **Nouvelle application `gui/` (Flutter for Windows)** : centre de contrôle
  graphique pensé pour les débutants — 10 écrans : Tableau de bord,
  Diagnostic, Appareils, Projet Flutter, Connexion USB, Connexion sans fil,
  Partage APK, Collaboration (Host/Join), Console, Paramètres.
- Chaque action pilote le **vrai CLI `fluttergo`** (détection : réglage
  manuel → `FLUTTERGO_CLI` → PATH → `%LOCALAPPDATA%\Programs\FlutterGo\fluttergo.exe`)
  — aucun état simulé ; `doctor` / `devices` sont consommés en `--json`
  (jamais de parsing du texte localisé).
- Hot Reload / Hot Restart / Arrêt depuis l'app (stdin `r` / `R` / `q`) et
  **barre de session globale** pendant l'exécution (toujours accessible,
  quel que soit l'écran).
- Partage APK : le serveur HTTP du CLI sert l'APK ; la GUI affiche un
  **QR code bitmap** local (IP LAN réelle — jamais localhost), arrêt du
  serveur propre (`q` puis kill).
- iPhone / Attach : page dédiée et honnête — macOS obligatoire pour
  compiler/signer iOS ; depuis Windows uniquement l'attach à une app déjà
  installée.
- Journal intégré (info/avert./erreur, filtres, copier, effacer) dans
  l'onglet Console ; Paramètres (re-détection CLI, chemin manuel).
- **Tests GUI** : 16/16 (parseurs JSON + widget tests de navigation et
  d'écrans) — `flutter analyze` : 0 erreur, 0 warning.

### Ajouté — CLI : sortie `--json` (additif, rétro-compatible)
- `fluttergo doctor --json` → `{"ok":bool,"failures":n,"warnings":n,"checks":[…]}`
- `fluttergo devices --json` → `{"devices":[…]}` ; en cas d'échec :
  `{"devices":[],"error":"…"}` (exit 0). **Sans le flag, la sortie texte est inchangée.**

### Modifié — Installateur & distribution
- L'installateur embarque **Flutter Go Desktop** (`{app}\gui\`) en plus du
  CLI : raccourcis **Menu Démarrer** « Flutter Go Desktop » + raccourci
  **Bureau** (tâche cochée par défaut) ; vérification `--smoke-test`
  post-installation ; désinstallation symétrique (fichiers GUI supprimés).
- `verify_installation.ps1` : +4 contrôles (présence de l'exe GUI, bundle
  complet `flutter_windows.dll`, smoke test GUI, retrait GUI à la désinstallation).
- Nouveau script `scripts/build_gui_windows.ps1` (pub get → analyze →
  test → release → smoke test). `package_windows.ps1` exige désormais le
  build GUI ; le **zip portable** inclut `gui\`.

### CI
- Nouveau job `gui` (analyze + test, Ubuntu, retour rapide) et build GUI
  Release + smoke test intégré au **job Windows** avant le packaging Inno Setup.

### Versions
- CLI `0.9.0` (`pubspec.yaml`, `lib/src/version.dart`), GUI `0.9.0+1`
  (pubspec + `Runner.rc`). Le CLI reste utilisable seul, sans GUI.

### Notes honnêtes (détails : docs/DUE_DILIGENCE.md)
- Compilée/testée en CI Windows et sur Linux (build + 16 tests + lancement
  réel sous X11) ; **non exécutée encore sur un vrai poste Windows
  utilisateur** ni avec un vrai téléphone : cycle run + Hot Reload sur
  appareil, appairage Wi-Fi réel, build+QR+installation APK sur téléphone,
  Host/Join réel — à valider avant publication publique.
- La GUI ne remplace pas le CLI ; elle l'orchestre.

## [0.8.2] - 2026-11-13

### Modifié — Installateur : tout est automatique
- **Le PATH n'est plus une option à cocher** : `FlutterGo-Setup-<v>.exe`
  ajoute **toujours** le dossier d'installation au PATH **utilisateur**
  (`HKCU\Environment`, jamais le PATH système), sans doublons, immédiatement
  après l'installation — aucune case à cocher, aucune configuration manuelle.
  (Auparavant : tâche « Add Flutter Go to PATH » cochée par défaut mais
  désactivable.)
- Raccourci **Menu Démarrer** créé par défaut (toujours décochable).
- Fin du support du paramètre `/TASKS=addtopath` (supprimé) :
  `scripts/verify_installation.ps1` fait désormais une installation silencieuse
  standard, le PATH étant automatique — ASCII strict conservé.
- Message final de l'installateur : « Flutter Go is ready » + rappel qu'un
  **nouveau** terminal est requis (les terminaux ouverts gardent l'ancien PATH).
- Version `0.8.2` (`pubspec.yaml`, `lib/src/version.dart`). Le CLI lui-même
  est identique à 0.8.1 — la différence est dans l'installateur et la doc.

## [0.8.1] - 2026-11-09

### Corrigé — Audit complet (tests + distribution + portail)
- **`doctor` ne fait plus échouer une machine saine sans macOS** : le check
  « iOS toolchain » est désormais un **avertissement optionnel** hors macOS
  (icône ⚠) et ne compte plus comme échec — le script
  `scripts/verify_installation.ps1` (qui exige `doctor` → exit 0) fonctionne
  enfin sur un poste Windows/Linux complet. Message iOS corrigé
  (« not available on *linux/windows* » au lieu de Windows en dur).
- **`doctor` ne plante plus sur un SDK Android partiel** : `platforms/` ou
  `build-tools/` absents sont rapportés au lieu de lever une exception ;
  le comptage d'appareils ADB est protégé par un try/catch.
- **`findAdb()` cross-plateforme** : le binaire `adb` est correctement
  détecté sur macOS/Linux (auparavant `adb.exe` en dur → détection SDK
  cassée hors Windows) ; chemins SDK macOS (`~/Library/Android/sdk`) et
  Linux (`~/Android/Sdk`) ajoutés.
- **`fluttergo wifi` vérifie qu'adb répond** avant utilisation (message
  clair « adb not found » au lieu d'erreurs brutes ou d'un code mort
  inatteignable).
- **`fluttergo share`** : seul le chemin exact `/app.apk` sert l'APK
  (suppression du préfixe trop permissif `/app.apk*`).
- **Port d'équipe harmonisé** : le serveur d'équipe écoute par défaut sur
  **8511** (port assumé par `fluttergo join <ip>` sans port) avec repli
  automatique sur un port libre si 8511 est occupé — le port réel est
  toujours affiché au démarrage. Auparavant le serveur choisissait un port
  aléatoire, rendant le port par défaut de `join` incohérent.
- **Portail web** : `validWebhook()` ne lève plus d'exception quand la
  signature fournie a une longueur différente de l'HMAC attendu — retour
  401 propre au lieu d'une 500 (garde `timingSafeEqual` + test dédié).
- **Mode équipe — SSE réellement temps réel** : `dart:io` n'émet jamais
  les chunks d'une réponse SSE tant que `bufferOutput` reste à la valeur par
  défaut, même avec `flush()` — les coéquipiers ne recevaient **aucun**
  événement (logs live, notifications de push/reload). Corrigé
  (`bufferOutput = false` + `flush()` après chaque frame) ; test
  d'intégration SSE ajouté.
- **`fluttergo join --watch`** : le snapshot initial de `lib/` est désormais
  pris **au démarrage du watcher** au lieu d'attendre le premier
  `scanChanges()` — auparavant TOUS les fichiers `lib/` étaient poussés vers
  l'hôte comme « modifiés » au premier scan.
- **`release.yml`** : le hook de distribution externe utilisait
  `secrets.*` dans un `if:` de step — expression invalide (« secrets »
  n'est pas autorisé dans les conditions) ; remplacé par des `env:` au
  niveau du job. Workflow de checksums basculé sur `Set-Content`.
- **CI** : les workflows « pending » (pipeline Windows complet : build +
  Inno Setup + vérification install/uninstall) sont **activés** dans
  `.github/workflows/` — l'ancien token ne pouvait pas pousser de
  workflows, celui-ci en est capable ; la CI Windows + Linux et le job
  portail (Node 22, `npm ci`, `npm test`, `node --check`) tournent
  maintenant sur chaque push. `.github/workflows-pending/` et
  `ACTIVATION.md` supprimés (activation faite).
- **Dépendances web** : `npm audit fix` — 0 vulnérabilité restante
  (body-parser DoS, qs DoS).

### Ajouté — Couverture de tests
- CLI : `test/cli_test.dart` (dispatcher : `--version`, `help`, commande
  inconnue → exit 64), tests `TeeSink` (miroir stdout/SSE) et
  `test/team_server_test.dart` (intégration HTTP réelle : `/status` ouvert
  pour le handshake, 401 sans/avec mauvais token sur `/reload` `/restart`
  `/push` traversant `lib/../` → 400, 404 route inconnue,
  broadcast SSE reçu par un abonné `/events` connecté),
  `test/environment_test.dart` (`checkCommand` succès/échec sans exception,
  drapeau `optional`, `findAdb` non vide) et `test/join_test.dart`
  (`LocalLibWatcher` : baseline au démarrage, chemins relatifs `lib/`,
  séparateurs `/`, vrais changements détectés).
  **56/56 tests Dart verts.**
- Portail : 1 → **17 tests** (`node --test`) — validation d'inscription
  (400), doublon (409), mauvais mot de passe (401), `/api/me` sans session
  (401), webhook sans/avec mauvaise signature en production (401), webhook
  HMAC valide (200 + activation), idempotence du rejeu de webhook, checkout
  en mode démo (dev) et 503 `PAYMENT_NOT_CONFIGURED` (production),
  déconnexion (204 puis /api/me → 401), webhook `payment_failed`,
  page d'accueil servie en 200, checkout sans cookie (401).

### Modifié
- Version `0.8.1` (`pubspec.yaml`, `lib/src/version.dart`).
- Hygiène : `.gitignore` couvre `coverage/` ; chemins personnels
  `C:\Users\…` retirés de `FLUTTER_GO_ETAT_PROJET.md` ; nom propre
  (« iPhone 15 Pro ») dans `attach_test.dart`.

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
