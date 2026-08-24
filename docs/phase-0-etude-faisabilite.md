# Flutter Go — Phase 0 : Étude de faisabilité technique

Document d'étude • Août 2026 • Version 1.0

---

## 1. Résumé exécutif

L'idée « Expo Go pour Flutter » se heurte à une différence fondamentale entre React Native
et Flutter :

> **React Native exécute du JavaScript (langage interprété), ce qu'Apple autorise.
> Flutter compile le Dart en code natif (AOT en release, JIT en debug), ce qu'Apple
> interdit de télécharger dynamiquement sur un appareil grand public.**

**Conclusion principale : une application hôte unique distribuée sur l'App Store, capable
d'exécuter n'importe quel projet Flutter comme Expo Go, est techniquement impossible dans
le cadre App Store. En revanche, l'expérience visée est tout à fait réalisable dans un
cadre de développement (signature développeur), et la boucle MVP
« PC ↔ réseau local ↔ iPhone ↔ affichage » est atteignable rapidement en réutilisant
l'outillage officiel du Flutter Tool.**

Verdict : **le projet mérite un prototype expérimental**, avec l'architecture décrite en
section 6.

---

## 2. Comment fonctionne le hot reload Flutter (analyse du Flutter Tool)

L'analyse du code source officiel (`packages/flutter_tools/lib/src/run_hot.dart`) confirme
le mécanisme suivant.

### 2.1 Cycle complet du hot reload (`HotRunner.restart`)

1. **Invalidation des fichiers** — `ProjectFileInvalidator.findInvalidated()` compare les
   fichiers Dart modifiés depuis la dernière compilation (file watcher + timestamps).
2. **Recompilation incrémentale** — le `frontend_server` (compilateur CFE de Dart) produit
   des **fichiers kernel incrémentaux** (`.dill`), pas une recompilation complète.
3. **Synchronisation DevFS** — les `.dill` sont envoyés vers un système de fichiers
   virtuel (**DevFS**) exposé par la VM Dart embarquée dans l'app, via le **VM Service**
   (protocole JSON-RPC over WebSocket/HTTP).
4. **RPC `reloadSources`** — la VM applique les patchs kernel : remplacement des corps de
   fonctions, ajout de champs/méthodes. Les objets existants **conservent leur état**
   (c'est ça qui distingue reload de restart).
5. **Reassemble** — `flutter_tools` appelle `reassemble()` sur chaque bibliothèque ;
   le framework Flutter reconstruit l'arbre de widgets (`markNeedsBuild` global).

### 2.2 Hot restart (chemin de secours)

- Nouveau `.dill` complet uploadé sous un nom alterné (`main.dart.dill` /
  `main.dart.swap.dill`, car l'ancien est memory-mappé par l'embedder) ;
- les isolates sont tués et relancés via `runInView()` ; **tout l'état est perdu** ;
- les breakpoints sont retirés et les isolates repris avant redémarrage.

### 2.3 Points clés exploitables par Flutter Go

| Élément | Réutilisable ? |
|---|---|
| RPC VM Service `reloadSources` / hot restart | ✅ Protocole public et documenté |
| Mode **attach** (`flutter attach`, `HotRunner.attach`) | ✅ Se connecte à une app déjà lancée via URI VM Service |
| Daemon mode (`flutter run --machine`) | ✅ Interface JSON pilotable par un CLI tiers |
| Compilation frontend_server | ✅ Invocable, mais complexe à piloter hors flutter_tools |
| DevFS | ⚠️ Interne au tool ; accessible via le protocole mais non documenté publiquement |

### 2.4 Limites connues du hot reload (à documenter côté utilisateur)

- Modifications de `main()` ou de variables globales initialisées → nécessitent hot restart ;
- changements de structure profonde (enums, generics) → reload parfois refusé
  (« reload barred », code `kIsolateReloadBarred`) ;
- plugins natifs, assets nouveaux, modifications iOS native → rebuild natif obligatoire.

---

## 3. Contraintes iOS

### 3.1 Guideline App Store 2.5.2 (vérifiée, texte officiel)

> *« Apps should be self-contained in their bundles […] nor may they download, install,
> or execute code which introduces or changes features or functionality of the app […].
> Educational apps designed to teach, develop, or allow students to test executable code
> may, in limited circumstances, download code provided that such code is not used for
> other purposes. Such apps must make the source code provided by the app completely
> viewable and editable by the user. »*

Conséquences :
1. **Interdit en distribution App Store** : charger des kernels Dart téléchargés depuis un PC.
2. L'exception « éducation » existe mais est étroite, risquée et exige que le code source
   soit visible/éditable dans l'app — pas notre cas d'usage principal.
3. Expo Go échappe au problème car JS est interprété ; **Flutter ne peut pas en dire autant**.

### 3.2 JIT et signatures

- Le debug Flutter sur iOS utilise le **JIT**, possible uniquement sur des builds signés en
  **development provisioning** (entitlements `get-task-allow` / dynamic-codesigning).
- La release Flutter sur iOS est **AOT** : aucun rechargement de code possible après coup.
- Distribution développeur :
  - compte gratuit Apple : installation valable **7 jours**, max 3 apps ;
  - compte payant (99 $/an) : Ad Hoc **365 jours**, jusqu'à 100 appareils ;
  - TestFlight : possible mais cycle de review à chaque build — inadapté.

### 3.3 Implication directe

Une « Flutter Go iOS » installée **une fois** puis recevant les projets du PC est possible
uniquement si :
- elle est signée en développement (pas d'App Store) ;
- le runtime Dart tourne en mode JIT/debug avec les entitlements adéquats.

C'est un outil **pour développeurs, jamais destiné à l'App Store** — cohérent avec la
feuille de route (§11).

---

## 4. Architectures possibles — comparaison

### Option A — Orchestrateur du Flutter Tool officiel (recommandée pour le MVP)

Le CLI ne réinvente rien : il lance `flutter run --machine -d <iphone>` (daemon protocol
JSON) ou s'attache via `flutter attach`, surveille les fichiers, et transmet les commandes
hot reload/restart.

- ✅ Hot reload réel, état préservé, latence identique à celle de VS Code.
- ✅ Fonctionne dès aujourd'hui, y compris en Wi-Fi (mDNS + VM Service distant).
- ❌ Nécessite une installation initiale de l'app du projet sur l'iPhone (une fois par
  projet, pas à chaque modification) — c'est précisément le gain visé.
- ❌ Moins « magique » qu'Expo Go (pas d'app hôte unique au départ).

### Option B — Application hôte unique + injection kernel via VM Service

Une app « Flutter Go iOS » unique (engine Flutter embarqué en mode debug) se connecte au
serveur du CLI et reçoit les `.dill` incrémentaux ; le CLI joue le rôle de flutter_tools
(compilation + DevFS + `reloadSources`).

- ✅ Expérience proche d'Expo Go : une seule installation, tous les projets.
- ✅ Faisable techniquement en distribution développeur (JIT autorisé).
- ❌ Très coûteux : réimplémenter une partie de flutter_tools (DevFS, frontend_server),
  gérer les versions du moteur Flutter, les plugins natifs impossibles, etc.
- ❌ Jamais distribuable via l'App Store (§3.1).
- 🎯 Cible de long terme, **pas** le point de départ.

### Option C — Hybride progressive (recommandation finale)

Phase 1-4 = Option A (boucle validée vite, risque faible), puis évolution vers l'Option B
une fois la boucle maîtrisée. Le protocole de communication CLI↔iPhone est conçu dès le
début pour supporter les deux modes (messages : `hello`, `reload`, `restart`, `log`,
`error`, `status`).

### Options écartées

| Option | Raison de l'écartement |
|---|---|
| Interpréteur Dart embarqué (type « Dart interpreter ») | N'existe pas de manière maintenue ; performances et compatibilité nulles avec l'écosystème |
| Streaming d'un rendu Flutter Web vers un WebView | Fidélité insuffisante (pas le vrai moteur Impeller/Skia), latence réseau |
| Code push AOT type Shorebird | Conçu pour la prod, nécessite intégration par app, pas adapté au dev itératif |

---

## 5. Limites à documenter dès maintenant (transparents pour l'utilisateur)

1. **Plugins natifs** : tout package avec du Swift/Obj-C/C++ doit être compilé dans le
   binaire installé → incompatible avec l'app hôte unique (Option B) ; OK en Option A.
2. **Assets nouveaux** : gérés par DevFS en Option A ; plus complexes en Option B.
3. **Permissions iOS** (camera, localisation…) : doivent être déclarées avant installation.
4. **Versions de Flutter** : le protocole VM Service évolue ; verrouiller une plage testée.
5. **Plateformes cibles** : iOS d'abord ; Android serait nettement plus simple (sideload
   trivial, JIT moins contraint) — bon second jalon.

---

## 6. Décision et plan de validation

**Décision : prototype expérimental selon l'Option C, démarrant par l'Option A.**

Critères de validation de la boucle MVP (à mesurer en Phase 1-2) :

| Critère | Seuil de réussite |
|---|---|
| Connexion iPhone ↔ CLI sur réseau local | Automatique (mDNS) ou QR code, < 30 s |
| Premier affichage d'un projet démo sur l'iPhone | Sans rebuild manuel après installation initiale |
| Modification simple (texte d'un widget) visible sur l'iPhone | < 3 s bout en bout |
| État conservé lors du reload | Oui (compteur/timer non réinitialisé) |
| Reprise après perte Wi-Fi | Reconnexion automatique < 10 s |

Risques principaux et mitigations :

| Risque | Impact | Mitigation |
|---|---|---|
| Signature/provisioning iOS pénible | Moyen | Script CLI de vérification + docs ; viser compte payant pour la durée |
| Instabilité Wi-Fi / isolation AP | Moyen | Reconnexion auto, fallback USB au début |
| Dérive des versions VM Service | Faible au début | Support explicite d'une version Flutter à la fois |
| Complexité future de l'Option B | Élevé | Ne l'attaquer qu'après validation complète de l'Option A |

---

## 7. Prochaine étape

Construire **uniquement** la boucle : `fluttergo run` (CLI Dart minimal, daemon mode) →
réseau local (WebSocket + token d'appairage) → app compagnon iPhone affichant logs et
état → premier écran du projet démo → hot reload mesuré.

Rien d'autre tant que cette boucle n'est pas fiable.
