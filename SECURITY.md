# Sécurité — Flutter Go

_Dernière vérification : 2026-11-17 · Version concernée : v0.10.0_

Ce document décrit le modèle de sécurité du produit, les contrôles vérifiés
et les limites connues. Il complète `docs/DUE_DILIGENCE.md` pour les
partenaires et acquéreurs.

## Périmètre

| Composant | Rôle | Surface réseau |
|---|---|---|
| CLI Dart (`cli/fluttergo`) | Moteur : detection, run, partage, équipe | HTTP LAN (voir ci-dessous) |
| GUI Windows (`gui/`) | Pilote le CLI, aucun secret propre | aucune directe (CLI) |
| Installateur Inno (`installer/`) | Installation per-user | aucune |
| Portail web (`web/`, auxiliaire) | Abonnement Pro (SasPay) | HTTPS sortant vers SasPay |
| Workflows GitHub Actions | CI/CD, release | API GitHub (secrets CI) |

## Ce qui a été vérifié (2026-11-17)

- **Aucun secret dans le dépôt ni l'historique** : scan de patterns
  (`ghp_`, `AKIA…`, `-----BEGIN`, `xox[baprs]-`, `SASPAY_*` en clair) sur
  l'arbre de travail **et tout l'historique** (`git grep rev-list --all`) —
  seule occurrence : une **référence tronquée** `ghp_…` dans
  `docs/DUE_DILIGENCE.md` (documente la révocation en cours, pas une clé).
- **Arguments de processus** : le CLI et la GUI passent les arguments en
  **listes** aux `Process.start` / `Process.run` — jamais via un shell
  concaténé à partir de saisies utilisateur (pas d'injection shell).
- **Serveur de partage APK** (`fluttergo share`) : bind `anyIPv4:0`
  (port éphémère), ne sert que `/app.apk` et une page d'accueil minimale,
  aucun chemin de fichier utilisateur, arrêt explicite (touche `q`).
  L'URL affichée pointe sur l'**IP LAN réelle** (`192.168.x` / `10.x` /
  `172.16–31.x`) — jamais sur `127.0.0.1`.
- **Serveur d'équipe** (`fluttergo host`) : jeton aléatoire par session
  (`x-token` header ou `?token=`), `/push` restreint aux fichiers `lib/**`
  (`sanitizeLibPath`, anti-traversée), `/status` en lecture seule sans jeton,
  fermeture de toutes les connexions SSE à la fermeture du serveur.
- **Installateur** : installation per-user (`{localappdata}`), PATH
  utilisateur uniquement (HKCU), doublons évités, désinstallation testée en
  CI (fichiers + PATH).
- **Distribution** : le hook de distribution externe (`scripts/
  distribution_hook.ps1`) ne s'active que si `DISTRIBUTION_API_KEY` et
  `DISTRIBUTION_API_URL` sont des secrets GitHub — sinon il sort 0 en
  silence. Aucun secret n'est écrit dans les logs.
- **QR code** : rendu local depuis l'URL LAN réelle (bibliothèque `qr` /
  `qr_flutter`, image générée localement).
- **GUI** : pas d'argument libre utilisateur exécuté ; les actions
  construisent des listes d'arguments CLI depuis des données validées
  (regex IP, longueur code, chemins projets).

## Limites connues (à lire avant déploiement)

1. **HTTP local en clair** pour le partage APK et les sessions d'équipe :
   destinés à un LAN de confiance. Pas de TLS, pas d'auth sur le partage
   APK (téléchargement volontaire pendant une fenêtre de 5–10 minutes).
2. `/status` du serveur d'équipe révèle le **nom du projet** sans jeton.
3. **Installateur non signé** : SmartScreen / antivirus peuvent avertir
   (pas de certificat de signature de code — coût non engagé à ce stade).
4. **Aucun audit externe** à date. Le code est lisible (MIT) : faites
   auditer avant tout déploiement en entreprise.
5. Le **token GitHub du propriétaire** utilisé pour publier les releases a
   transité en clair dans des terminaux/threads de travail : **il doit être
   révoqué** (github.com → Settings → Developer settings → Personal
   access tokens → Revoke). Sa présence dans l'historique Git : aucune.
6. `web/` (portail Pro) : secrets SasPay fournis par l'opérateur
   uniquement ; `.env` jamais commité (voir `web/.env.example`) ; webhook
   refusé sans signature valide ; idempotence par événement.

## Signalement

Ouvrez une issue sur le dépôt (`emstronglezin-cmd/fluttergo/issues`) avec
le préfixe `[security]`, ou contactez le mainteneur via le profil GitHub
du dépôt. Ne publiez pas de secrets ou d'exploits dans une issue ouverte.

## Pour aller plus loin (auto-évaluations)

- `flutter analyze` / `dart analyze` : 0 erreur bloquante en CI.
- `verify_installation.ps1` : 15 contrôles dont désinstallation complète.
- Tests : 61 (CLI) + 16 (GUI) — voir `docs/COMMENT-TESTER.md`.
