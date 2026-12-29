# Cession — stratégie de présentation à un acquéreur

_État au 2026-11-17 · Sauvegarde effectuée avant toute opération : oui_

## Sauvegarde réalisée

- **Bundle Git complet** (historique + tous les tags) :
  `fluttergo-full-2026-11-17.bundle` (263 221 octets), vérifié lisible
  (`git bundle verify`), stocké hors dépôt côté opérateur.
- Restauration complète possible :
  `git clone fluttergo-full-2026-11-17.bundle fluttergo-restaure`
- Les tags `v0.8.1`, `v0.8.2`, `v0.9.0` (et futurs) figent les états publics.

## Option A — conserver l'historique (recommandé)

Rien à faire. L'historique est propre et traçable :

- des commits cohérents, lisibles (`feat(...)`, `fix(...)`, `docs(...)`),
- les tags `vX.Y.Z` marquent chaque livraison,
- `SECURITY.md` et `docs/DUE_DILIGENCE.md` documentent l'état réel.

**Avantages** : traçabilité juridique maximal (antériorité, auteur, dates),
aucune intervention destructrice, les URLs GitHub restent valides.
**Inconvénient** : l'acquéreur voit l'évolution (c'est généralement un
*plus* en matière de propriété intellectuelle).

## Option B — « livraison propre » par branche orpheline (irréversible à distance)

Si l'acquéreur exige un instantané unique :

1. Créer une branche orpheline depuis la racine :
   `git switch --orphan livraison/v1.0.0-recue`
2. Commit unique « Flutter Go v1.0.0 — livraison » avec `git add -A`
   (⚠️ inclure LICENSE, NOTICE, attributions — ne pas masquer la paternité).
3. Tagger `v1.0.0-recue`, pousser **vers une nouvelle branche**, pas sur `main`.
4. Ne jamais supprimer `main` ou réécrire `main` sans **confirmation écrite
   explicite** du cédant **ET** accord de l'acquéreur — un force-push sur
   `main` détruit les références publiques et invalide les liens des releases.
5. Conséquences à signer avant action : perte des SHAs, des PR/issue links de
   GitHub, des URLs de comparaison, des artefacts de release liés aux anciens
   commits (les fichiers binaires restent téléchargeables).

## Ce qui ne doit JAMAIS être retiré

- `LICENSE` (MIT) et mentions d'attribution.
- L'identité du titulaire des droits dans `LICENSE` / `Runner.rc` / README.
- `.gitignore` des secrets et les notices de `SECURITY.md`.
- Les mentions des limites techniques (iOS/macOS, non signé, HTTP LAN).

## Décisions à faire valider par le cédant (humain) avant toute opération

1. Garder A (défaut recommandé) ou passer à B ?
2. Qui est le titulaire légal des droits transférés ?
3. Les artefacts de release (installateurs signés ? zip ?) font-ils partie
   du transfert ou sont-ils reconstruits par l'acquéreur (recommandé) ?
4. Les accès (dépôt, npm/tokens, domaine) sont transférés via les voies
   GitHub standard — jamais en clair dans un e-mail.
