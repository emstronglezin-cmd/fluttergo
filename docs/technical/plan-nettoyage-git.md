# Plan de nettoyage de l'historique Git

**Projet :** Flutter Go Desktop v0.11.0
**Date :** 27 novembre 2026
**Référence :** Phase 2 — Mission de préparation commerciale
**Statut : PRÉPARATION — EN ATTENTE D'AUTORISATION EXPLICITE**

---

## ⚠️ AVERTISSEMENT

Ce document décrit une opération **destructrice** sur l'historique Git distant.
**Aucune action ne sera exécutée sans votre autorisation explicite.**

La sauvegarde complète (Phase 1) a été réalisée et vérifiée exploitable avant
la préparation de ce plan.

---

## 1. État actuel

### Historique

- **Branche unique :** `main` (45 commits)
- **HEAD :** `1cb1939` — « test(ci): diagnostiquer le verrou éventuel sur
  fluttergo.exe à la désinstallation »
- **Premier commit :** création du dépôt avec l'ancien historique de
  développement
- **Tags :** v0.8.1, v0.8.2, v0.9.0, v0.10.0, v0.11.0

### Problèmes identifiés dans l'historique actuel

1. **Commits de développement et de test** : l'historique contient des commits
   intermédiaires de debug, de test, de corrections itératives
   (ex. « test(ci): diagnostiquer le verrou… », « fix(ci): vérification de
   désinstallation déterministe »).
2. **Email personnel dans les métadonnées** : `emstronglezin@gmail.com` apparaît
   comme auteur de certains commits.
3. **Commits avec messages internes** : références à des outils de
   développement spécifiques, processus internes.
4. **Anciennes versions intermédiaires** : les versions v0.8.1 à v0.10.0
   incluent des itérations de branding (Comet Link remplacé par Link Go),
   des corrections de lint, des ajustements de CI.

### Branches et tags à remplacer

| Référence | SHA actuel | Action proposée |
|---|---|---|
| `main` | `1cb1939` | Remplacée par nouveau commit initial propre |
| `v0.8.1` | `bee6792` | **Supprimé** (version obsolète, non commerciale) |
| `v0.8.2` | `b6d1f42` | **Supprimé** (version obsolète) |
| `v0.9.0` | `56d7a89` | **Supprimé** (version obsolète) |
| `v0.10.0` | `9cb5936` | **Supprimé** (version obsolète) |
| `v0.11.0` | `1cb1939` | **Recréé** sur le nouveau commit propre |

---

## 2. Procédure proposée

### Étape 1 : Sauvegarde (DÉJÀ RÉALISÉE ✓)

- Bundle Git complet : `/home/user/fluttergo-backups/fluttergo-full-2026-11-27-v0.11.0/fluttergo-complete.bundle`
- Archive working tree : 144 fichiers vérifiés identiques
- Métadonnées : logs, tags, branches, remotes, inventaire releases
- Vérification : clone de test réussi (45 commits, 5 tags récupérés)

### Étape 2 : Création d'une nouvelle racine Git

```bash
# Nouveau dépôt orphelin (pas de parent)
git checkout --orphan clean-main
git add -A
git commit -m "Flutter Go Desktop v0.11.0 — version commerciale

Application desktop Windows pour le développement Flutter :
CLI, interface graphique 10 écrans, détection USB/sans fil,
diagnostic, partage APK, collaboration Host/Join.

Licence: MIT
Version: 0.11.0"
```

### Étape 3 : Nettoyage des métadonnées d'auteur

```bash
# Configurer un auteur neutre pour le commit initial
git -c user.name="Flutter Go" \
    -c user.email="fluttergo@users.noreply.github.com" \
    commit --amend --reset-author --no-edit
```

### Étape 4 : Remplacement de main

```bash
git branch -D main          # supprime l'ancienne branche main locale
git branch -m clean-main main  # renomme clean-main en main
```

### Étape 5 : Recréation du tag v0.11.0

```bash
git tag -d v0.8.1 v0.8.2 v0.9.0 v0.10.0 v0.11.0  # supprime anciens tags locaux
git tag -a v0.11.0 -m "Flutter Go Desktop v0.11.0 — version commerciale"
```

### Étape 6 : Force-push vers le distant

```bash
git push origin main --force
git push origin --tags --force
git push origin :refs/tags/v0.8.1  # supprime tags obsolètes du distant
git push origin :refs/tags/v0.8.2
git push origin :refs/tags/v0.9.0
git push origin :refs/tags/v0.10.0
```

### Étape 7 : Vérification sur clone indépendant

```bash
git clone https://github.com/emstronglezin-cmd/fluttergo.git verify-clean
cd verify-clean
git log --oneline          # 1 commit propre
git tag -l                 # 1 tag: v0.11.0
git log --format='%an <%ae>' | sort -u  # auteur neutre uniquement
```

---

## 3. Conséquences de l'opération

### Ce qui change

| Élément | Avant | Après |
|---|---|---|
| Nombre de commits sur main | 45 | 1 |
| Tags | 5 (v0.8.1 → v0.11.0) | 1 (v0.11.0) |
| Email personnel dans l'historique | Présent | Absent |
| Commits de debug/test | Présents | Absents |
| Releases GitHub | 5 | ** inchangées** (les releases existent indépendamment des tags) |

### Ce qui est préservé

- **Sauvegarde complète** : le bundle Git avec l'historique complet reste
  disponible dans `/home/user/fluttergo-backups/`.
- **Releases GitHub** : les 5 releases publiées (avec leurs assets) ne sont
  **pas supprimées** par un force-push. Elles restent accessibles via
  l'interface GitHub.
- **Code source** : le contenu du commit propre est identique au HEAD actuel
  (v0.11.0). Aucun fichier n'est modifié.
- **Licences et attributions** : fichier `LICENSE` et toutes les attributions
  sont conservés.

### Ce qui est irréversible

- **Les anciens commits** ne seront plus accessibles via `git clone`.
  Ils restent dans la sauvegarde locale (bundle) mais plus sur GitHub.
- **Les anciens tags** (v0.8.1 à v0.10.0) seront supprimés du distant.
  Les releases correspondantes resteront sur GitHub mais sans tag pointant
  dessus.
- **Les contributeurs** qui ont un clone local auront un historique divergent
  — ils devront re-cloner.

### Risques

1. **Perte de l'historique de développement** : mitigé par la sauvegarde.
2. **Release orphelines** : les releases v0.8.1 à v0.10.0 n'auront plus de tag.
   Solution : soit les supprimer de GitHub (action manuelle), soit les
   laisser comme archive.
3. **Fork divergents** : s'il existe des forks, ils divergeront. (Aucun fork
   connu actuellement.)

---

## 4. Documents à conserver séparément (dossier privé)

Les éléments suivants doivent être conservés dans la sauvegarde privée et
**non** dans le dépôt commercial :

- `fluttergo-full-2026-11-27-v0.11.0/fluttergo-complete.bundle` (historique complet)
- `fluttergo-full-2026-11-27-v0.11.0/git-meta/` (logs, tags, branches)
- Token GitHub (à révoquer — circulation en clair)

---

## 5. Décision attendue

**Options :**

| Option | Description |
|---|---|
| **A. Nettoyage complet** | Exécuter la procédure ci-dessus (1 commit, 1 tag v0.11.0, tags obsolètes supprimés) |
| **B. Nettoyage partiel** | Nouveau commit propre mais conserver les anciens tags (historique de versions préservé sur GitHub) |
| **C. Pas de nettoyage** | Conserver l'historique tel quel (45 commits, 5 tags) |

**Recommandation : Option A** pour une présentation commerciale propre.
L'Option B est un compromis acceptable si vous souhaitez préserver la traçabilité
des versions publiées.

**Pour exécuter cette procédure, répondez explicitement : « Autorise
l'option [A/B/C] ».** Aucune action ne sera prise avant.
