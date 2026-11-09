import crypto from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import express from 'express';
import Database from 'better-sqlite3';

const root = path.dirname(fileURLToPath(import.meta.url));
const port = Number(process.env.PORT || 8787);
const baseUrl = process.env.PUBLIC_BASE_URL || `http://localhost:${port}`;
const cookieName = 'fluttergo_session';
const priceCents = 100;
const currency = 'EUR';
const isProduction = process.env.NODE_ENV === 'production';
const dbPath = process.env.DATABASE_PATH || path.join(root, 'data', 'fluttergo.sqlite');
fs.mkdirSync(path.dirname(dbPath), { recursive: true });
const db = new Database(dbPath);
db.pragma('journal_mode = WAL');
db.exec(`
  CREATE TABLE IF NOT EXISTS users (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    email TEXT NOT NULL UNIQUE,
    password_hash TEXT NOT NULL,
    created_at TEXT NOT NULL,
    payment_customer_id TEXT,
    subscription_status TEXT NOT NULL DEFAULT 'inactive',
    subscription_id TEXT
  );
  CREATE TABLE IF NOT EXISTS sessions (
    token_hash TEXT PRIMARY KEY,
    user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    expires_at TEXT NOT NULL
  );
  CREATE TABLE IF NOT EXISTS webhook_events (
    event_id TEXT PRIMARY KEY,
    received_at TEXT NOT NULL
  );
`);

const app = express();
app.disable('x-powered-by');
app.use(express.json({ limit: '64kb' }));
app.use(express.urlencoded({ extended: false }));
app.use(express.static(path.join(root, 'public')));

const now = () => new Date().toISOString();
const hash = value => crypto.createHash('sha256').update(value).digest('hex');
const passwordHash = (password, salt = crypto.randomBytes(16).toString('hex')) =>
  `${salt}:${crypto.scryptSync(password, salt, 64).toString('hex')}`;
const passwordMatches = (password, stored) => {
  const [salt, expected] = stored.split(':');
  const actual = crypto.scryptSync(password, salt, 64).toString('hex');
  return crypto.timingSafeEqual(Buffer.from(actual, 'hex'), Buffer.from(expected, 'hex'));
};
const publicUser = user => ({
  id: user.id,
  email: user.email,
  subscriptionStatus: user.subscription_status,
  subscriptionId: user.subscription_id
});

function setSession(res, userId) {
  const token = crypto.randomBytes(32).toString('base64url');
  db.prepare('INSERT INTO sessions (token_hash, user_id, expires_at) VALUES (?, ?, ?)')
    .run(hash(token), userId, new Date(Date.now() + 30 * 86400000).toISOString());
  const flags = `HttpOnly; SameSite=Lax; Max-Age=${30 * 86400}; Path=/${isProduction ? '; Secure' : ''}`;
  res.setHeader('Set-Cookie', `${cookieName}=${encodeURIComponent(token)}; ${flags}`);
}

function cookies(req) {
  return Object.fromEntries((req.headers.cookie || '').split(';').filter(Boolean).map(part => {
    const index = part.indexOf('=');
    return [part.slice(0, index).trim(), decodeURIComponent(part.slice(index + 1).trim())];
  }));
}

function auth(req, res, next) {
  const token = cookies(req)[cookieName];
  const session = token && db.prepare(`SELECT users.*, sessions.expires_at FROM sessions JOIN users ON users.id = sessions.user_id WHERE token_hash = ?`).get(hash(token));
  if (!session || new Date(session.expires_at) <= new Date()) {
    return res.status(401).json({ error: 'Authentification requise.' });
  }
  req.user = session;
  next();
}

function validateCredentials(email, password) {
  if (!/^\S+@\S+\.\S+$/.test(email)) return 'Adresse e-mail invalide.';
  if (typeof password !== 'string' || password.length < 8) return 'Le mot de passe doit contenir au moins 8 caractères.';
  return null;
}

app.get('/api/config', (_req, res) => res.json({ product: 'Flutter Go Pro', priceCents, currency }));
app.post('/api/auth/register', (req, res) => {
  const email = String(req.body.email || '').trim().toLowerCase();
  const password = String(req.body.password || '');
  const error = validateCredentials(email, password);
  if (error) return res.status(400).json({ error });
  try {
    const result = db.prepare('INSERT INTO users (email, password_hash, created_at) VALUES (?, ?, ?)')
      .run(email, passwordHash(password), now());
    const user = db.prepare('SELECT * FROM users WHERE id = ?').get(result.lastInsertRowid);
    setSession(res, user.id);
    res.status(201).json({ user: publicUser(user) });
  } catch (err) {
    if (String(err).includes('UNIQUE')) return res.status(409).json({ error: 'Ce compte existe déjà.' });
    throw err;
  }
});

app.post('/api/auth/login', (req, res) => {
  const email = String(req.body.email || '').trim().toLowerCase();
  const user = db.prepare('SELECT * FROM users WHERE email = ?').get(email);
  if (!user || !passwordMatches(String(req.body.password || ''), user.password_hash)) {
    return res.status(401).json({ error: 'E-mail ou mot de passe incorrect.' });
  }
  setSession(res, user.id);
  res.json({ user: publicUser(user) });
});

app.post('/api/auth/logout', (req, res) => {
  const token = cookies(req)[cookieName];
  if (token) db.prepare('DELETE FROM sessions WHERE token_hash = ?').run(hash(token));
  res.setHeader('Set-Cookie', `${cookieName}=; HttpOnly; SameSite=Lax; Max-Age=0; Path=/${isProduction ? '; Secure' : ''}`);
  res.status(204).end();
});
app.get('/api/me', auth, (req, res) => res.json({ user: publicUser(req.user) }));
app.get('/api/health', (_req, res) => res.json({ ok: true, service: 'fluttergo-portal' }));

async function createSasPayCheckout(user) {
  const checkoutUrl = process.env.SASPAY_CHECKOUT_URL;
  const apiUrl = process.env.SASPAY_API_URL;
  if (!checkoutUrl && !apiUrl) {
    if (isProduction) throw new Error('SasPay is not configured');
    return { demo: true, url: `${baseUrl}/?payment=configuration-needed` };
  }
  const payload = {
    amount: priceCents,
    currency,
    description: 'Flutter Go Pro - abonnement mensuel',
    customer: { email: user.email, id: String(user.id) },
    success_url: `${baseUrl}/?payment=success`,
    cancel_url: `${baseUrl}/?payment=cancelled`,
    webhook_url: `${baseUrl}/api/webhooks/saspay`
  };
  if (checkoutUrl) {
    const url = new URL(checkoutUrl);
    for (const [key, value] of Object.entries({ amount: String(payload.amount), currency, customer_email: user.email, success_url: payload.success_url, cancel_url: payload.cancel_url })) url.searchParams.set(key, value);
    return { url: url.toString() };
  }
  const response = await fetch(apiUrl, {
    method: 'POST',
    headers: { 'content-type': 'application/json', ...(process.env.SASPAY_API_KEY ? { authorization: `Bearer ${process.env.SASPAY_API_KEY}` } : {}) },
    body: JSON.stringify(payload)
  });
  if (!response.ok) throw new Error(`Saspay checkout failed: ${response.status}`);
  const data = await response.json();
  const url = data.checkout_url || data.checkoutUrl || data.url;
  if (!url) throw new Error('Saspay response did not contain a checkout URL');
  return { url };
}

app.post('/api/billing/checkout', auth, async (req, res) => {
  try {
    const result = await createSasPayCheckout(req.user);
    res.json(result);
  } catch (error) {
    console.error(error);
    if (error instanceof Error && error.message === 'SasPay is not configured') {
      return res.status(503).json({
        code: 'PAYMENT_NOT_CONFIGURED',
        error: 'Le paiement SasPay n’est pas encore configuré sur ce service.'
      });
    }
    res.status(502).json({ error: 'Le service de paiement est temporairement indisponible.' });
  }
});

function validWebhook(req) {
  const secret = process.env.SASPAY_WEBHOOK_SECRET;
  if (!secret) return !isProduction;
  const signature = req.headers['x-saspay-signature'];
  if (!signature) return false;
  const expected = crypto.createHmac('sha256', secret).update(JSON.stringify(req.body)).digest('hex');
  const signatureBuf = Buffer.from(String(signature));
  const expectedBuf = Buffer.from(expected);
  // timingSafeEqual throws on length mismatch — compare lengths first.
  if (signatureBuf.length !== expectedBuf.length) return false;
  return crypto.timingSafeEqual(signatureBuf, expectedBuf);
}
app.post('/api/webhooks/saspay', (req, res) => {
  if (!validWebhook(req)) return res.status(401).json({ error: 'Signature invalide.' });
  const eventId = String(req.body.id || req.body.event_id || crypto.createHash('sha256').update(JSON.stringify(req.body)).digest('hex'));
  if (!db.prepare('SELECT event_id FROM webhook_events WHERE event_id = ?').get(eventId)) {
    db.prepare('INSERT INTO webhook_events (event_id, received_at) VALUES (?, ?)').run(eventId, now());
    const email = req.body.customer?.email || req.body.email;
    const status = String(req.body.status || req.body.event || '').toLowerCase();
    const active = ['paid', 'active', 'payment_succeeded', 'subscription.active'].includes(status);
    if (email && active) db.prepare('UPDATE users SET subscription_status = ?, subscription_id = ?, payment_customer_id = ? WHERE email = ?')
      .run('active', req.body.subscription_id || req.body.subscriptionId || null, req.body.customer?.id || null, email);
    if (email && ['cancelled', 'canceled', 'expired', 'payment_failed'].includes(status)) db.prepare('UPDATE users SET subscription_status = ? WHERE email = ?').run(status, email);
  }
  res.json({ received: true });
});

app.use((_req, res) => res.sendFile(path.join(root, 'public', 'index.html')));
app.listen(port, () => console.log(`Flutter Go portal listening on ${baseUrl}`));
