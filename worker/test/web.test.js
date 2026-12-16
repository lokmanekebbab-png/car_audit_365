import test from 'node:test';
import assert from 'node:assert/strict';
import { corsOrigin, vpRequest } from '../src/lib.js';
import worker from '../src/index.js';

test('CORS : seul le site CarAudit365 est autorisé', () => {
  assert.equal(corsOrigin('https://www.caraudit365.com'), 'https://www.caraudit365.com');
  assert.equal(corsOrigin('https://caraudit365.com'), 'https://caraudit365.com');
  assert.equal(corsOrigin('https://abc.caraudit365.pages.dev'), 'https://abc.caraudit365.pages.dev');
  assert.equal(corsOrigin('http://localhost:8088'), 'http://localhost:8088');
  assert.equal(corsOrigin('https://evil.com'), null);
  assert.equal(corsOrigin('https://caraudit365.com.evil.com'), null);
  assert.equal(corsOrigin('http://www.caraudit365.com'), null);
  assert.equal(corsOrigin(null), null);
});

test('préflight OPTIONS et en-têtes CORS sur les réponses', async () => {
  const pre = await worker.fetch(new Request('https://api.test/me', {
    method: 'OPTIONS', headers: { origin: 'https://www.caraudit365.com' } }), {});
  assert.equal(pre.status, 204);
  assert.equal(pre.headers.get('access-control-allow-origin'), 'https://www.caraudit365.com');
  assert.match(pre.headers.get('access-control-allow-headers'), /authorization/);
  const root = await worker.fetch(new Request('https://api.test/', { headers: { origin: 'https://www.caraudit365.com' } }), {});
  assert.equal(root.headers.get('access-control-allow-origin'), 'https://www.caraudit365.com');
  const other = await worker.fetch(new Request('https://api.test/', { headers: { origin: 'https://evil.com' } }), {});
  assert.equal(other.headers.get('access-control-allow-origin'), null);
});

test('proxy véhicules : clé injectée côté serveur', () => {
  const h = new Headers({ 'x-api-key': '__srv__', accept: 'application/json', cookie: 'x' });
  const env = { CARDOG_KEY: 'K1', CARAPI_DEV_KEY: 'K2' };
  const a = vpRequest('https://api.cardog.app/v2/vin/ABC', h, env);
  assert.deepEqual(a.headers, { accept: 'application/json', 'x-api-key': 'K1' });
  const b = vpRequest('https://api.carapi.dev/v1/vin/X?token=__srv__', new Headers(), env);
  assert.equal(b.url, 'https://api.carapi.dev/v1/vin/X?token=K2');
  const c = vpRequest('https://api.auto.dev/vin/X', new Headers({ authorization: 'Bearer __srv__' }), env);
  assert.deepEqual(c, { missing: 'AUTO_DEV_KEY' });
  assert.equal(vpRequest('https://example.com/x', new Headers(), env), null);
  assert.equal(vpRequest('http://vpic.nhtsa.dot.gov/x', new Headers(), env), null);
  assert.ok(vpRequest('https://vpic.nhtsa.dot.gov/api/vehicles/x', new Headers(), env).url);
});

test('GET /vp refuse une adresse non autorisée', async () => {
  const r = await worker.fetch(new Request('https://api.test/vp?u=' + encodeURIComponent('https://example.com/')), {});
  assert.equal(r.status, 400);
});
