# Flutter Go — Distribution & Monétisation

## Mise en œuvre actuelle

Le pipeline Windows est maintenant activé dans `.github/workflows/ci.yml` et
`.github/workflows/release.yml`. Le dépôt contient aussi un portail externe
dans `web/` : inscription, session serveur, offre Flutter Go Pro à **1 EUR par
mois**, redirection vers le checkout SasPay et webhook idempotent. Le montant
est imposé par le backend en centimes et aucune donnée bancaire n'est stockée.

Le contrat marchand SasPay doit encore être confirmé avant production. Le
portail accepte soit un checkout hébergé (`SASPAY_CHECKOUT_URL`), soit une API
de création de checkout (`SASPAY_API_URL` + `SASPAY_API_KEY`). La signature et
le nom exact des événements webhook doivent être alignés avec la documentation
SasPay, puis `SASPAY_WEBHOOK_SECRET` doit être défini en production.

> Révisé le 2026-11-21 pour la version 0.11.0 : CLI et application Desktop
> livrés, installateur Windows vérifié en CI, portail d'abonnement encore
> dépendant de la confirmation du contrat marchand SasPay.

---

## Partie 1 — Distribution

### 1.1 Canaux de distribution (par ordre de priorité)

| # | Canal | Cible | Effort | Statut |
|---|---|---|---|---|
| 1 | **GitHub Releases** (binaires `.exe` compilés) | Windows devs | Faible | À faire |
| 2 | **pub.dev** (`dart pub publish`) | Devs Dart/Flutter monde entier | Faible | Bloqué par `publish_to: none` |
| 3 | **winget / scoop / chocolatey** | Devs Windows | Moyen | Plus tard |
| 4 | **Homebrew** (+ tard, build macOS/Linux) | Devs Mac/Linux | Moyen | Après macOS CI |
| 5 | **Site web + installateur** (landing page) | Grand public / démos | Moyen | Avec la monétisation |

### 1.2 Étapes concrètes de mise en distribution

#### Étape A — GitHub Releases (immédiat, gratuit)
1. Le dépôt `emstronglezin-cmd/fluttergo` existe ; les Releases sont publiées
   automatiquement par le workflow `release.yml` (tag `v*`).
2. Compiler les binaires :
   ```powershell
   cd "cli/fluttergo"
   dart compile exe bin/fluttergo.dart -o build/windows/fluttergo.exe
   ```
   → Un `.exe` autonome existe déjà (`fluttergo.exe`) ; l'automatiser dans une CI.
3. GitHub Actions (workflow `release.yml`) : à chaque tag `v*`, compiler sur
   windows-latest + macos-latest + ubuntu-latest, attacher les zips à la Release.
4. Ajouter README.md avec GIF de démo du Hot Reload + instructions d'install.

#### Étape B — pub.dev (le canal n°1 des devs Flutter)
1. Retirer `publish_to: none` dans `pubspec.yaml`.
2. Compléter : `repository`/`homepage` (URL GitHub), `description` soignée,
   LICENSE (voir §2.5), CHANGELOG.md.
3. Vérifier : `dart pub publish --dry-run` (score pub points ≥ 140 visé).
4. Publier : `dart pub publish`.
   → Les utilisateurs font alors : `dart pub global activate fluttergo`.

#### Étape C — Gestionnaires de paquets Windows
- **scoop** : manifest JSON dans un bucket perso (simple, rapide).
- **winget** : soumission après que les Releases GitHub sont stables.
- **chocolatey** : package `.nupkg` (optionnel).

### 1.3 Prérequis qualité avant diffusion large
- [ ] README complet (EN) + capture/GIF du hot reload mobile
- [ ] CHANGELOG.md + versionnement semver
- [ ] Tests unitaires en CI (GitHub Actions, matrice OS)
- [ ] `dart analyze` propre + couverture de test sur run/watcher
- [ ] Télémétrie opt-in (compter les usages — utile aussi pour la monétisation)
- [ ] Nom/vérif : « fluttergo » est-il libre sur pub.dev ? (à vérifier avant)

---

## Partie 2 — Monétisation

### 2.1 Positionnement
Flutter Go = « Expo Go pour Flutter ». La douleur visée : le cycle
build→deploy→test mobile est lent et coûteux (surtout iOS). La valeur = temps
gagné par les devs. Qui paie ? **Les devs professionnels et les équipes/agences**,
pas les hobbyistes.

### 2.2 Modèles possibles

| Modèle | Description | Potentiel | Complexité |
|---|---|---|---|
| **Freemium + Licence Pro** ⭐ recommandé | CLI open-core gratuit ; fonctions avancées sous licence payante | Élevé | Moyenne |
| **Cloud/SaaS** (relais réseau, pairing distant, builds iOS cloud) | Abonnement mensuel | Très élevé (récurrent) | Haute (backend) |
| **Sponsorware / GitHub Sponsors** | Gratuit mais nouvelles features réservées aux sponsors N jours | Faible-moyen | Faible |
| **Licence B2B équipe** | Vente aux agences (postes multiples, support) | Moyen-élevé | Faible |
| **Double licence** | Gratuit pour indie, payant pour entreprises | Moyen | Moyenne |

### 2.3 Découpage gratuit vs payant (open-core recommandé)

**Gratuit (acquisition)**
- `fluttergo doctor`, `devices`
- `run` + Hot Reload sur Android/Web
- Reconnexion basique USB

**Payant (« fluttergo pro », licence ~10–25 €/mois ou 99–249 €/an/dev)**
- **Pairing Wi-Fi / réseau sans câble** (Phase 4) ← tueur
- **Relais distant** : tester son app depuis n'importe où (Phase 5)
- **Multi-appareils simultanés** (test sur 3 téléphones à la fois)
- **Logs enrichis / filtres / historique**
- **Profils de projets** (équipes)
- Accès prioritaire + support

**SaaS potentiel (plus tard, revenu récurrent le plus fort)**
- **Builds iOS dans le cloud** : contourne le blocage « pas de macOS » — c'est
  exactement la douleur documentée en Phase 3. Un service « fluttergo ios-build »
  (Mac mini farm ou CI type Codemagic revendue) peut se facturer 15–30 €/mois.
- Analytics de session, crash reports, partage de build par lien (style Expo EAS).

### 2.4 Pricing suggéré (décision : 2 €/mois — projet complémentaire, pas de subsistance)
| Plan | Prix | Contenu |
|---|---|---|
| Free | 0 € | Core (doctor/devices/run Android+Web, reconnexion auto) |
| Pro | **2 €/mois** (~19 €/an) | Pairing Wi-Fi, multi-devices, logs pro |
| Team / Entreprise | sur devis | Déploiement interne, support dédié |

> Note : à 2 €/mois il faut ~4 200 abonnés payants pour 100 k€/an.
> Positionnement assumé : prix accessible maximum, volume de bonne volonté.

### 2.5 Choix de licence (impacte directement la monétisation)
- **Open-source (MIT/Apache-2.0)** : max adoption, mais n'importe qui peut fork.
- **AGPL-3.0** : adoption + dissuasion fork commercial.
- **Source-available (BSL/propriétaire)** : contrôle total, adoption plus lente.
- Reco pragmatique : cœur **Apache-2.0** sur GitHub (confiance), modules Pro
  **propriétaires** distribués via licence activée (clé). C'est le modèle
  open-core classique (cf. Sentry, GitLab).

### 2.6 Mécanisme technique d'activation (à prévoir dans la roadmap)
1. Commande `fluttergo login` / `fluttergo activate <clé>`.
2. Backend minimal (Stripe + petit API, ex. Supabase/Firebase) qui émet des clés signées.
3. Le CLI vérifie la clé localement (signature Ed25519, offline-friendly).
4. Stripe Checkout + Billing (gère essais, renouvellement, portail client).

Estimation backend MVP : 1–2 semaines de dev (Stripe Payment Link + vérification
de clé statique suffisent pour valider avant d'industrialiser).

### 2.7 Plan d'action monétisation (ordre chronologique)

| Étape | Action | Condition préalable |
|---|---|---|
| M1 | Publier gratuitement (GitHub + pub.dev), mesurer l'adoption | Qualité §1.3 |
| M2 | Page landing + waitlist + GitHub Sponsors (gratuit) | Repo public |
| M3 | Développer LA feature payante n°1 : pairing Wi-Fi (Phase 4) | Phase 2 validée |
| M4 | Stripe Payment Link + activation par clé → vendre Pro en early access | M3 |
| M5 | Étudier le SaaS build iOS (marché le plus gros) | Revenus Pro > 0 |

### 2.8 Indicateurs à suivre
- Téléchargements pub.dev / clones GitHub (semaine)
- Conversion free → Pro (objectif marché dev tools : 2–5 %)
- Churn annuel (< 20 %)
- Coût d'acquisition si pub payant (Reddit r/FlutterDev, X, YouTube devs FR/EN)

---

## Résumé exécutif
1. **Distribuer maintenant** : GitHub Releases + pub.dev, binaires compilés, CI.
2. **Gagner de l'argent** : open-core freemium — le pairing réseau et surtout un
   futur service de build iOS cloud (résout le blocage Windows→iOS) sont les
   deux leviers payants naturels, vendus ~12 €/mois via Stripe.
3. **Prochaine action immédiate** : créer le repo GitHub, retirer
   `publish_to: none`, écrire le README, compiler et publier la version
   courante (voir `CHANGELOG.md`).
