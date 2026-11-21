# Flutter Go — Script de démonstration (vente / partenaires)

> Objectif : montrer en **5 à 10 minutes** pourquoi Flutter Go existe, sans
> promesse excessive. Ce document décrit le déroulé, les arguments et les
> réponses aux objections. Aucune métrique inventée : si l'audience demande
> des chiffres (utilisateurs, téléchargements, revenus), répondre « le projet
> est en pré-lancement ; les chiffres seront publiés sur le site et dans le
> dossier » — ne rien inventer.

## Prérequis (à préparer la veille)

- [ ] PC Windows à jour, avec le SDK Flutter + Android SDK fonctionnels
      (`flutter doctor` sans rouge)
- [ ] Un téléphone Android réel, « Débogage USB » activé, câble prêt
- [ ] Un second PC (ou PC + téléphone) pour la démo du mode équipe
- [ ] Le même réseau Wi-Fi propre (éviter les hotspots instables)
- [ ] `fluttergo --version` fonctionne ; sinon, installateur relancé
- [ ] Un petit projet Flutter de démo (counter app modifiée pour l'occasion)
- [ ] Téléphone chargé ; mode « Ne pas déranger »
- [ ] Si démo iPhone : iPhone + app pré-installée via macOS, même Wi-Fi

**Plan B si rien d'autre n'est possible** : `fluttergo run -d chrome` montre
la boucle (devices + hot reload) sans téléphone — moins impressionnant mais
fiable.

## Déroulé (minutes)

### 1. (0:00) Le problème, en une phrase
« Flutter est productif, mais le cycle « modifier → voir sur l'appareil » et
la distribution de test (APK aux coéquipiers, appareil partagé, iPhone depuis
Windows) restent pénibles. Flutter Go les rend triviaux. »

### 2. (0:30) `fluttergo doctor`

```powershell
fluttergo doctor
```

Montrer le diagnostic : Flutter ✓, ADB ✓, SDK Android ✓, licences.
Argument : « le produit dit ce qui ne va pas au lieu de planter — utile même
hors vente, c'est notre page `doctor`. »

### 3. (1:30) `fluttergo devices` puis `fluttergo run`

- Brancher le téléphone, `fluttergo devices` → l'appareil apparaît.
- `fluttergo run` dans le projet de démo : build → app lancée → logs.

### 4. (3:00) Le moment « waouh » : Hot Reload automatique
- Modifier un texte/couleur dans `lib/main.dart`, sauvegarder.
- Compter à voix haute : l'app se recharge **sur le téléphone** en ~1 s.
- Modifier 2-3 fois, laisser l'audience voir que c'est systématique.

### 5. (4:30) `fluttergo wifi` — sans câble
```powershell
fluttergo wifi
```
Débrancher le câble, refaire un hot reload. Argument : « même expérience
sans fil, une seule commande, fonctionne aussi en appairage Android 11+. »

### 6. (6:00) `fluttergo share` — distribution de test
```powershell
fluttergo share
```
L'audience scanne le QR code avec son propre téléphone (même Wi-Fi), télécharge
l'APK, l'installe. Argument : « distribution de builds de test sans MDM, sans
Play Store, sans compte — l'expérience Expo Go pour Flutter. »

### 7. (7:30) Mode équipe (si 2 PC disponibles)
```powershell
# Poste A (hôte, connecté au téléphone partagé)
fluttergo host
# Poste B
fluttergo join <ip>:<port> --token <token> --watch
```
Un éditeur sur le poste B tape dans `lib/`, sauvegarde → l'appareil partagé
se recharge instantanément. Argument : « toute l'équipe itère sur LE MÊME
appareil en temps réel — aucun autre outil Flutter ne fait ça nativement. »

### 8. (9:00) iPhone depuis Windows (optionnel, si matériel dispo)
```powershell
fluttergo attach
```
Hot Reload sur iPhone depuis Windows après une installation initiale depuis
macOS. Être honnête : « l'install initiale reste côté Mac (contrainte Apple),
le quotidien ensuite est sur Windows. »

### 9. (9:30) Qualité qui sera auditée
- `docs/MANUEL.md` — manuel FR complet install + usage.
- `dart test` → **61/61** ; Desktop `flutter test` → **46/46** ; portail web → **17/17** ;
  CI Windows + Linux + Desktop + portail
  verts sur GitHub Actions (install silencieuse vérifiée en CI).
- SHA256 publiés avec chaque binaire ; installateur signé par le pipeline CI
  (non signé EV — le dire franchement si on demande SmartScreen).

## Réponses aux objections (honnêtes)

| Objection | Réponse |
|---|---|
| « C'est un wrapper de Flutter, pas un vrai produit ? » | Il pilote le daemon officiel `flutter run --machine` — fiable par construction. La valeur est dans la boucle complète : détection, multi-appareils, reconnexion auto, sans fil, partage QR, équipe, attach iOS. |
| « Risque de maintenance ? » | MIT, Dart pur, CI verte, 0 vulnérabilité `npm audit`, zéro valeur en dur dans le code (chemins, IPs, tokens) — vérifié. |
| « Base d'utilisateurs ? » | Pré-lancement. Le site public et le canal d'installation viennent d'être mis en place. Les chiffres seront mesurés, pas inventés. |
| « Signature du binaire ? » | Pas de certificat EV (coût). SHA256 publié à chaque release ; SmartScreen « Exécuter quand même ». Signature EV = poste budgétaire recommandé. |
| « Dépendance Apple ? » | Build/signature iOS = macOS, une fois par projet. Le quotidien iPhone se fait depuis Windows ensuite. Contrainte plateforme, pas produit. |
| « Nom commercial ? » | Voir docs/DUE_DILIGENCE.md § Risques — point de nommage à valider en conseil avant usage public large. |

## Après la démo

- Envoyer : lien du site (installateur + SHA256 + manuel PDF), lien GitHub
  Release (collaborateurs), et sur demande le dossier docs/DUE_DILIGENCE.md.
- Ne jamais envoyer de token, clé ou secret de démonstration réel.
- Noter les questions sans réponse dans le dossier pour la due diligence.
