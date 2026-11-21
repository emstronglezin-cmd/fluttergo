# Flutter Go — Dossier de due diligence (cession / acquisition)

_Dernière mise à jour : 2026-11-21 · Version évaluée : v0.11.0_
_Document interne — destiné aux parties en négociation (repreneur, investisseur), sous NDA le cas échéant._

> **Règle absolue de ce document : aucune valeur n'est inventée.** Toutes les
> métriques commerciales sont marquées **« À renseigner par le propriétaire »**.
> Celui-ci certifie l'exactitude des chiffres qu'il complète avant remise à
> un tiers.

## 1. Résumé exécutif

**Flutter Go** est une CLI Dart open source (MIT) destinée aux développeurs
Flutter : Hot Reload automatique sur un ou plusieurs appareils, sans fil,
distribution par QR code, travail d'équipe sur appareil partagé, Hot Reload
iOS depuis Windows après installation initiale depuis macOS. Distribution
Windows par installateur (Inno Setup) + zip portable ; canal public via site
GitHub Pages ; Release GitHub privée (dépôt principal privé).

- **Stade** : produit 0.10.0, **pré-lancement** (site public et canal
  d'installation publics montés le 2026-11-09 ; aucune base d'utilisateurs
  publique revendiquée).
- **Licence** : MIT (voir `LICENSE`).
- **Propriétaire actuel** : `emstronglezin-cmd` (GitHub).
- **Revenus actuels** : À renseigner par le propriétaire.
- **Demande / fourchette de prix** : À renseigner par le propriétaire.

## 2. Actifs du périmètre de cession

| Actif | Description | État |
|---|---|---|
| Code source CLI (`cli/fluttergo`) | Dart pur ; commands `doctor/devices/run/wifi/share/host/join/attach/…` | ✅ 61/61 tests verts, `dart analyze` sans issue |
| Application Desktop (`gui/`, Flutter for Windows) | GUI 10 écrans pilotant le CLI ; bundlée par l'installateur | ✅ compilée (CI Windows) ; 46/46 tests dont rendu des 10 écrans à 3 largeurs ; **non testée sur poste utilisateur réel** |
| Installateur Windows (`installer/fluttergo.iss`) | Inno Setup ; installation par utilisateur, opt-in PATH, désinstallation propre | ✅ vérifié en CI (install silencieuse + désinstallation) |
| Pipeline CI/CD (`.github/workflows`) | `ci.yml` (Windows + Linux + GUI), `release.yml` (tag `v*` → Release + SHA256) | ✅ vert sur `main` |
| Portail Pro (`web/`) | Node/Express + SQLite ; inscription, session, offre Pro **1,00 €/mois**, webhook HMAC idempotent, démo ou prod (SasPay) | ✅ 17/17 tests ; contrat SasPay **à confirmer** |
| Manuel FR (`docs/MANUEL.md`, PDF livré) | Installation + usage + dépannage | ✅ à jour 0.10.0 |
| Site public (`fluttergo-site`, repo séparé) | Landing + installateur + SHA256 + manuel | ✅ GitHub Pages |
| Documentation projet (`docs/`) | étude de faisabilité, distribution/monétisation, ce dossier | ✅ |
| Secrets | **Aucun dans le dépôt** (vérifié). `.env.example` documente les clés | ✅ |

Actifs **hors périmètre** sauf accord explicite : comptes SasPay, domaine
éventuel, identité GitHub `emstronglezin-cmd` (transfert séparé), marques.

## 3. Qualité technique vérifiée (constat, pas promesse)

- **Tests** : CLI `dart test` → **61/61** ; GUI `flutter test` → **46/46**
  (parseurs JSON + widget tests) ; portal web `node --test` → **17/17** ;
  `npm audit` → **0 vulnérabilité**.
- **CI** : build Windows + packaging Inno Setup + vérification silencieuse
  install/`doctor`/PATH/désinstallation + job Linux + job portail —
  **sur `main` au 2026-11-09 (+ job GUI analyze/test).
- **Audit de secrets/chemins personnels** : aucun secret ni IP de production
  en dur ; IPs du mode Wi-Fi = détection dynamique ; chemins machine retirés.
- **Bugs réels corrigés** (0.8.1–0.8.2) : iOS toolchain optionnel hors macOS ;
  détection `adb` cross-plateforme ; port équipe harmonisé (8511 + repli
  aléatoire annoncé) ; `verify_installation.ps1` sous Windows PowerShell 5.1 ;
  validateur de webhook (401 au lieu de 500) ; **SSE du mode équipe lisible**
  (`bufferOutput = false` + `flush()` — les abonnés ne recevaient rien) ;
  baseline du watcher `--watch` (au démarrage, pas au premier scan).
- **Dépendances** : `dart pub` résolues ; `better-sqlite3` verrouille Node 22.

## 4. Limites connues (transparence)

1. **Build/signature iOS = macOS obligatoire** (contrainte Apple). La CLI
   pilote le quotidien depuis Windows uniquement après une install initiale
   depuis un Mac.
2. **Binaire non signé EV** : SmartScreen peut afficher un avertissement ;
   SHA256 publié à chaque release/site.
3. **Bride Apple du compte gratuit** : app expirant à 7 jours ; compte
   payant requis pour la durée.
4. **SasPay** : grille tarifaire/contrat et nom exact des événements webhook
   à aligner avant facturation réelle ; en production le portail refuse le
   checkout tant que les secrets SasPay ne sont pas définis (503 honnête).
5. **Aucune base installée publique connue** : pas de télémétrie collectée
   (choix de confidentialité) → mesures de téléchargements uniquement via
   compteurs GitHub (quand actifs) ou server logs du site.
6. **pub.dev** : `publish_to: none` — publication non planifiée à ce jour.
7. **Flutter Go Desktop (GUI) livré en v0.9.0, renforcé en v0.10.0 — PAS encore validé en
   conditions réelles** : compilée en CI Windows + lancée sous X11 (Linux),
   écrans capturés, mais **non exécutée sur un poste Windows utilisateur
   réel** (installateur, Menu Démarrer, rendu DPI) **ni avec un vrai
   téléphone** (cycle run + Hot Reload, appairage Wi-Fi, build + QR +
   installation APK, Host/Join) **ni sur iPhone** (attach). Valoriser la
   GUI uniquement sur ce qui est constaté : code + compilation + tests,
   pas un usage terrain. Détails : `docs/GUI-FLUTTER-DESKTOP.md`.

## 5. Métriques commerciales (à renseigner)

- Utilisateurs actifs / téléchargements : **À renseigner par le propriétaire**
- Revenu mensuel (portail Pro) : **À renseigner par le propriétaire**
- Dépenses (certificat EV, hébergement, Apple Developer) : **À renseigner par le propriétaire**
- Dettes / litiges en cours liés au projet : **À renseigner par le propriétaire**
- Traction marketing (stars, forks, trafic site) : **À renseigner par le propriétaire** (source : insights du repo, statistiques Pages le cas échéant)

## 6. Sécurité

- Aucun secret dans l'historique git (vérifié ; GitHub Actions secrets hors dépôt).
- **Action venant d'être faite côté propriétaire** : un token GitHub `ghp_…`
  a été utilisé en clair dans une session assistée (2026-11) — sa **révocation
  et rotation sont impératives** avant toute cession (voir
  https://github.com/settings/tokens).
- Distribution publique = binaires publics + sources privées : le repreneur
  reçoit les sources sous NDA ; la licence MIT autorise la redistribution.
- Portail : mots de passe hashés (bcrypt via `bcryptjs`), sessions serveur,
  webhook HMAC `timingSafeEqual` avec garde de longueur, idempotence du rejeu.

## 7. Propriété intellectuelle — points d'attention

- **Marque / nom** : « Flutter » est une marque de Google LLC (Flutter SDK).
  Le nom **« Flutter Go »** peut créer un risque de confusion ou de dépendance
  à l'écosystème ; renommer ou obtenir un avis avant mise en avant large est
  **recommandé**. À valider en conseil.
- **Dépendances** : licences de l'arborescence à inventorier avant signature
  (`dart pub deps`, `npm ls`) — toutes MIT/BSD/Apache-2.0 constatées à ce jour
  (inventaire écrit à joindre par l'acheteur en due diligence).
- **Code de tiers** : aucun snippet sous licence virale (GPL) copié à dessein ;
  l'acheteur fera son inventaire.

## 8. Transfert (procédure cible)

1. Acter la périmètre au contrat (ce dépôt + `fluttergo-site` + Releases +
   documentation + option sur portail).
2. Transfert GitHub du dépôt vers l'organisation de l'acquéreur
  (Settings → Transfer ownership) ; idem pour `fluttergo-site`.
3. Rotation de tous les secrets : token(s) GitHub, SasPay (API key, webhook
   secret), sessions du portail, clé de signature éventuelle.
4. Dépôt du nouveau tag `vX.Y.Z` post-transfert pour valider le pipeline de
   release chez l'acquéreur.
5. Transfert du certificat EV (le cas échéant) ou commande d'un nouveau.
6. Reversement des accès : admin repo, secrets Actions, Pages.

## 9. Checklist anti-surprises avant signature

- [ ] Chiffres commerciaux du §5 complétés et justifiés
- [ ] Token GitHub ayant transité en clair révoqué (confirmation écrite)
- [ ] Renommage ou avis de marque sur « Flutter Go » décidé
- [ ] Certificat EV commandé ou absence assumée (s'engager par écrit)
- [ ] Contrat SasPay en bonne et due forme (ou arrêt du portail Pro)
- [ ] Inventaire de licences des dépendances signé
- [ ] Release privée accessible au repreneur + test de restauration du build
- [ ] `CHANGELOG.md` remis (historique honnête des défauts corrigés)

---
_Flutter Go est distribué sous MIT ; rien dans ce document ne restreint les
droits de la licence. Ce dossier engage la bonne foi technique, pas l'avenir
commercial._
