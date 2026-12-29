# Présentation commerciale

**Flutter Go Desktop — Outil de développement Flutter unifié**
**Version : 0.11.0 — Novembre 2026**

---

## En une phrase

Flutter Go Desktop est l'application Windows qui rassemble tous les flux de
développement Flutter — diagnostic, connexion d'appareils, hot reload,
partage d'APK et collaboration — dans une interface graphique professionnelle.

## Le problème

Un développeur Flutter utilise aujourd'hui 5 à 7 outils distincts : `flutter`,
`adb`, un éditeur, un terminal, un serveur HTTP pour partager des builds,
et des scripts ad hoc pour la connexion sans fil. Chaque étape est source
d'erreurs, particulièrement pour les nouveaux venus dans l'écosystème.

La connexion sans fil Android 11+ (appairage avec code, distinct du port 5555)
est l'une des frustrations les plus documentées de la communauté Flutter.

## La solution

Flutter Go Desktop unifie ces flux :

| Fonction | Avant Flutter Go | Avec Flutter Go |
|---|---|---|
| Diagnostic env. | `flutter doctor` + vérifications manuelles | 1 clic, rapport actionnable |
| Connexion USB | `adb devices` + autorisation manuelle | Assistant guidé, état réel |
| Connexion sans fil | `adb pair` + `adb connect` (confusion port) | Assistant distinguant appairage ≠ 5555 |
| Hot Reload | Touche `r` dans le terminal | Bouton dans l'interface |
| Partage APK | Build + serveur manuel + URL | Serveur auto + QR code |
| Collaboration | Pas de solution native | Host/Join avec token |

## Marché

- **1,5 million+** de développeurs Flutter mensuels (Google, mai 2026)
- **+50%** de croissance en un an
- Flutter est le **2e SDK mobile** le plus populaire sur iOS et Android
- Adopté par Google, Toyota, BMW, LG, Nubank, Betterment, eBay Motors, Alibaba

## Maturité produit

| Indicateur | Valeur |
|---|---|
| Version | 0.11.0 (21 novembre 2026) |
| Tests automatisés | 111 (100% de réussite en CI) |
| Écrans d'interface | 10 |
| Installateur | Windows Inno Setup, per-user, PATH auto |
| CI/CD | GitHub Actions, 4 jobs, 100% vert |
| Licence | MIT (dépendances permissives) |
| Identité visuelle | « Link Go » (propriétaire) |
| Releases publiées | 5 (v0.8.1 → v0.11.0) |

## Différentiateurs

1. **Fiabilité** : détection réelle des appareils, jamais de faux « connecté ».
2. **Guidance** : chaque échec affiche la cause mesurée et la correction.
3. **Collaboration native** : Host/Join intégré, pas d'outil tiers.
4. **Honnêteté** : les fonctionnalités non testées sont marquées comme telles.
5. **Identité propriétaire** : marque originale, pas un wrapper de Flutter.

## Modèle commercial envisageable

| Modèle | Description |
|---|---|
| Acquisition | Transfert complet du code, de la marque et des actifs |
| Licence entreprise | Per-poste ou per-équipe, support inclus |
| Intégration | Intégré à une plateforme existante (CI/CD, IDE) |
| Partenariat | Recommandation par un acteur de l'écosystème |

## Prochaines étapes

1. Tests matériels (décembre 2026)
2. Premier contact avec les entreprises cibles (janvier 2027)
3. Démonstrations et discussions techniques
4. Négociations

## Contact

[À compléter par le propriétaire]
