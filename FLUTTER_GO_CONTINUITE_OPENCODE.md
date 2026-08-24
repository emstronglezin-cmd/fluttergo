# Flutter Go — Protocole de continuité OpenCode

## But

Ce fichier garantit qu'une nouvelle instance OpenCode puisse reprendre Flutter Go après une fermeture, un crash ou une interruption.

Deux fichiers sont la mémoire persistante du projet :

```text
FLUTTER_GO_PROMPT_DEVELOPPEMENT.md
FLUTTER_GO_ETAT_PROJET.md
```

Le premier définit **ce qu'il faut construire**.
Le second définit **où en est réellement le projet**.

## Démarrage obligatoire

À chaque nouvelle session :

1. lire `FLUTTER_GO_PROMPT_DEVELOPPEMENT.md` ;
2. lire `FLUTTER_GO_ETAT_PROJET.md` ;
3. inspecter le dépôt ;
4. comparer le code réel avec l'état déclaré ;
5. vérifier les dernières fonctionnalités avec les tests pertinents ;
6. identifier la prochaine tâche non terminée ;
7. reprendre exactement à cet endroit.

Ne pas demander à l'utilisateur de réexpliquer le projet si ces fichiers existent.

## Hiérarchie de vérité

En cas de contradiction :

```text
Code réel du dépôt
       ↓
Tests réellement exécutés
       ↓
FLUTTER_GO_ETAT_PROJET.md
       ↓
FLUTTER_GO_PROMPT_DEVELOPPEMENT.md
```

Le fichier d'état doit être corrigé s'il ne correspond pas au code réel.

## Création du fichier d'état

Si `FLUTTER_GO_ETAT_PROJET.md` n'existe pas, le créer immédiatement avec :

```markdown
# Flutter Go — État du projet

## Dernière mise à jour

- Date :
- Session :
- Phase :
- Statut global :

## Tâche actuelle

### ID
PHASE-X-TASK-Y

### Statut
IN_PROGRESS

### Objectif
...

### Dernière action réalisée
...

### Prochaine action exacte
...

## Progression

### Phase 0 — Préparation
- [ ] ...

### Phase 1 — CLI
- [ ] ...

### Phase 2 — Android
- [ ] ...

### Phase 3 — iOS
- [ ] ...

### Phase 4 — Réseau / Pairing
- [ ] ...

### Phase 5 — Reconnexion
- [ ] ...

### Phase 6 — Optimisation
- [ ] ...

## Tâches terminées

| ID | Tâche | Preuve |
|---|---|---|

## Tâches en cours

| ID | Tâche | Statut | Prochaine action |
|---|---|---|---|

## Tâches bloquées

| ID | Blocage | Cause | Solution envisagée |
|---|---|---|---|

## Tests réalisés

| Date | Test | Plateforme | Résultat | Mesure |
|---|---|---|---|---|

## Fichiers importants modifiés

| Fichier | Modification | Pourquoi |
|---|---|---|

## Décisions techniques

### Décision 1
...

## Problèmes connus

- ...

## Limites actuelles

- ...

## Prochaine session

### Objectif unique
...

### Première action
...

### Commande éventuelle

```bash
...
```

## Journal des dernières actions

### [timestamp]
- Action :
- Résultat :
- Test :
- Prochaine action :
```

## Mise à jour obligatoire

Après toute étape significative :

1. modifier le code ;
2. exécuter les tests ;
3. vérifier le résultat ;
4. mettre à jour `FLUTTER_GO_ETAT_PROJET.md`.

Ne jamais déclarer une fonctionnalité `DONE` sans preuve réelle.

Statuts autorisés :

```text
TODO
IN_PROGRESS
BLOCKED
DONE
```

## Reprise après interruption

Toujours suivre :

```text
READ DEVELOPMENT PROMPT
        ↓
READ PROJECT STATE
        ↓
INSPECT REPOSITORY
        ↓
VERIFY LAST STATE
        ↓
RUN RELEVANT TEST
        ↓
IDENTIFY NEXT TASK
        ↓
CONTINUE
```

Ne pas recommencer depuis zéro.
Ne pas réimplémenter une fonctionnalité déjà terminée.
Ne pas supposer qu'une fonctionnalité fonctionne uniquement parce que le fichier d'état la marque comme terminée.

## État incertain

Si le fichier indique `DONE` mais que le code ne le confirme pas :

1. inspecter le code ;
2. inspecter les tests ;
3. exécuter le test pertinent ;
4. corriger l'état ;
5. continuer.

## Blocage

Pour une tâche bloquée, écrire :

```text
BLOCKED
```

avec :

- cause exacte ;
- erreur exacte ;
- environnement ;
- tentative effectuée ;
- résultat ;
- prochaine solution à tester.

## Git

Si Git est utilisé, après une étape importante :

1. vérifier `git status` ;
2. inspecter les changements ;
3. exécuter les tests ;
4. créer un commit propre lorsque le workflow le permet ;
5. inscrire le commit dans le fichier d'état.

## Priorité

```text
FONCTIONNEMENT RÉEL
    >
TESTS
    >
STABILITÉ
    >
ARCHITECTURE
    >
OPTIMISATION
    >
NOUVELLES FONCTIONNALITÉS
```

Ne pas ajouter de fonctionnalités secondaires tant que la boucle principale est instable.

## Boucle principale

Toujours garder comme objectif :

```text
Windows
   ↓
fluttergo run
   ↓
détection appareil
   ↓
connexion
   ↓
application Flutter
   ↓
modification Dart
   ↓
Hot Reload
   ↓
application mise à jour
```

Cibles : Android et iOS.

Objectifs : modification UI simple < 3 s et reconnexion < 10 s lorsque l'environnement le permet.

## Instruction finale

À chaque démarrage, ce protocole est obligatoire.

Lire :

```text
FLUTTER_GO_PROMPT_DEVELOPPEMENT.md
FLUTTER_GO_ETAT_PROJET.md
```

Puis vérifier le dépôt.

Après le travail, mettre à jour :

```text
FLUTTER_GO_ETAT_PROJET.md
```

Le fichier doit toujours permettre de répondre à :

> Où en sommes-nous exactement ?
> Qu'est-ce qui fonctionne réellement ?
> Qu'est-ce qui reste à faire ?
> Quelle est la toute prochaine action ?
