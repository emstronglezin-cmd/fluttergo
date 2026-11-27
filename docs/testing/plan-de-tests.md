# Plan de tests

**Projet :** Flutter Go Desktop v0.11.0
**Date :** 27 novembre 2026
**Référence :** Phase 5 — Mission de préparation commerciale

---

## Objectif

Vérifier le comportement réel de Flutter Go sur l'ensemble de ses
fonctionnalités avant toute présentation commerciale. Aucun résultat n'est
fabriqué : les tests non exécutables dans l'environnement de préparation
sont marqués **NON TESTÉ**.

## Statuts

| Statut | Définition |
|---|---|
| RÉUSSI | Test exécuté, résultat conforme à l'attendu |
| ÉCHOUÉ | Test exécuté, résultat non conforme |
| À CORRIGER | Test exécuté, résultat partiellement conforme |
| NON TESTÉ | Non exécuté — nécessite du matériel ou une action humaine |
| NON APPLICABLE | Ne s'applique pas à ce produit |

## Environnement de test disponible

- **Sandbox Linux** (compilation, tests unitaires, analyse statique)
- **CI GitHub Actions** (Windows build, tests, packaging, installation silencieuse)
- **Téléphone Android : NON DISPONIBLE** dans l'environnement de préparation
- **Câble USB : NON DISPONIBLE**
- **Réseau Wi-Fi avec téléphone : NON DISPONIBLE**
- **Machine Windows physique : NON DISPONIBLE** (CI Windows uniquement)

## Catégories de tests

### A. Tests d'installation
### B. Tests du diagnostic
### C. Tests USB (nécessite un téléphone Android)
### D. Tests sans fil (nécessite un téléphone Android)
### E. Tests de développement (nécessite un téléphone + projet Flutter)
### F. Tests de partage (nécessite un téléphone + réseau)
### G. Tests de collaboration (nécessite deux machines)
### H. Tests de stabilité (nécessite du matériel)

Chaque test est identifié par un code (A-01, B-01, etc.) et documenté selon :
identifiant, objectif, prérequis, procédure, résultat attendu, résultat obtenu,
preuve, statut.

## Tests automatisés existants

| Suite | Tests | Exécution | Résultat CI v0.11.0 |
|---|---|---|---|
| CLI unitaires | 61 | `dart test` (Linux) | RÉUSSI (CI run 44915819836) |
| GUI widget + responsive | 18 | `flutter test` (Linux) | RÉUSSI (CI run 44915819836) |
| Web portail | 17 | `npm test` (Linux) | RÉUSSI (CI run 44915819836) |
| Installation Windows | 15 assertions | Inno Setup + PowerShell (CI Windows) | RÉUSSI (CI run 44915819836) |
| Analyse statique CLI | — | `dart analyze` | RÉUSSI (No issues) |
| Analyse statique GUI | — | `flutter analyze --no-fatal-infos` | RÉUSSI (29 infos préexistantes) |
