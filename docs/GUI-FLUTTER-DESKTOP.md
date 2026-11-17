# Flutter Go — Interface graphique (spec produit, livrée en **v0.9.0**, renforcée en **v0.10.0**)

> **Statut : LIVRÉE (v0.9.0 → 0.10.0, mise à jour 2026-11-17)** — l'application est dans `gui/`
> (Flutter for Windows), bundlée par l'installateur dans `{app}\gui\`,
> raccourcis Menu Démarrer / Bureau, `--smoke-test` post-install vérifié en CI.
> Le CLI reste utilisable seul ; la GUI l'orchestre, elle ne le remplace pas.
>
> **Validé** : build Linux + X11 (lancement réel, écrans capturés),
> `flutter analyze` (0 erreur/0 warning), 16/16 tests (parseurs JSON +
> widget tests), CI Windows (build Release + smoke test + install silencieuse).
> **NON encore validé sur matériel réel** : cycle run + Hot Reload sur
> téléphone Android, appairage Wi-Fi réel, build + QR + installation de
> l'APK sur téléphone, session Host/Join entre deux machines, attach iOS
> (exige macOS + iPhone). Voir `docs/DUE_DILIGENCE.md` §Tests.

_Cible choisie : application **Flutter for Windows** (même stack que le
écosystème cible). Périmètre : **toutes les commandes du CLI**, en boutons._

## Pourquoi

Le CLI est l'outil parfait pour un dev, pas pour un évaluateur ou un
non-technicien senior. Une GUI « un clic = une action » réduit la friction
d'adoption (et renforce le dossier de vente après lancement).

## Architecture

```
gui/ (app Flutter for Windows)
 ├─ lib/
 │   ├─ services/
 │   │   ├─ cli_locator.dart    # trouve fluttergo.exe (PATH → défaut
 │   │   │                      # {localappdata}\Programs\FlutterGo\fluttergo.exe)
 │   │   ├─ gui_runner.dart     # Process.start, lignes stdout/stderr → Stream<LogLine>
 │   │   └─ session_store.dart  # préférences locales (JSON, pas de secrets)
 │   ├─ viewmodels/             # ChangeNotifier par commande (DoctorVM, RunVM, WifiVM…)
 │   └─ screens/                # un écran par commande (voir ci-dessous)
 └─ test/                       # unit (parsers) + widget (écrans)
```

Décisions clés :

1. **P0 obligatoire — sortie machine dans le CLI** : ajouter `--json` à
   `doctor` et `devices` (et `share --machine` si pertinent). Sans ça l'UI
   parse du texte localisé et casse à chaque libellé. **Ne jamais parser le
   texte FR dans la GUI.**
2. **stdin pipe** : le CLI tolère stdin non-TTY (`StdinException` catchée).
   Commandes interactives (choix d'appareils `1,2`, code pairing à 6 chiffres,
   token `join`) : la GUI écrit `"3\n"` / `"123456\n"` sur stdin. En mode
   pipe, les octets sont quand même traités `r`/`R`/`q` → Hot Reload/Restart/Quit.
3. **fluttergo.exe embarqué** : l'installeur Inno Setup packagera l'app +
   le CLI (offre « tout-en-un ») ; le GUI doit aussi détecter un CLI
   PATH existant en priorité (pas d'embarquer en doublon).
4. **QR code réel** : la GUI régénère le QR bitmap côté app (`qr_flutter`)
   au lieu de consommer le QR ASCII du terminal (nouveau `share --machine`
   qui émet uniquement l'URL/lien).
5. Zéro réseau, zéro télémétrie, secrets jamais stockés (tokens `join`
   saisis à la volée).

## Écrans (mapping commande → UI)

| Écran | Commande adossée | Éléments clés |
|---|---|---|
| Accueil | `doctor` au lancement | Statut global (✓/⚠/✗), "Corriger" qui ouvre les docs/commandes ; bouton Lancer si vert |
| Appareils | `devices` | Tableau (id, nom, plateforme, état), rafraîchir à la demande |
| Run | `run [--all] [<id>]` | Sélecteur multi-appareils, logs live (pane ANSI), barre Hot Reload / Hot Restart / Quitter, statut reconnexion auto |
| Wi-Fi | `wifi` / `wifi pair` / `connect` / `status` / `disconnect` | Wizard 2 voies : « 1 câble (1×) » vs « Android 11+ sans fil (code) », statut, déconnexion |
| Share | `share [--no-build]` | Progression build, QR bitmap grand format + `--no-build`, chemin APK |
| Équipe | `host` / `join` | Création de session (token généré affiché), formulaire ip/port/token, toggle `--watch`, log SSE |
| Attach | `attach [<id>]` | Liste des apps découvertes (mDNS via CLI), connexion en 1 clic |
| Réglages | — | Chemin CLI (auto/manuel), ouvrir le manuel PDF, journal |

## Packaging & distribution

- `scripts/package_windows.ps1` étendu → `FlutterGo-Setup-<v>.exe` contient
  `fluttergo.exe` + `fluttergo-gui.exe` + `fluttergo-gui.exe` deps (runtime
  Windows nécessaires, ~20–30 Mo → passer l'installeur sous ~10 Mo est exclu,
  l'assumer dans le README).
- PATH **toujours** automatique (hérité de v0.8.2) ; entrée Menu Démarrer
  "Flutter Go" ; désinstallation symétrique.
- Pas de signature EV pour l'app non plus (SmartScreen identique au CLI —
  SHA-256 publiés sur le site et la release ; certificat EV recommandé,
  voir DUE_DILIGENCE §Limites).
- CI : job Windows supplémentaire — `flutter build windows`,
  `flutter test --coverage`, smoke `fluttergo-gui.exe --smoke-test`
  (ouvre/ferme, exit 0), artefact upload.

## Tests

- unit : parsers `--json`, ViewModels avec `Process` fake injecté ;
- widget : doctor (états), devices (vide/liste), run (déclenchement + quit) ;
- intégration (CI Windows) : build + smoke ; **pas** sur Linux/macOS —
  la GUI est Windows-only pour le MVP.

## Effort honnête (estimations, jours-homme)

| Bloc | Estim. |
|---|---|
| P0 — `--json` dans le CLI + tests | 0.5–1 j |
| P1 — scaffold app + `cli_locator` + `gui_runner` + doctor/devices | 1–2 j |
| P2 — run (sélection, logs, hotkeys) | 1–2 j |
| P3 — wifi wizard + QR share | 1 j |
| P4 — host/join + attach | 1–1.5 j |
| P5 — packaging Inno Setup + CI smoke | 1 j |
| P6 — polish, a11y, docs, captures vente | 0.5–1 j |
| **Total** | **~6–9 jours** (pas « un week-end ») |

## Risques & décisions ouvertes

- Parsing texte si P0 est escamoté → **P0 non négociable**.
- stdin interactif fragile selon conhost/Windows Terminal → tests réels
  obligatoires sur machines propres.
- Deux binaires à maintenir + installeur plus lourd → alternative plus tard :
  MSIX/Store (hors MVP).
- Le QR `share` ASCII actuel satisfait le terminal ; ne pas le casser —
  l'ajouter en `--machine` plutôt que modifier le rendu par défaut.
- **Vente** : GUI = roadmap uniquement (feuille de route README + ce doc).
  Le `DUE_DILIGENCE.md` liste explicitement cette GUI comme non livrée.

## Jalons

v0.9.0-gui-alpha (interne, CI seulement) → v0.9.0-gui-beta (5 testeurs) →
v0.9.0 public (post-lancement/cession).

## Checklist de réalisation (ordre imposé) — état v0.9.0

- [x] CLI : `--json` sur `doctor` + `devices` (avec tests 56/56 verts)
- [x] `gui/` scaffold Flutter for Windows + localisation du CLI
      (réglage manuel → `FLUTTERGO_CLI` → PATH → installation standard)
- [x] `cli_service` + Vue diagnostic (feux tricolores) + appareils
- [x] Run + logs + Hot Reload/Restart/Arrêt (stdin r/R/q) + barre de session
      globale — **validé en CI/compilation ; cycle complet sur téléphone
      réel à faire**
- [x] Wizard Wi-Fi (Android 11+ pairing / TCP-IP 5555) + Share QR bitmap
- [x] Équipe (Host/Join) + Attach iPhone — page dédiée honnête
- [x] Inno Setup bundle GUI + CI smoke (`--smoke-test`) + install silencieuse
- [x] Manuel + README — **captures d'écran de l'app réelle jointes à la
      remise (Linux/X11) ; captures Windows à refaire sur poste réel**
