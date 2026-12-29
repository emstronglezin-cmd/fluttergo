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

## Déploiement Render manuel sans Blueprint

Le Blueprint n'est pas nécessaire. Crée un Web Service Render lié à la branche
`main` : chaque push déclenchera ensuite automatiquement un redéploiement.

Paramètres :

```text
Type: Web Service
Root Directory: web
Runtime: Node
Build Command: npm ci
Start Command: npm start
Health Check Path: /api/health
Plan: Free (preview uniquement)
```

Le projet est verrouillé sur Node.js 22. Ne pas utiliser Node 26 avec
`better-sqlite3` dans ce déploiement.

Pour tester gratuitement l'interface, utilise temporairement :

```env
NODE_ENV=development
DATABASE_PATH=/tmp/fluttergo-preview.sqlite
PUBLIC_BASE_URL=https://<nom-du-service>.onrender.com
```

Ce mode est une preview : le plan gratuit peut arrêter le service et effacer
le fichier SQLite. Il ne doit pas recevoir de vrais abonnements.

Pour encaisser réellement 1 EUR, il faut ensuite une base persistante (disque
Render payant ou PostgreSQL externe gratuit comme Supabase/Neon). Ajoute alors
les secrets SasPay dans Render, jamais dans Git :

```env
NODE_ENV=production
PUBLIC_BASE_URL=https://<domaine-final>
SASPAY_CHECKOUT_URL=...
SASPAY_API_URL=...
SASPAY_API_KEY=...
SASPAY_WEBHOOK_SECRET=...
```

Webhook à déclarer chez SasPay :

```text
https://<domaine-final>/api/webhooks/saspay
```

Si Render fournit finalement un contrat SasPay différent, adapter uniquement
`createSasPayCheckout` et `validWebhook` dans `server.js`.
