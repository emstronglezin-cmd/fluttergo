# Guide de démonstration

**Projet :** Flutter Go Desktop v0.11.0
**Date :** 27 novembre 2026
**Référence :** Phase 8 — Mission de préparation commerciale

---

## Format recommandé

- **Durée totale :** 15 minutes (10 min démo + 5 min Q&A)
- **Support :** écran partagé (Zoom/Meet) ou vidéo préenregistrée
- **Préparation :** environnement propre, téléphone connecté

## Pré-requis de la démo

1. Windows 10/11 avec Flutter Go v0.11.0 installé
2. Flutter SDK installé et fonctionnel
3. ADB installé (Android Platform Tools)
4. Un téléphone Android connecté en USB (débogage activé)
5. Un projet Flutter de test (ex. compteur par défaut)

## Script de démonstration (10 minutes)

### 1. Introduction (1 min)
> « Flutter Go Desktop unifie tous les flux de développement Flutter dans
> une interface graphique Windows. Voici ce que ça donne en pratique. »

### 2. Diagnostic (1 min)
- Lancer Flutter Go Desktop
- Ouvrir l'écran Diagnostic
- Cliquer « Lancer le diagnostic »
- Montrer les contrôles : Flutter ✓, ADB ✓, Java ✓
- Souligner : chaque échec affiche la cause et la correction

### 3. Appareils (1 min)
- Ouvrir l'écran Appareils
- Montrer le téléphone détecté : nom, plateforme, état « Autorisé »
- Souligner : jamais de faux « connecté » — l'état est réel

### 4. Connexion USB (1 min)
- Ouvrir Connexion USB
- Montrer le parcours guidé : brancher → autoriser → vérifier
- Le téléphone est déjà connecté → statut « Connecté »

### 5. Connexion sans fil (1 min)
- Ouvrir Connexion sans fil
- Montrer la distinction port d'appairage ≠ 5555
- Expliquer : « C'est la confusion n°1 dans la communauté Flutter »

### 6. Projet + Hot Reload (2 min)
- Ouvrir Projet Flutter
- Sélectionner le dossier du projet de test
- Lancer `flutter run`
- Modifier un texte dans `lib/main.dart`
- Déclencher Hot Reload depuis l'interface
- Montrer le téléphone qui se met à jour

### 7. Partage APK (1 min)
- Ouvrir Partage APK
- Lancer la génération + serveur
- Montrer le QR code affiché
- (Si possible) scanner avec un autre téléphone → téléchargement

### 8. Collaboration (1 min)
- Ouvrir Collaboration
- Démarrer un Host
- Montrer le token et l'URL affichés
- Expliquer : un teammate peut rejoindre avec `fluttergo join`

### 9. Console + Paramètres (1 min)
- Console : montrer le filtre et les logs live
- Paramètres : montrer la détection automatique du CLI

## Points clés à souligner

| Point | Argument |
|---|---|
| Fiabilité | « Les états sont réels, jamais simulés » |
| Débutant-friendly | « Chaque étape est guidée et expliquée en français » |
| Collaboration | « Pas besoin d'outil tiers pour travailler à plusieurs » |
| Identité | « Marque propriétaire, pas un wrapper de Flutter » |
| Maturité | « 111 tests automatisés, installateur professionnel » |

## Questions fréquentes anticipées

| Question | Réponse |
|---|---|
| « macOS ? » | « Pas encore. Flutter supporte macOS, le portage est possible. » |
| « Extension VS Code ? » | « Pas actuellement. Le CLI peut être utilisé depuis VS Code. » |
| « Combien d'utilisateurs ? » | « Produit en v0.11.0, pré-commercialisation. Pas de métriques d'usage. » |
| « Quel modèle économique ? » | « À discuter : licence, intégration, ou acquisition. » |
| « Tests sur matériel réel ? » | « 111 tests automatisés. Tests matériels en cours (décembre 2026). » |
| « Quelle licence ? » | « MIT pour le code source. Dépendances sous licences permissives. » |

## Après la démonstration

1. Envoyer le dossier technique (`docs/technical/dossier-technique.md`)
2. Envoyer le dossier de cession (`docs/commercial/dossier-cession.md`)
3. Proposer un appel technique approfondi (30 min)
4. Compte-rendu dans les 48 h
