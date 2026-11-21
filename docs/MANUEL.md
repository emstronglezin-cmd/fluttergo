# Flutter Go — Manuel d'installation et d'utilisation

**Version du document :** alignée sur Flutter Go **v0.11.0** (2026-11-21)
**Dépôt :** https://github.com/emstronglezin-cmd/fluttergo (privé — accès sur invitation)
**Site public / téléchargement :** https://emstronglezin-cmd.github.io/fluttergo-site/
**Licence :** MIT — gratuit, utilisable et modifiable librement

---

## 1. Présentation

**Flutter Go** est l'expérience « Expo Go » pour Flutter : une CLI légère qui
donne à un projet Flutter un cycle de développement instantané. Elle **ne
réimplémente pas Flutter** — elle pilote le daemon officiel
(`flutter run --machine`, `flutter attach --machine`) avec un watcher de
fichiers `lib/**/*.dart` et un serveur local de partage.

Fonctions principales :

| Fonction | Commande |
|---|---|
| Diagnostic d'environnement | `fluttergo doctor` |
| Liste des appareils | `fluttergo devices` |
| Lancer l'app + Hot Reload auto | `fluttergo run` |
| Connexion Wi-Fi au téléphone (sans câble) | `fluttergo wifi` |
| Installer l'app par QR code (style Expo Go) | `fluttergo share` |
| Plusieurs appareils à la fois | `fluttergo run --all` |
| Plusieurs développeurs sur un appareil partagé | `fluttergo host` / `fluttergo join` |
| iPhone sans Mac au quotidien | `fluttergo attach` |

Depuis **0.10.0**, le même moteur est aussi disponible en version graphique :
**Flutter Go Desktop** (Flutter for Windows), livré dans le même installateur.
Voir le §3.5.

Le dépôt contient aussi le **portail Flutter Go Pro** (`web/`) : site
d'inscription avec abonnement à 1 €/mois, paiement via SasPay, sans jamais
manipuler les données bancaires.

---

## 2. Prérequis

### 2.1 Pour la CLI (obligatoire)

| Élément | Version | Notes |
|---|---|---|
| **Flutter SDK** | stable | Flutter Go pilote `flutter` — il ne le remplace pas. `flutter doctor` doit fonctionner. |
| **Dart SDK** | ≥ 3.5 | Inclus dans le Flutter SDK. Séparé uniquement pour la compilation depuis les sources. |
| **Git** | quelconque | Pour cloner le dépôt. |

### 2.2 Selon votre cible

| Cible | Prérequis |
|---|---|
| **Web (Chrome/Edge)** | Flutter + Chrome et/ou Edge — fonctionne tout de suite |
| **Android (USB / émulateur)** | Android SDK (platform-tools ≥, `adb`), « Débogage USB » activé sur le téléphone, licences acceptées (`flutter doctor --android-licenses`) |
| **Android sans fil** | Une première connexion USB (ou Android 11+ avec débogage sans fil) — voir §6.4 |
| **iPhone — build/signature** | **macOS + Xcode, une fois par projet** (contrainte Apple incontournable) |
| **iPhone — au quotidien** | L'app déjà installée sur le téléphone + le PC et le téléphone **sur le même Wi-Fi** — aucun Mac requis ensuite |
| **Mode équipe** | Les PCs et l'appareil partagé sur le **même réseau local**, port **8511/tcp** ouvert entre eux |

### 2.3 Pour le portail Pro (optionnel)

| Élément | Version |
|---|---|
| Node.js | **22.x** (verrouillé — `better-sqlite3` ne supporte pas les versions trop récentes) |
| npm | 10.x |

---

## 3. Installation

### 3.1 Windows — installateur (recommandé)

1. Téléchargez `FlutterGo-Setup-<version>.exe` depuis le
   [site Flutter Go](https://emstronglezin-cmd.github.io/fluttergo-site/)
   (accès public ; ou, en tant que collaborateur, depuis les
   [Releases GitHub](https://github.com/emstronglezin-cmd/fluttergo/releases)).
2. Double-cliquez sur l'installateur. Aucune élévation administrateur n'est
   nécessaire (installation **par utilisateur** dans
   `%LOCALAPPDATA%\Programs\FlutterGo`).
3. **Rien à choisir** : l'installateur ajoute **automatiquement** `fluttergo`
   au PATH **utilisateur** (jamais au PATH système, sans créer de doublons),
   installe **Flutter Go Desktop** (app graphique) dans `{app}\gui\`, crée les
   raccourcis Menu Démarrer (décochable) dont « Flutter Go Desktop », un
   raccourci Bureau (décochable), et vérifie l'installation en arrière-plan
   (y compris un smoke test GUI). Aucune option obligatoire — tout est configuré.
4. Terminez l'installation, puis **ouvrez un NOUVEAU terminal**
   (PowerShell, CMD ou Windows Terminal).
5. Vérifiez :

```powershell
fluttergo --version
fluttergo doctor
```

**Archive portable** : `FlutterGo-Portable-<version>.zip` contient `fluttergo.exe`
et le bundle `gui\` — dézippez-le où vous voulez ; le CLI se lance par chemin
complet et l'app graphique via `gui\fluttergo_desktop.exe`.

> L'installateur n'installe **pas** les SDK de développement (Flutter,
> Android, Java). `fluttergo doctor` détecte ce qui manque et vous dit
> exactement quoi installer.

#### Dépannage Windows

| Problème | Solution |
|---|---|
| `fluttergo : commande introuvable` | Ouvrez un **nouveau** terminal (les terminaux déjà ouverts gardent l'ancien PATH). Si le problème persiste, vérifiez `HKCU\Environment\Path` et relancez l'installateur (l'ajout PATH est automatique et idempotent). |
| PATH toujours ignoré | Déconnectez/reconnectez votre session, ou vérifiez `HKCU\Environment\Path` (doit contenir `%LOCALAPPDATA%\Programs\FlutterGo`). |
| `[FAIL] Flutter SDK not found` | Installez le [SDK Flutter](https://docs.flutter.dev/get-started/install/windows) et assurez-vous que `flutter` est dans le PATH. |
| `[FAIL] Android SDK` | Installez Android Studio (ou les command-line tools), puis `flutter config --android-sdk <chemin>` et `ANDROID_HOME`. |
| ADB indisponible / 0 appareil | Câble + « Débogage USB » ; `adb devices` doit lister le téléphone. Vous pouvez pointer un adb précis via `FLUTTERGO_ADB`. |
| SmartScreen bloque l'installateur | L'exécutable n'est pas signé EV : « Informations complémentaires » → « Exécuter quand même ». Vérifiez le SHA256 publié dans `SHA256SUMS.txt` sur le site et sur la page de la release. |

### 3.2 macOS / Linux — depuis les sources

```bash
git clone https://github.com/emstronglezin-cmd/fluttergo.git
cd fluttergo/cli/fluttergo
dart pub get
dart pub global activate --source path .
```

La commande `fluttergo` est alors dans `~/.pub-cache/bin` — ajoutez-le au PATH
(`export PATH="$HOME/.pub-cache/bin:$PATH"` dans `~/.zshrc` ou `~/.bashrc`).

### 3.3 Vérification après installation

```bash
fluttergo --version     # ex. « Flutter Go CLI 0.11.0 »
fluttergo doctor        # diagnostic complet
```

Interprétation de `doctor` :

| Icône | Signification |
|---|---|
| `✓` | Check OK |
| `⚠` | **Avertissement optionnel** — ex. toolchain iOS hors macOS. N'empêche pas l'utilisation Android/Web. |
| `✗` | Échec d'un check **requis** — `doctor` sort avec le code **1** |

`doctor` sort avec le code **0** quand tous les checks requis passent (les
avertissements optionnels ne le font pas échouer). Exemple sain (Windows/Linux
sans Mac) : Flutter ✓, Dart ✓, ADB ✓, Android SDK ✓, Java ✓, Git ✓,
`⚠ iOS toolchain optional…` → **exit 0**.

### 3.4 Désinstallation

- **Windows** : « Paramètres → Applications installées → Flutter Go →
  Désinstaller ». Le désinstalleur retire aussi l'entrée PATH ajoutée.
- **Archive portable** : supprimez `fluttergo.exe`.
- **Depuis les sources** : `dart pub global deactivate fluttergo` puis
  supprimez le clone.
- **Portail Pro** : supprimez la base SQLite (`web/data/fluttergo.sqlite`) et
  le dossier du service.

---

### 3.5 Flutter Go Desktop (application graphique)

Si vous préférez cliquer plutôt que taper, lancez **Flutter Go Desktop**
depuis le Menu Démarrer ou le Bureau (installé par l'installateur 0.10.0+,
pour Windows uniquement). C'est la même chose que le CLI, en boutons :

- **Tableau de bord** — vue d'ensemble (diagnostic, appareils, raccourcis)
- **Diagnostic** — `doctor` visuel : feux vert/orange/rouge + quoi corriger
- **Appareils** — liste adb confirmée (jamais d'appareil inventé)
- **Projet Flutter** — choisir un dossier, valider le projet, `pub get`,
  cibler un appareil, lancer, **Hot Reload / Hot Restart / Arrêter**
  (toujours accessibles pendant l'exécution, aussi depuis la barre du bas)
- **Connexion USB** / **Connexion sans fil** — parcours guidés (Android 11+
  avec code d'appairage, ou TCP/IP 5555)
- **Partage APK** — build + serveur local + **QR code** (IP LAN réelle —
  même réseau Wi-Fi requis ; « sources inconnues » sur le téléphone)
- **Collaboration** — `host` (session d'équipe, IP + port + token) /
  `join` (rejoindre) / `--watch` (push auto de `lib/`)
- **Console** — logs temps réel de toutes les opérations (copier / effacer)
- **Paramètres** — (re)détection du CLI, chemin manuel, version

À savoir :

- La GUI **pilote le CLI installé** (détection : PATH → installation
  standard → réglage manuel dans Paramètres). Elle n'embarque pas un second
  moteur et ne duplique pas le CLI.
- Si `fluttergo` n'est pas trouvé, la GUI le signale explicitement à
  l'écran (aucun état simulé).
- **iOS** : construire/signer une app iOS exige macOS (contrainte Apple).
  Depuis Windows uniquement l'**attach** à une app déjà installée
  (installation initiale depuis un Mac).
- Premier écran si aucun appareil n'est détecté : la liste sera vide —
  c'est normal tant qu'adb ne voit rien.

## 4. Configuration

### 4.1 Variables d'environnement reconnues

| Variable | Rôle | Exemple |
|---|---|---|
| `FLUTTERGO_ADB` | Chemin exact du binaire `adb` (prioritaire) | `C:\Android\sdk\platform-tools\adb.exe` |
| `ANDROID_HOME` | Racine du SDK Android (recherche de `adb`) | `C:\Android\sdk` |
| `ANDROID_SDK_ROOT` | Alternative à `ANDROID_HOME` | `/home/moi/Android/Sdk` |

Chemins par défaut sondés : Windows `%LOCALAPPDATA%\Android\Sdk` et
`C:\Android\sdk` ; macOS `~/Library/Android/sdk` ; Linux `~/Android/Sdk` ;
sinon `adb` est cherché dans le PATH.

### 4.2 Pare-feu

- `fluttergo share` et le mode équipe ouvrent des serveurs HTTP locaux —
  autorisez Dart/fluttergo sur les **réseaux privés** (prompt Windows
  automatique au premier lancement).
- Le mode équipe utilise **TCP 8511** par défaut.

### 4.3 `.env` du portail

`web/.env` n'est **jamais** commité (`.gitignore`). Utilisez
`web/.env.example` comme gabarit.

---

## 5. Utilisation quotidienne

### 5.1 Vérifier son poste

```bash
fluttergo doctor
```

Affiche Flutter, Dart, ADB, Android SDK (plateformes/build-tools/licences),
Java, Git et l'état iOS. Exemple de sortie :

```text
Flutter Go — doctor

✓ Flutter    Flutter 3.35.2 • Dart 3.9.0
✓ Dart       Dart SDK version: 3.9.0
✓ ADB        1.0.41 — 1 device(s) attached
✓ Android SDK C:\Android\sdk — 3 platform(s), 4 build-tools, licenses accepted
✓ Java       openjdk version 17.0.13
✓ Git        git version 2.47.3
⚠ iOS toolchain optional — iPhone build/sign requires macOS + Xcode (not available on windows). Device detection still works: fluttergo devices.

All required checks passed (1 optional warning(s), nothing to fix for your target).
```

### 5.2 Lister les appareils

```bash
fluttergo devices
```

```text
1. Pixel 7 (emulator)  [emulator-5554]  android • android-arm64
2. SM A155F            [R58N1234ABC]    android • android-arm64
3. Chrome              [chrome]         web • chrome
```

Code de sortie : `0` si au moins un appareil est listé, `1` sinon. Un iPhone
branché hors macOS est listé en « detection only ».

### 5.3 Lancer l'app avec Hot Reload automatique

```bash
cd mon_projet_flutter
fluttergo run
```

Déroulement : vérification du projet (`pubspec.yaml` + `lib/` + section
`flutter:`) → détection des appareils → choix interactif si plusieurs
(`1`, `2`, `1,2`, Entrée = tous) → build puis session sur chaque appareil.

Pendant la session :

| Touche | Action |
|---|---|
| *(sauvegarder un `.dart`)* | **Hot Reload automatique** (watcher 800 ms + debounce 600 ms) |
| `r` | Hot Reload sur **tous** les appareils actifs |
| `R` | Hot Restart sur tous |
| `q` | Quitter (arrête proprement toutes les sessions) |

Options :

```bash
fluttergo run --all        # cible tous les appareils utilisables (iOS exclu hors macOS)
fluttergo run <deviceId>   # cible un appareil précis (id affiché par fluttergo devices)
```

**Reconnexion automatique** : si le téléphone est débranché en pleine
session, `run` attend son retour (polling `flutter devices`, jusqu'à
5 minutes) et relance la session tout seul. Délai dépassé → l'appareil est
retiré de la session, les autres continuent.

Multi-appareils : les builds sont lancés **séquentiellement** (évite le
deadlock des verrous Gradle).

### 5.4 Travailler sans câble (Wi-Fi)

```bash
# Première fois (téléphone branché en USB) :
fluttergo wifi            # bascule le téléphone en écoute TCP 5555 et s'y connecte

# Ensuite — débranchez le câble :
fluttergo run

# Android 11+ (aucun câble du tout) — Débogage sans fil :
fluttergo wifi pair <ip>:<port-d-appairage>   # code affiché sur le téléphone
fluttergo wifi connect <ip>                   # ou <ip>:<port>

# Divers :
fluttergo wifi status      # appareils USB/Wi-Fi connus d'adb
fluttergo wifi disconnect  # déconnecte tous les appareils sans fil
```

### 5.5 Installer l'app sur le téléphone par QR code

```bash
cd mon_projet_flutter
fluttergo share
```

1. La CLI compile l'APK debug (`flutter build apk --debug`) — quelques minutes
   la première fois ;
2. Elle affiche un **QR code ASCII** dans le terminal ;
3. Sur le téléphone (même Wi-Fi) : scannez → page de téléchargement →
   installez (acceptez « sources inconnues »).

```bash
fluttergo share --no-build   # réutilise le dernier APK compilé
```

Appuyez sur `q` pour arrêter le partage. Le SDK Android est nécessaire sur
le PC pour compiler ; rien n'est à installer sur le téléphone.

### 5.6 Plusieurs développeurs sur un appareil partagé (mode équipe)

Sur le PC connecté à l'appareil partagé (le **host**) :

```bash
fluttergo host
```

```text
TEAM MODE — share your device with the whole team
Teammates run:
  fluttergo join 192.168.1.5:8511 --token AbCdEf123456AbCd
```

Le serveur d'équipe écoute sur le port **8511** par défaut (repli automatique
sur un port libre si occupé — le port réel est toujours affiché). Un token
aléatoire de 16 caractères protège toutes les routes sauf `/status`.

Sur chaque PC coéquipier (même réseau) :

```bash
fluttergo join 192.168.1.5:8511 --token AbCdEf123456AbCd           # logs live + reload à la demande
fluttergo join 192.168.1.5:8511 --token AbCdEf123456AbCd --watch   # + push auto de lib/ à chaque sauvegarde
```

- `r` / `R` : Hot Reload / Hot Restart de l'appareil partagé ; `q` : quitter.
- `--watch` : chaque membre édite **son propre** `lib/` ; à chaque
  sauvegarde, le fichier est poussé vers l'hôte (`lib/**` uniquement,
  traversée `..` rejetée) et l'app se recharge instantanément.
- Les logs de la session apparaissent en direct (SSE) chez tout le monde.

> Le token est un secret de session : partagez-le par canal privé (chat
> chiffré), jamais dans un commit ni un canal public.

### 5.7 iPhone : un Mac une fois, Windows tous les jours

1. **Sur le Mac (une seule fois par projet)** :

   ```bash
   flutter run -d <iphone>
   ```

   L'app debug signée est installée sur l'iPhone.

2. **De retour sur Windows, tous les jours** :

   ```bash
   cd mon_projet_flutter
   fluttergo attach
   ```

   Flutter Go découvre l'app sur le réseau (mDNS) et s'y connecte — Hot
   Reload instantané depuis Windows, sans rebuild. Cibler un appareil précis :

   ```bash
   fluttergo attach <deviceId>
   ```

Limites honnêtes : toute modification **native** (plugins, permissions)
exige un nouveau build signé → retour ponctuel sur le Mac ; compte Apple
**gratuit** = app valable 7 jours, **payant** (99 $/an) = 365 jours ;
`fluttergo run` (build depuis Windows) reste impossible pour iOS.

### 5.8 Aide et version

```bash
fluttergo help        # idem --help / -h
fluttergo --version   # ex. Flutter Go CLI 0.11.0
```

---

## 6. Portail Flutter Go Pro (`web/`)

Abonnement **1 € / mois**, inscription + connexion + paiement. Les données
de carte ne passent **jamais** par Flutter Go (checkout hébergé SasPay).

### 6.1 Lancer le portail localement

```bash
cd web
npm ci              # ou npm install
cp .env.example .env
npm start           # → http://localhost:8787
```

Mode dev : `npm run dev` (rechargement `--watch`). Sans configuration
SasPay, `/api/billing/checkout` renvoie un lien d'attente (« payment
configuration needed ») — pratique pour tester l'UI.

### 6.2 Endpoints

| Route | Description |
|---|---|
| `GET /api/config` | Métadonnées produit (prix : 100 centimes EUR) |
| `GET /api/health` | Sonde de santé (`{ok:true}`) — pour le healthcheck Render |
| `POST /api/auth/register` | Inscription (email + mot de passe ≥ 8, scrypt, session cookie HttpOnly) |
| `POST /api/auth/login` | Connexion |
| `POST /api/auth/logout` | Déconnexion (supprime la session) |
| `GET /api/me` | Utilisateur courant + statut d'abonnement (session requise) |
| `POST /api/billing/checkout` | Crée le checkout SasPay (prix **imposé côté serveur**) |
| `POST /api/webhooks/saspay` | Webhook SasPay — HMAC-SHA256, **idempotent** (rejeu sans effet) |

Sécurité : mots de passe hachés avec `scrypt` + sel ; sessions stockées en
SHA-256 ; cookie `HttpOnly; SameSite=Lax` (+ `Secure` en production) ;
webhook vérifié par HMAC (comparaison à temps constant) ; rate-limiting non
inclus — placez le service derrière un reverse proxy (Nginx/Caddy/Render).

### 6.3 Configuration SasPay

Le contrat public exact de SasPay.me n'est pas fourni ; deux modes sont
supportés, à finaliser avec SasPay :

```env
# Mode A — checkout hébergé (paramètres de retour ajoutés par le serveur)
SASPAY_CHECKOUT_URL=https://saspay.me/checkout/...

# Mode B — API JSON directe
SASPAY_API_URL=https://api.saspay.me/...
SASPAY_API_KEY=sk_...

# Obligatoire en production :
SASPAY_WEBHOOK_SECRET=whsec_...
```

Le prix est **toujours** 100 centimes EUR côté backend (jamais celui du
client). En production sans `SASPAY_WEBHOOK_SECRET`, les webhooks non signés
sont rejetés (401) ; sans aucune config SasPay, le checkout renvoie **503
`PAYMENT_NOT_CONFIGURED`**.

### 6.4 Déploiement Render (manuel)

Web Service Render lié à `main`, chaque push redéploie :

```text
Type: Web Service     Root Directory: web
Runtime: Node         Build Command: npm ci
Start Command: npm start   Health Check Path: /api/health
```

Production réelle : base persistante obligatoire (disque payant, ou
PostgreSQL externe type Supabase/Neon avec adaptation du `dbPath`), secrets
dans les variables Render (jamais Git), `NODE_ENV=production`,
`PUBLIC_BASE_URL=https://<domaine>`, webhook déclaré chez SasPay →
`https://<domaine>/api/webhooks/saspay`.

> Le plan gratuit Render est une **preview** uniquement : le service peut
> s'endormir et SQLite peut être effacé — n'y encaissez pas de vrais
> abonnements.

---

## 7. Pour les développeurs et mainteneurs

### 7.1 Structure du dépôt

```text
fluttergo/
├── cli/fluttergo/          # La CLI Dart
│   ├── bin/fluttergo.dart  # Entrée → FlutterGoCli
│   ├── lib/src/            # cli, device, environment, reconnect, team, version
│   │   └── commands/       # doctor devices run share wifi host/join attach
│   └── test/               # 47 tests (dart test)
├── web/                    # Portail Flutter Go Pro (Express 5 + better-sqlite3)
│   ├── server.js  public/  test/server.test.js   (13 tests)
├── installer/fluttergo.iss # Installateur Windows (Inno Setup 6)
├── scripts/                # build_cli.sh, build_windows.ps1, package_windows.ps1,
│                           # verify_installation.ps1, distribution_hook.ps1
├── .github/workflows/      # ci.yml (Windows + Linux + portail) · release.yml (tag v*)
└── docs/                   # Ce manuel, étude de faisabilité, distribution & monétisation
```

### 7.2 Construire et tester

```bash
# CLI — Linux/macOS (pipeline complet : clean, pub get, analyze, test, compile, smoke test)
./scripts/build_cli.sh

# CLI — Windows
powershell -ExecutionPolicy Bypass -File scripts\build_windows.ps1
powershell -ExecutionPolicy Bypass -File scripts\package_windows.ps1   # dist\*.exe + zip

# Tests seuls
cd cli/fluttergo && dart analyze && dart test     # 47 tests
cd web && npm ci && npm test                      # 13 tests
```

### 7.3 Règles de versionnement

La version vit dans **trois** endroits, toujours synchrones :
`cli/fluttergo/pubspec.yaml`, `cli/fluttergo/lib/src/version.dart` et le tag
git `vX.Y.Z` (vérifié par le workflow de release). `CHANGELOG.md` suit
Keep-a-Changelog.

### 7.4 Release (mainteneurs)

```bash
git tag v0.11.0 && git push origin v0.11.0
```

Le workflow `release.yml` : vérifie tag ↔ pubspec, rebuild, re-teste,
package (installateur + portable), vérifie l'install silencieuse + la
désinstallation, calcule les SHA256 et publie la GitHub Release. Le hook de
distribution externe ne tourne que si les secrets `DISTRIBUTION_API_KEY` et
`DISTRIBUTION_API_URL` sont définis (sinon il est silencieusement ignoré).

---

## 8. Dépannage

| Symptôme | Cause probable | Solution |
|---|---|---|
| `No pubspec.yaml found` | Pas à la racine d'un projet Flutter | `cd` dans le projet ; Flutter Go exige `pubspec.yaml` + `lib/` |
| « does not look like a Flutter project » | section `flutter:` absente de pubspec | Vérifiez le pubspec (un projet Flutter en contient toujours) |
| `Could not detect devices` | `flutter` hors PATH / démon adb bloqué | `flutter doctor` ; `adb kill-server && adb start-server` |
| Téléphone ignoré en Wi-Fi | Réseaux différents / AP isolation | Même SSID ; désactivez l'AP isolation ; `fluttergo wifi status` |
| Le QR code ne s'affiche pas | Terminal trop étroit | Élargissez le terminal (≥ 60 colonnes) |
| Téléphone ne télécharge pas l'APK | Pare-feu bloque port éphémère | Autorisez Dart sur réseau privé ; `ipconfig`/`ip a` pour l'IP LAN |
| `join` bloqué sur « bad token » | Token expiré/copié partiellement | Redemandez la commande complète affichée par `fluttergo host` |
| `attach` ne découvre rien | App pas lancée / Wi-Fi différent / mDNS bloqué | Lancez l'app sur le téléphone ; même Wi-Fi ; sinon `fluttergo attach <deviceId>` |
| App iPhone expirée (7 j) | Compte Apple gratuit | Re-signez depuis le Mac (`flutter run -d <iphone>`) |
| `adb` introuvable malgré SDK | Mauvais chemin | `FLUTTERGO_ADB=<chemin complet> fluttergo wifi status` |

---

## 9. Foire aux questions

**Est-ce que Flutter Go remplace Flutter SDK ?**
Non. C'est une surcouche qui pilote le daemon officiel — aucune magie,
aucun fork du SDK.

**Fonctionne-t-il sans Android ?**
Oui pour Web (`chrome`/`edge`) et pour le build iOS (via Mac). Le Wi-Fi, le
partage QR et l'émulateur exigent la chaîne Android.

**Windows est-il obligatoire ?**
Non — la CLI est en Dart pur : macOS et Linux sont supportés (la cible
iPhone build exige macOS de toute façon).

**Mes fichiers `lib/` sont-ils envoyés quelque part ?**
Jamais par défaut. Uniquement vers l'hôte d'équipe que **vous** avez lancé,
à votre initiative (`--watch`), et `lib/**` uniquement.

**Flutter Go est-il payant ?**
La CLI est 100 % gratuite et MIT. Le portail Pro (1 €/mois) est un service
optionnel distinct.

**Où sont stockés mes identifiants du portail ?**
SQLite local (`web/data/fluttergo.sqlite`), mots de passe scrypt + sel,
sessions SHA-256. Les données carte ne transitent jamais par Flutter Go.

---

## 10. Annexes

### A. Codes de sortie

| Code | Signification |
|---|---|
| `0` | Succès |
| `1` | Erreur métier (pas d'appareil, build échoué, check requis en échec…) |
| `3` | iOS bloqué (build/sign depuis Windows — voir `run`) |
| `4` | Timeout de reconnexion appareil (5 min) |
| `64` | Usage invalide (commande/sous-commande inconnue) — convention `sysexits.h` |

### B. Fichiers et dossiers importants

| Chemin | Rôle |
|---|---|
| `%LOCALAPPDATA%\Programs\FlutterGo\fluttergo.exe` | Binaire installé (Windows) |
| `dist\FlutterGo-Setup-<v>.exe` / `-Portable-<v>.zip` | Artefacts de release |
| `web/data/fluttergo.sqlite` | Base du portail (hors Git) |
| `web/.env` | Secrets SasPay (hors Git) |
| `cli/fluttergo/build/fluttergo[.exe]` | Binaire compilé localement |

### C. Support & contribution

- Issues / PR : https://github.com/emstronglezin-cmd/fluttergo/issues
- Avant toute PR : `dart analyze` propre + `dart test` vert (+ `npm test` si
  vous touchez `web/`).
- Sécurité : ne commitez jamais de token GitHub, mot de passe ou clé SasPay.
  Un token exposé se révoque immédiatement sur
  https://github.com/settings/tokens
