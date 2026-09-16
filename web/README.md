# Flutter Go Pro portal

Portail externe d'inscription et d'abonnement à 1 € par mois. Le serveur gère les comptes, les sessions, l'état de l'abonnement et le webhook de paiement. Les données bancaires ne transitent jamais par FlutterGo.

## Lancer localement

```bash
cd web
npm install
cp .env.example .env
npm start
```

Puis ouvrir <http://localhost:8787>.

## Configuration SasPay

Le contrat public de SasPay.me n'est pas inclus dans le dépôt. Avant la mise en production, obtenir auprès de SasPay le format exact du checkout, le nom du champ de signature webhook et les événements d'abonnement. Le serveur propose deux modes :

- `SASPAY_CHECKOUT_URL` : checkout hébergé, avec paramètres de retour ajoutés côté serveur ;
- `SASPAY_API_URL` + `SASPAY_API_KEY` : création du checkout par API JSON.

Le montant est imposé côté serveur à `100` centimes EUR. En production, `SASPAY_WEBHOOK_SECRET` est obligatoire : sans signature valide, le webhook est refusé. Les événements sont idempotents.

## Production

Utiliser une vraie base SQLite persistante ou remplacer le repository par PostgreSQL, activer HTTPS, définir `NODE_ENV=production`, `PUBLIC_BASE_URL`, `DATABASE_PATH` et les secrets SasPay. Placer le service derrière un reverse proxy avec sauvegardes de base et logs. Ne jamais committer `.env`.

## Déploiement Render automatisé

Le fichier [`../render.yaml`](../render.yaml) crée le service Node, le disque
persistant SQLite et le health check. Dans Render :

1. `New` > `Blueprint` > sélectionner le dépôt GitHub.
2. Render détecte `render.yaml` et demande uniquement les valeurs marquées
	`sync: false`.
3. Entrer `PUBLIC_BASE_URL` avec l'URL Render temporaire, puis les valeurs
	SasPay reçues du compte marchand.
4. Après le premier déploiement, remplacer `PUBLIC_BASE_URL` par le domaine
	définitif et redéployer.
5. Enregistrer `https://<domaine>/api/webhooks/saspay` dans SasPay.

Le plan `starter` est utilisé car SQLite a besoin d'un disque persistant. Ne
pas utiliser le plan gratuit pour la production : son système de fichiers peut
être éphémère. Si Render fournit finalement un contrat SasPay différent,
adapter uniquement `createSasPayCheckout` et `validWebhook` dans `server.js`.
