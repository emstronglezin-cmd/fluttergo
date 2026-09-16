import test from 'node:test';
import assert from 'node:assert/strict';
import { spawn } from 'node:child_process';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';

const port = 8891;
const databasePath = path.join(os.tmpdir(), `fluttergo-test-${process.pid}.sqlite`);
let server;

function request(url, options = {}) {
  return fetch(`http://localhost:${port}${url}`, options).then(async response => ({
    status: response.status,
    headers: response.headers,
    body: response.status === 204 ? null : await response.json()
  }));
}

test.before(async () => {
  for (const suffix of ['', '-shm', '-wal']) fs.rmSync(databasePath + suffix, { force: true });
  server = spawn(process.execPath, ['server.js'], {
    cwd: path.join(process.cwd()),
    env: { ...process.env, PORT: String(port), DATABASE_PATH: databasePath, NODE_ENV: 'development' },
    stdio: ['ignore', 'pipe', 'pipe']
  });
  await new Promise((resolve, reject) => {
    const timer = setTimeout(() => reject(new Error('server did not start')), 5000);
    server.stdout.on('data', data => {
      if (String(data).includes('listening')) { clearTimeout(timer); resolve(); }
    });
    server.on('error', reject);
  });
});

test.after(() => {
  server.kill();
  for (const suffix of ['', '-shm', '-wal']) fs.rmSync(databasePath + suffix, { force: true });
});

test('registers a user and accepts a payment webhook once', async () => {
  const registered = await request('/api/auth/register', {
    method: 'POST',
    headers: { 'content-type': 'application/json' },
    body: JSON.stringify({ email: 'test@example.com', password: 'password-123' })
  });
  assert.equal(registered.status, 201);
  const cookie = registered.headers.get('set-cookie').split(';')[0];
  const me = await request('/api/me', { headers: { cookie } });
  assert.equal(me.body.user.subscriptionStatus, 'inactive');

  const webhook = await request('/api/webhooks/saspay', {
    method: 'POST',
    headers: { 'content-type': 'application/json' },
    body: JSON.stringify({ id: 'evt-test-1', email: 'test@example.com', status: 'paid', subscription_id: 'sub-test-1' })
  });
  assert.equal(webhook.status, 200);
  const active = await request('/api/me', { headers: { cookie } });
  assert.equal(active.body.user.subscriptionStatus, 'active');
  assert.equal(active.body.user.subscriptionId, 'sub-test-1');
});
