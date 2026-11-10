import test from 'node:test';
import assert from 'node:assert/strict';
import { spawn } from 'node:child_process';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import crypto from 'node:crypto';

const port = 8891;
const prodPort = 8892;
const webhookSecret = 'test-webhook-secret';
const databasePath = path.join(os.tmpdir(), `fluttergo-test-${process.pid}.sqlite`);
const prodDatabasePath = path.join(os.tmpdir(), `fluttergo-test-prod-${process.pid}.sqlite`);
let server;
let prodServer;

function request(p, url, options = {}) {
  return fetch(`http://localhost:${p}${url}`, options).then(async response => ({
    status: response.status,
    headers: response.headers,
    body: response.status === 204 ? null : await response.json()
  }));
}

function startServer(p, db, extraEnv = {}) {
  for (const suffix of ['', '-shm', '-wal']) fs.rmSync(db + suffix, { force: true });
  const child = spawn(process.execPath, ['server.js'], {
    cwd: path.join(process.cwd()),
    env: {
      ...process.env,
      PORT: String(p),
      DATABASE_PATH: db,
      PUBLIC_BASE_URL: `http://localhost:${p}`,
      NODE_ENV: 'development',
      ...extraEnv
    },
    stdio: ['ignore', 'pipe', 'pipe']
  });
  return new Promise((resolve, reject) => {
    const timer = setTimeout(() => reject(new Error('server did not start')), 8000);
    child.stdout.on('data', data => {
      if (String(data).includes('listening')) { clearTimeout(timer); resolve(child); }
    });
    child.on('error', reject);
  });
}

function stopServer(child, db) {
  if (child) child.kill();
  for (const suffix of ['', '-shm', '-wal']) fs.rmSync(db + suffix, { force: true });
}

function postJson(p, url, body, headers = {}) {
  return request(p, url, {
    method: 'POST',
    headers: { 'content-type': 'application/json', ...headers },
    body: JSON.stringify(body)
  });
}

test.before(async () => {
  server = await startServer(port, databasePath);
  prodServer = await startServer(prodPort, prodDatabasePath, {
    NODE_ENV: 'production',
    SASPAY_WEBHOOK_SECRET: webhookSecret
  });
});

test.after(() => {
  stopServer(server, databasePath);
  stopServer(prodServer, prodDatabasePath);
});

test('config endpoint exposes the public product metadata', async () => {
  const res = await request(port, '/api/config');
  assert.equal(res.status, 200);
  assert.equal(res.body.product, 'Flutter Go Pro');
  assert.equal(res.body.priceCents, 100);
  assert.equal(res.body.currency, 'EUR');
});

test('health endpoint reports the service', async () => {
  const res = await request(port, '/api/health');
  assert.equal(res.status, 200);
  assert.equal(res.body.ok, true);
  assert.equal(res.body.service, 'fluttergo-portal');
});

test('rejects invalid registration input', async () => {
  for (const body of [
    { email: 'not-an-email', password: 'password-123' },
    { email: 'a@b.co', password: 'short' },
    { email: '', password: '' }
  ]) {
    const res = await postJson(port, '/api/auth/register', body);
    assert.equal(res.status, 400, JSON.stringify(body));
    assert.ok(res.body.error);
  }
});

test('registers a user, logs in, activates via webhook, replay is idempotent', async () => {
  const registered = await postJson(port, '/api/auth/register', {
    email: 'test@example.com',
    password: 'password-123'
  });
  assert.equal(registered.status, 201);
  const cookie = registered.headers.get('set-cookie').split(';')[0];
  const me = await request(port, '/api/me', { headers: { cookie } });
  assert.equal(me.body.user.subscriptionStatus, 'inactive');

  const webhook = await postJson(port, '/api/webhooks/saspay', {
    id: 'evt-test-1',
    email: 'test@example.com',
    status: 'paid',
    subscription_id: 'sub-test-1'
  });
  assert.equal(webhook.status, 200);
  const active = await request(port, '/api/me', { headers: { cookie } });
  assert.equal(active.body.user.subscriptionStatus, 'active');
  assert.equal(active.body.user.subscriptionId, 'sub-test-1');

  // Replaying the same event must not fail nor double-apply.
  const replay = await postJson(port, '/api/webhooks/saspay', {
    id: 'evt-test-1',
    email: 'test@example.com',
    status: 'paid',
    subscription_id: 'sub-test-1'
  });
  assert.equal(replay.status, 200);
  assert.equal(replay.body.received, true);
});

test('duplicate registration is rejected with 409', async () => {
  const res = await postJson(port, '/api/auth/register', {
    email: 'test@example.com',
    password: 'password-123'
  });
  assert.equal(res.status, 409);
});

test('login with a wrong password is rejected with 401', async () => {
  const res = await postJson(port, '/api/auth/login', {
    email: 'test@example.com',
    password: 'wrong-password'
  });
  assert.equal(res.status, 401);
});

test('login with the right password succeeds', async () => {
  const res = await postJson(port, '/api/auth/login', {
    email: 'test@example.com',
    password: 'password-123'
  });
  assert.equal(res.status, 200);
  assert.equal(res.body.user.email, 'test@example.com');
});

test('/api/me without a session cookie is 401', async () => {
  const res = await request(port, '/api/me');
  assert.equal(res.status, 401);
});

test('checkout without SasPay configuration returns a demo URL in development', async () => {
  const registered = await postJson(port, '/api/auth/register', {
    email: 'demo@example.com',
    password: 'password-123'
  });
  const cookie = registered.headers.get('set-cookie').split(';')[0];
  const res = await postJson(port, '/api/billing/checkout', {}, { cookie });
  assert.equal(res.status, 200);
  assert.equal(res.body.demo, true);
  assert.ok(res.body.url.includes('payment=configuration-needed'));
});

test('production checkout without SasPay configuration returns 503', async () => {
  const registered = await postJson(prodPort, '/api/auth/register', {
    email: 'pending@example.com',
    password: 'password-123'
  });
  const cookie = registered.headers.get('set-cookie').split(';')[0];
  const res = await postJson(prodPort, '/api/billing/checkout', {}, { cookie });
  assert.equal(res.status, 503);
  assert.equal(res.body.code, 'PAYMENT_NOT_CONFIGURED');
});

test('production webhook rejects an invalid signature with 401', async () => {
  const res = await postJson(prodPort, '/api/webhooks/saspay', {
    id: 'evt-prod-bad',
    email: 'nobody@example.com',
    status: 'paid'
  }, { 'x-saspay-signature': 'deadbeef' });
  assert.equal(res.status, 401);
});

test('production webhook rejects a missing signature with 401', async () => {
  const res = await postJson(prodPort, '/api/webhooks/saspay', {
    id: 'evt-prod-missing',
    email: 'nobody@example.com',
    status: 'paid'
  });
  assert.equal(res.status, 401);
});

test('production webhook accepts a valid HMAC signature and activates the subscription', async () => {
  const registered = await postJson(prodPort, '/api/auth/register', {
    email: 'pro@example.com',
    password: 'password-123'
  });
  assert.equal(registered.status, 201);
  const cookie = registered.headers.get('set-cookie').split(';')[0];

  const body = JSON.stringify({
    id: 'evt-prod-1',
    email: 'pro@example.com',
    status: 'paid',
    subscription_id: 'sub-prod-1'
  });
  const signature = crypto.createHmac('sha256', webhookSecret).update(body).digest('hex');
  const res = await request(prodPort, '/api/webhooks/saspay', {
    method: 'POST',
    headers: { 'content-type': 'application/json', 'x-saspay-signature': signature },
    body
  });
  assert.equal(res.status, 200);

  const me = await request(prodPort, '/api/me', { headers: { cookie } });
  assert.equal(me.body.user.subscriptionStatus, 'active');
});

test('logout invalidates the session server-side', async () => {
  const registered = await postJson(port, '/api/auth/register', {
    email: 'logout@example.com',
    password: 'password-123'
  });
  const cookie = registered.headers.get('set-cookie').split(';')[0];
  const before = await request(port, '/api/me', { headers: { cookie } });
  assert.equal(before.status, 200);

  const out = await request(port, '/api/auth/logout', {
    method: 'POST',
    headers: { cookie }
  });
  assert.equal(out.status, 204);

  const after = await request(port, '/api/me', { headers: { cookie } });
  assert.equal(after.status, 401);
});

test('webhook with status payment_failed marks the subscription', async () => {
  const registered = await postJson(port, '/api/auth/register', {
    email: 'failing@example.com',
    password: 'password-123'
  });
  const cookie = registered.headers.get('set-cookie').split(';')[0];
  const webhook = await postJson(port, '/api/webhooks/saspay', {
    id: 'evt-fail-1',
    email: 'failing@example.com',
    status: 'payment_failed'
  });
  assert.equal(webhook.status, 200);
  const me = await request(port, '/api/me', { headers: { cookie } });
  assert.equal(me.body.user.subscriptionStatus, 'payment_failed');
});

test('the static landing page is served at /', async () => {
  const res = await fetch(`http://localhost:${port}/`);
  const body = await res.text();
  assert.equal(res.status, 200);
  assert.match(res.headers.get('content-type') || '', /html/);
  assert.match(body, /Flutter Go/);
});

test('checkout without a session cookie is 401', async () => {
  const res = await postJson(port, '/api/billing/checkout', {});
  assert.equal(res.status, 401);
});
