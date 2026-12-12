import test from 'node:test';
import assert from 'node:assert/strict';
import {
  b64url, chargilySignature, verifyChargilySignature, verifyFirebaseIdToken,
  normalizeVin, toFs, fromFs, fieldsToObj, objToFields, signServiceJwt, OFFERS, enc, GARAGE_PRICE, extendGarageExpiry,
} from '../src/lib.js';
import worker from '../src/index.js';

// ------------------------------------------------------------ helpers
const { publicKey, privateKey } = await crypto.subtle.generateKey(
  { name: 'RSASSA-PKCS1-v1_5', modulusLength: 2048, publicExponent: new Uint8Array([1, 0, 1]), hash: 'SHA-256' },
  true, ['sign', 'verify']);
const jwk = { ...(await crypto.subtle.exportKey('jwk', publicKey)), kid: 'k1', alg: 'RS256', use: 'sig' };
const pkcs8 = Buffer.from(await crypto.subtle.exportKey('pkcs8', privateKey)).toString('base64');
const pem = `-----BEGIN PRIVATE KEY-----\n${pkcs8.match(/.{1,64}/g).join('\n')}\n-----END PRIVATE KEY-----\n`;

async function idToken(claims, kid = 'k1') {
  const h = b64url(JSON.stringify({ alg: 'RS256', kid }));
  const p = b64url(JSON.stringify(claims));
  const s = await crypto.subtle.sign('RSASSA-PKCS1-v1_5', privateKey, enc.encode(`${h}.${p}`));
  return `${h}.${p}.${b64url(s)}`;
}
const now = Math.floor(Date.now() / 1000);
const goodClaims = (uid = 'u1') => ({
  aud: 'caraudit365', iss: 'https://securetoken.google.com/caraudit365',
  sub: uid, iat: now - 10, exp: now + 3000, email: 'a@b.c',
});

// ---------------------------------------------------------------- lib
test('signature Chargily', async () => {
  const body = '{"type":"checkout.paid"}';
  const sig = await chargilySignature(body, 'test_sk_x');
  assert.match(sig, /^[0-9a-f]{64}$/);
  assert.ok(await verifyChargilySignature(body, sig, 'test_sk_x'));
  assert.ok(!(await verifyChargilySignature(body + ' ', sig, 'test_sk_x')));
  assert.ok(!(await verifyChargilySignature(body, sig, 'test_sk_y')));
  assert.ok(!(await verifyChargilySignature(body, null, 'test_sk_x')));
});

test('jeton Firebase', async () => {
  const keys = { keys: [jwk] };
  assert.equal((await verifyFirebaseIdToken(await idToken(goodClaims()), 'caraudit365', keys)).uid, 'u1');
  await assert.rejects(verifyFirebaseIdToken(await idToken({ ...goodClaims(), aud: 'autre' }), 'caraudit365', keys));
  await assert.rejects(verifyFirebaseIdToken(await idToken({ ...goodClaims(), exp: now - 4000 }), 'caraudit365', keys));
  await assert.rejects(verifyFirebaseIdToken(await idToken(goodClaims(), 'k2'), 'caraudit365', keys));
  const t = await idToken(goodClaims());
  const forged = t.split('.'); forged[1] = b64url(JSON.stringify(goodClaims('pirate')));
  await assert.rejects(verifyFirebaseIdToken(forged.join('.'), 'caraudit365', keys));
});

test('JWT compte de service signé', async () => {
  const jwt = await signServiceJwt({ client_email: 'x@y', private_key: pem }, 'scope');
  const [h, p, s] = jwt.split('.');
  const ok = await crypto.subtle.verify('RSASSA-PKCS1-v1_5', publicKey,
    Buffer.from(s.replace(/-/g, '+').replace(/_/g, '/'), 'base64'), enc.encode(`${h}.${p}`));
  assert.ok(ok);
});

test('valeurs Firestore et VIN', () => {
  assert.deepEqual(fieldsToObj(objToFields({ a: 3, b: 'x', c: true, d: { e: 1.5 } })), { a: 3, b: 'x', c: true, d: { e: 1.5 } });
  assert.equal(fromFs(toFs(null)), null);
  assert.equal(normalizeVin('vf1-bb05cf26012345'), 'VF1BB05CF26012345');
  assert.equal(normalizeVin('VF1BB05CF2601234I'), null);
  assert.deepEqual(OFFERS, { 1: 5000, 2: 9000, 5: 22000 });
});

// ------------------------------------------------- routes (faux réseau)
function fakeWorld() {
  const docs = new Map(); // chemin relatif → objet
  const checkouts = new Map();
  let n = 0;
  const root = 'projects/caraudit365/databases/(default)/documents';
  const rel = (name) => name.slice(root.length + 1);
  globalThis.fetch = async (url, init = {}) => {
    const u = new URL(url);
    const ok = (data) => new Response(JSON.stringify(data), { status: 200 });
    if (u.href.startsWith('https://www.googleapis.com/service_accounts')) return ok({ keys: [jwk] });
    if (u.href === 'https://oauth2.googleapis.com/token') return ok({ access_token: 'tok' });
    if (u.host === 'pay.chargily.net') {
      if (init.method === 'POST') {
        const b = JSON.parse(init.body);
        const c = { id: `ch_${++n}`, checkout_url: `https://pay/${n}`, status: 'pending', ...b };
        checkouts.set(c.id, c);
        return ok(c);
      }
      const c = checkouts.get(u.pathname.split('/').pop());
      return c ? ok(c) : new Response('{}', { status: 404 });
    }
    if (u.host === 'firestore.googleapis.com') {
      const path = decodeURIComponent(u.pathname.replace('/v1/', ''));
      if (path.endsWith(':beginTransaction')) return ok({ transaction: 't' });
      if (path.endsWith(':commit')) {
        const { writes } = JSON.parse(init.body);
        for (const w of writes) {
          const k = rel(w.update.name);
          if (w.currentDocument?.exists === false && docs.has(k)) return new Response('{}', { status: 409 });
          const cur = { ...(docs.get(k) || {}) };
          Object.assign(cur, fieldsToObj(w.update.fields));
          for (const t of w.updateTransforms || []) cur[t.fieldPath] = (cur[t.fieldPath] || 0) + Number(t.increment.integerValue);
          docs.set(k, cur);
        }
        return ok({});
      }
      const k = rel(path);
      if (docs.has(k)) return ok({ name: path, fields: objToFields(docs.get(k)) });
      const kids = [...docs.keys()].filter((d) => d.startsWith(`${k}/`) && !d.slice(k.length + 1).includes('/'));
      if (kids.length) return ok({ documents: kids.map((d) => ({ name: `${root}/${d}` })) });
      return new Response('{}', { status: 404 });
    }
    throw new Error(`réseau inattendu ${url}`);
  };
  return { docs, checkouts };
}

const env = {
  CHARGILY_SECRET_KEY: 'test_sk_abc',
  FIREBASE_PROJECT_ID: 'caraudit365',
  FIREBASE_SERVICE_ACCOUNT: JSON.stringify({ client_email: 'sa@x', private_key: pem }),
};
const call = async (path, { body, token, headers = {}, raw } = {}) => {
  const res = await worker.fetch(new Request(`https://api.test${path}`, {
    method: body !== undefined || raw ? 'POST' : 'GET',
    headers: { ...(token ? { authorization: `Bearer ${token}` } : {}), ...headers },
    body: raw ?? (body !== undefined ? JSON.stringify(body) : undefined),
  }), env);
  return { status: res.status, data: await res.json() };
};

test('parcours complet : paiement, webhook, déblocage', async () => {
  const w = fakeWorld();
  const tok = await idToken(goodClaims('u1'));

  assert.equal((await call('/me')).status, 401);
  assert.equal((await call('/checkout', { body: { reports: 3 }, token: tok })).status, 400);

  const co = await call('/checkout', { body: { reports: 2, method: 'cib', locale: 'ar' }, token: tok });
  assert.equal(co.status, 200);
  assert.equal(co.data.amount, 9000);
  const sent = w.checkouts.get(co.data.id);
  assert.equal(sent.metadata.uid, 'u1');
  assert.equal(sent.webhook_endpoint, 'https://api.test/webhook');

  // Pas encore payé
  let v = await call('/verify', { body: { id: co.data.id }, token: tok });
  assert.equal(v.data.status, 'pending');
  assert.equal(v.data.credits, 0);

  // Webhook mal signé
  w.checkouts.get(co.data.id).status = 'paid';
  const raw = JSON.stringify({ type: 'checkout.paid', data: { id: co.data.id } });
  assert.equal((await call('/webhook', { raw, headers: { signature: 'bad' } })).status, 403);

  // Webhook correct, puis rejoué : crédité une seule fois
  const sig = await chargilySignature(raw, env.CHARGILY_SECRET_KEY);
  assert.equal((await call('/webhook', { raw, headers: { signature: sig } })).status, 200);
  assert.equal((await call('/webhook', { raw, headers: { signature: sig } })).status, 200);
  v = await call('/verify', { body: { id: co.data.id }, token: tok });
  assert.equal(v.data.credits, 2);

  // Un autre utilisateur ne peut pas lire ce paiement
  const other = await idToken(goodClaims('u2'));
  assert.equal((await call('/verify', { body: { id: co.data.id }, token: other })).status, 403);

  // Déblocages
  const vin = 'VF1BB05CF26012345';
  let u = await call('/unlock', { body: { vin }, token: tok });
  assert.deepEqual([u.data.ok, u.data.already, u.data.credits], [true, false, 1]);
  u = await call('/unlock', { body: { vin }, token: tok });
  assert.deepEqual([u.data.already, u.data.credits], [true, 1]);
  u = await call('/unlock', { body: { vin: 'WVWZZZ1JZXW000001' }, token: tok });
  assert.equal(u.data.credits, 0);
  assert.equal((await call('/unlock', { body: { vin: 'JN1BAAB10Z0000001' }, token: tok })).status, 402);
  assert.equal((await call('/unlock', { body: { vin: 'abc' }, token: tok })).status, 400);

  const me = await call('/me', { token: tok });
  assert.equal(me.data.credits, 0);
  assert.deepEqual(me.data.unlocked.sort(), [vin, 'WVWZZZ1JZXW000001'].sort());
});

test('montant trafiqué : pas de crédit', async () => {
  const w = fakeWorld();
  const tok = await idToken(goodClaims('u9'));
  const co = await call('/checkout', { body: { reports: 5 }, token: tok });
  const c = w.checkouts.get(co.data.id);
  c.status = 'paid';
  c.amount = 100;
  const v = await call('/verify', { body: { id: co.data.id }, token: tok });
  assert.equal(v.data.credits, 0);
});

// ------------------------------------------------------- médias (R2)
function fakeBucket() {
  const m = new Map();
  return {
    m,
    async put(k, v, o) { m.set(k, { body: new Uint8Array(v), ...o }); },
    async get(k) {
      const o = m.get(k);
      return o ? { body: o.body, httpMetadata: o.httpMetadata, customMetadata: o.customMetadata } : null;
    },
    async delete(k) { m.delete(k); },
  };
}

test('médias : envoi, empreinte, accès privé, suppression', async () => {
  const w = fakeWorld();
  const bucket = fakeBucket();
  const menv = { ...env, MEDIA: bucket };
  const t1 = await idToken(goodClaims('u1'));
  const t2 = await idToken(goodClaims('u2'));
  const vin = 'VF1BB05CF26012345';
  const bytes = new TextEncoder().encode('photo-test-123');
  const put = (q, tok, body = bytes, e = menv) => worker.fetch(new Request(`https://api.test/media?${q}`, {
    method: 'PUT', headers: { authorization: `Bearer ${tok}`, 'content-type': 'application/octet-stream' }, body,
  }), e);
  const get = (key, tok, method = 'GET') => worker.fetch(new Request(
    `https://api.test/media/${encodeURIComponent(key)}`, { method, headers: { authorization: `Bearer ${tok}` } }), menv);

  assert.equal((await put(`vin=${vin}&entry=e1&ext=jpg`, t1, bytes, env)).status, 503);
  assert.equal((await put(`vin=${vin}&entry=e1&ext=exe`, t1)).status, 400);
  assert.equal((await put(`vin=BAD&entry=e1&ext=jpg`, t1)).status, 400);
  assert.equal((await put(`vin=${vin}&entry=../x&ext=jpg`, t1)).status, 400);
  assert.equal((await put(`vin=${vin}&entry=e1&ext=jpg`, t1, new Uint8Array(11 * 1024 * 1024))).status, 413);

  const r = await put(`vin=${vin}&entry=e1&ext=jpg&source=live&phase=before`, t1);
  assert.equal(r.status, 200);
  const up = await r.json();
  const expected = [...new Uint8Array(await crypto.subtle.digest('SHA-256', bytes))]
    .map((b) => b.toString(16).padStart(2, '0')).join('');
  assert.equal(up.sha256, expected);
  assert.equal(up.kind, 'photo');
  assert.ok(up.key.startsWith(`m/u1/${vin}/e1/${expected.slice(0, 16)}-`));
  const stored = bucket.m.get(up.key);
  assert.equal(stored.customMetadata.source, 'live');
  assert.equal(stored.customMetadata.phase, 'before');
  assert.equal(stored.httpMetadata.contentType, 'image/jpeg');

  const g = await get(up.key, t1);
  assert.equal(g.status, 200);
  assert.equal(g.headers.get('x-sha256'), expected);
  assert.equal(new TextDecoder().decode(await g.arrayBuffer()), 'photo-test-123');

  assert.equal((await get(up.key, t2)).status, 403);          // autre utilisateur
  w.docs.set('admins/u2', { at: 1 });
  assert.equal((await get(up.key, t2)).status, 200);          // administrateur
  assert.equal((await get(up.key, t2, 'DELETE')).status, 403); // seul l'auteur supprime
  assert.equal((await get('m/../secret', t1)).status, 400);
  assert.equal((await get(up.key, t1, 'DELETE')).status, 200);
  assert.equal(bucket.m.size, 0);
});

test('base partagée : photo floutée classée par marque/modèle', async () => {
  const w = fakeWorld();
  const bucket = fakeBucket();
  const menv = { ...env, MEDIA: bucket };
  const t1 = await idToken(goodClaims('u1'));
  const t2 = await idToken(goodClaims('u2'));
  const bytes = new TextEncoder().encode('jpeg-floute');
  const put = (q, tok) => worker.fetch(new Request(`https://api.test/catalog?${q}`, {
    method: 'PUT', headers: { authorization: `Bearer ${tok}`, 'content-type': 'application/octet-stream' }, body: bytes,
  }), menv);
  const call = (key, tok, method = 'GET') => worker.fetch(new Request(
    `https://api.test/media/${encodeURIComponent(key)}`, { method, headers: { authorization: `Bearer ${tok}` } }), menv);

  assert.equal((await put('make=Renault&model=clio&ext=jpg', t1)).status, 400);
  assert.equal((await put('make=renault&model=../x&ext=jpg', t1)).status, 400);
  assert.equal((await put('make=renault&model=clio&ext=png', t1)).status, 400);
  const r = await put('make=renault&model=clio&ext=jpg', t1);
  assert.equal(r.status, 200);
  const up = await r.json();
  assert.ok(up.key.startsWith('c/renault/clio/'));
  assert.ok(!up.key.includes('u1'));
  assert.equal(bucket.m.get(up.key).customMetadata.uid, 'u1');
  assert.equal((await call(up.key, t2)).status, 200);           // lisible par tous
  assert.equal((await call('c/../x', t2)).status, 400);
  assert.equal((await call(up.key, t2, 'DELETE')).status, 403); // pas l'auteur
  w.docs.set('admins/u2', { at: 1 });
  assert.equal((await call(up.key, t2, 'DELETE')).status, 200); // administrateur
  assert.equal(bucket.m.size, 0);
});

// ------------------------------------------------------- alerte SOS
function fakeListBucket() {
  const b = fakeBucket();
  b.list = async ({ prefix }) => ({ objects: [...b.m.keys()].filter((k) => k.startsWith(prefix)).map((key) => ({ key })) });
  const put = b.put;
  b.put = async (k, v, o) => put(k, typeof v === 'string' ? new TextEncoder().encode(v) : v, o);
  return b;
}

test('alerte SOS : envoi, page privée, photos, suppression, limite', async () => {
  fakeWorld();
  const bucket = fakeListBucket();
  const menv = { ...env, MEDIA: bucket };
  const t1 = await idToken(goodClaims('u1'));
  const t2 = await idToken(goodClaims('u2'));
  const jpg = new Uint8Array([0xff, 0xd8, 0xff, 0xe0, 1, 2, 3]);
  const send = (tok, { front = jpg, lat = '36.365', extra } = {}) => {
    const fd = new FormData();
    fd.set('at', '2026-12-12T14:00:00Z');
    if (lat) { fd.set('lat', lat); fd.set('lng', '6.6147'); fd.set('accuracy', '12'); }
    if (front) fd.set('front', new Blob([front], { type: 'image/jpeg' }), 'front.jpg');
    fd.set('back', new Blob([jpg], { type: 'image/jpeg' }), 'back.jpg');
    if (extra) extra(fd);
    return worker.fetch(new Request('https://api.test/sos', {
      method: 'POST', headers: tok ? { authorization: `Bearer ${tok}` } : {}, body: fd,
    }), menv);
  };
  const get = (path, e = menv) => worker.fetch(new Request(`https://api.test${path}`), e);

  assert.equal((await send(null)).status, 401);
  assert.equal((await send(t1, { front: new Uint8Array([1, 2, 3, 4]) })).status, 400);

  const r = await send(t1);
  assert.equal(r.status, 200);
  const { id, url } = await r.json();
  assert.match(id, /^[A-Za-z0-9_-]{22}$/);
  assert.equal(url, `https://api.test/s/${id}`);

  // Page publique (sans connexion) : position, numéros, photos, pas d'indexation.
  const page = await get(`/s/${id}`);
  assert.equal(page.status, 200);
  assert.equal(page.headers.get('x-robots-tag'), 'noindex, nofollow');
  const html = await page.text();
  assert.match(html, /maps\.google\.com\/\?q=36\.365000,6\.614700/);
  assert.match(html, /tel:14/);
  assert.match(html, new RegExp(`/s/${id}/front\\.jpg`));
  assert.doesNotMatch(html, /u1/);
  const photo = await get(`/s/${id}/back.jpg`);
  assert.equal(photo.status, 200);
  assert.equal(photo.headers.get('content-type'), 'image/jpeg');
  assert.equal((await get(`/s/${id}/meta.json`)).status, 404);
  assert.equal((await get('/s/AAAAAAAAAAAAAAAAAAAAAA')).status, 404);

  // Seul l'auteur supprime.
  const del = (tok) => worker.fetch(new Request(`https://api.test/sos/${id}`, {
    method: 'DELETE', headers: { authorization: `Bearer ${tok}` } }), menv);
  assert.equal((await del(t2)).status, 403);
  assert.equal((await del(t1)).status, 200);
  assert.equal((await get(`/s/${id}`)).status, 404);
  assert.equal((await get(`/s/${id}/front.jpg`)).status, 404);

  // Sans position : la page le dit.
  const r2 = await (await send(t1, { lat: null })).json();
  assert.match(await (await get(`/s/${r2.id}`)).text(), /Position indisponible/);

  // Expiration après 7 jours.
  const metaKey = `sos/${r2.id}/meta.json`;
  const meta = JSON.parse(new TextDecoder().decode(bucket.m.get(metaKey).body));
  meta.createdAt = new Date(Date.now() - 8 * 24 * 3600 * 1000).toISOString();
  await bucket.put(metaKey, JSON.stringify(meta));
  assert.equal((await get(`/s/${r2.id}`)).status, 404);
  assert.equal(bucket.m.has(`sos/${r2.id}/front.jpg`), false);

  // Limite : 5 alertes par heure.
  for (let i = 0; i < 3; i++) assert.equal((await send(t1)).status, 200);
  assert.equal((await send(t1)).status, 429);
  assert.equal((await send(t2)).status, 200);

  // Repères de plus de 7 jours : alerte supprimée au passage suivant.
  const old = await (await send(t2)).json();
  const marker = [...bucket.m.keys()].find((k) => k.endsWith(`-${old.id}`));
  bucket.m.set(marker.replace(/\/\d+-/, `/${Date.now() - 8 * 24 * 3600 * 1000}-`), bucket.m.get(marker));
  bucket.m.delete(marker);
  await send(t2);
  assert.equal(bucket.m.has(`sos/${old.id}/meta.json`), false);
});

test('alerte SOS appli fermée : clé d\'alerte', async () => {
  fakeWorld();
  const bucket = fakeListBucket();
  const menv = { ...env, MEDIA: bucket };
  const t1 = await idToken(goodClaims('u1'));
  const req = (path, method, headers = {}, body) => worker.fetch(new Request(`https://api.test${path}`, { method, headers, body }), menv);
  const jpg = new Uint8Array([0xff, 0xd8, 0xff, 0xe0, 9]);
  const form = () => { const fd = new FormData(); fd.set('front', new Blob([jpg]), 'front.jpg'); return fd; };

  assert.equal((await req('/sos/key', 'POST')).status, 401);
  const { key } = await (await req('/sos/key', 'POST', { authorization: `Bearer ${t1}` })).json();
  assert.match(key, /^[A-Za-z0-9_-]{43}$/);
  assert.equal([...bucket.m.keys()].some((k) => k.includes(key)), false); // seule l'empreinte est gardée

  assert.equal((await req('/sos', 'POST', { 'x-sos-key': 'A'.repeat(43) }, form())).status, 401);
  const r = await req('/sos', 'POST', { 'x-sos-key': key }, form());
  assert.equal(r.status, 200);
  const { id } = await r.json();
  assert.equal(JSON.parse(new TextDecoder().decode(bucket.m.get(`sos/${id}/meta.json`).body)).uid, 'u1');
  assert.equal((await req(`/sos/${id}`, 'DELETE', { 'x-sos-key': key })).status, 200);
  assert.equal(bucket.m.has(`sos/${id}/meta.json`), false);

  // Nouvelle clé : l'ancienne ne marche plus. Révocation.
  const k2 = (await (await req('/sos/key', 'POST', { authorization: `Bearer ${t1}` })).json()).key;
  assert.equal((await req('/sos', 'POST', { 'x-sos-key': key }, form())).status, 401);
  assert.equal((await req('/sos', 'POST', { 'x-sos-key': k2 }, form())).status, 200);
  await req('/sos/key', 'DELETE', { authorization: `Bearer ${t1}` });
  assert.equal((await req('/sos', 'POST', { 'x-sos-key': k2 }, form())).status, 401);
});

test('carnet : 3e véhicule payé 500 DA, +1 an, échéance cumulée', async () => {
  const w = fakeWorld();
  const tok = await idToken(goodClaims('g1'));
  assert.equal(GARAGE_PRICE, 500);
  const n = new Date('2026-12-12T00:00:00Z');
  assert.equal(extendGarageExpiry(null, n).toISOString(), '2027-12-12T00:00:00.000Z');
  assert.equal(extendGarageExpiry('2027-06-01T00:00:00Z', n).toISOString(), '2028-05-31T00:00:00.000Z');
  assert.equal(extendGarageExpiry('2020-01-01T00:00:00Z', n).toISOString(), '2027-12-12T00:00:00.000Z');

  assert.equal((await call('/garage/checkout', { body: { vin: 'abc' }, token: tok })).status, 400);
  const vin = 'VF1BB05CF26012345';
  const co = await call('/garage/checkout', { body: { vin: vin.toLowerCase(), method: 'cib' }, token: tok });
  assert.equal(co.status, 200);
  assert.equal(co.data.amount, 500);
  const sent = w.checkouts.get(co.data.id);
  assert.deepEqual(sent.metadata, { uid: 'g1', kind: 'garage', vin });

  sent.status = 'paid';
  let v = await call('/verify', { body: { id: co.data.id }, token: tok });
  assert.equal(v.data.kind, 'garage');
  assert.ok(v.data.expiresAt);
  const first = w.docs.get(`users/g1/vehicleSubs/${vin}`).expiresAt;
  // Rejoué : pas de 2e année gratuite
  v = await call('/verify', { body: { id: co.data.id }, token: tok });
  assert.equal(w.docs.get(`users/g1/vehicleSubs/${vin}`).expiresAt, first);
  assert.equal(w.docs.get('users/g1')?.credits, undefined);

  // Montant trafiqué : rien
  const co2 = await call('/garage/checkout', { body: { vin: 'WVWZZZ1JZXW000001' }, token: tok });
  const c2 = w.checkouts.get(co2.data.id);
  c2.status = 'paid';
  c2.amount = 50;
  await call('/verify', { body: { id: co2.data.id }, token: tok });
  assert.equal(w.docs.get('users/g1/vehicleSubs/WVWZZZ1JZXW000001'), undefined);
});

// ------------------------------------------- suppression du compte, pages
test('suppression du compte : données privées, médias, compte Auth', async () => {
  const root = 'projects/caraudit365/databases/(default)/documents';
  const docs = new Map([
    ['users/u1', { name: 'X' }],
    ['users/u1/garage/VF1EXEMPLE0000000', { plate: 'p' }],
    ['users/u1/expenses/e1', { amount: 1 }],
    ['users/u1/private/emergency', { phone: '+213555000000' }],
    ['users/u1/reports/VF1EXEMPLE0000000', { json: '{}' }],
    ['vehicles/VF1EXEMPLE0000000/maintenance/a', { uid: 'u1', status: 'approved' }],
    ['vehicles/VF1EXEMPLE0000000/maintenance/b', { uid: 'u1', status: 'pending' }],
    ['vehicles/VF1EXEMPLE0000000/maintenance/b/files/invoice', { uid: 'u1' }],
    ['vehicles/VF1EXEMPLE0000000/maintenance/c', { uid: 'u2', status: 'pending' }],
    ['catalog/k1', { uid: 'u1', key: 'c/renault/clio/k1.jpg' }],
    ['users/u2', { name: 'Y' }],
  ]);
  const rel = (n) => n.slice(root.length + 1);
  let authDeleted = null;
  globalThis.fetch = async (url, init = {}) => {
    const u = new URL(url);
    const ok = (d) => new Response(JSON.stringify(d), { status: 200 });
    if (u.href.startsWith('https://www.googleapis.com/service_accounts')) return ok({ keys: [jwk] });
    if (u.href === 'https://oauth2.googleapis.com/token') return ok({ access_token: 'tok' });
    if (u.host === 'identitytoolkit.googleapis.com') {
      authDeleted = JSON.parse(init.body).localId;
      return ok({});
    }
    const path = decodeURIComponent(u.pathname.replace('/v1/', ''));
    const children = (k) => [...docs.keys()].filter((d) => d.startsWith(`${k}/`));
    if (path.endsWith(':listCollectionIds')) {
      const k = rel(path.replace(':listCollectionIds', ''));
      const ids = new Set(children(k).map((d) => d.slice(k.length + 1).split('/')[0]));
      return ok({ collectionIds: [...ids] });
    }
    if (path.endsWith(':runQuery')) {
      const parent = path.replace(':runQuery', '');
      const k = parent === root ? '' : rel(parent);
      const q = JSON.parse(init.body).structuredQuery;
      const coll = q.from[0].collectionId;
      const uid = q.where.fieldFilter.value.stringValue;
      const pre = k ? `${k}/${coll}/` : `${coll}/`;
      const hits = [...docs.entries()].filter(([d, v]) =>
        d.startsWith(pre) && !d.slice(pre.length).includes('/') && v.uid === uid);
      return ok(hits.map(([d, v]) => ({ document: { name: `${root}/${d}`, fields: objToFields(v) } })));
    }
    if (path.endsWith(':commit')) {
      for (const w of JSON.parse(init.body).writes) {
        if (w.delete) docs.delete(rel(w.delete));
        else docs.set(rel(w.update.name), { ...docs.get(rel(w.update.name)), ...fieldsToObj(w.update.fields) });
      }
      return ok({});
    }
    const k = rel(path);
    const kids = children(k).filter((d) => !d.slice(k.length + 1).includes('/'));
    if (kids.length) return ok({ documents: kids.map((d) => ({ name: `${root}/${d}` })) });
    return new Response('{}', { status: 404 });
  };
  const files = new Map([
    ['m/u1/VF1EXEMPLE0000000/b/aaaa-1.jpg', 1], ['m/u2/VF1EXEMPLE0000000/c/bbbb-1.jpg', 1],
    ['c/renault/clio/k1.jpg', 1],
  ]);
  const bucket = {
    async list({ prefix }) { return { objects: [...files.keys()].filter((k) => k.startsWith(prefix)).map((key) => ({ key })), truncated: false }; },
    async delete(k) { for (const x of [].concat(k)) files.delete(x); },
    async get() { return null; },
  };
  const tok = await idToken(goodClaims('u1'));
  const res = await worker.fetch(new Request('https://api.test/account', {
    method: 'DELETE', headers: { authorization: `Bearer ${tok}` },
  }), { ...env, MEDIA: bucket });
  assert.equal(res.status, 200);
  assert.equal(authDeleted, 'u1');
  assert.deepEqual([...docs.keys()].sort(), [
    'users/u2',
    'vehicles/VF1EXEMPLE0000000/maintenance/a',
    'vehicles/VF1EXEMPLE0000000/maintenance/c',
  ]);
  assert.equal(docs.get('vehicles/VF1EXEMPLE0000000/maintenance/a').uid, 'compte-supprime');
  assert.deepEqual([...files.keys()], ['m/u2/VF1EXEMPLE0000000/c/bbbb-1.jpg']);

  const anon = await worker.fetch(new Request('https://api.test/account', { method: 'DELETE' }), env);
  assert.equal(anon.status, 401);
});

test('pages web : confidentialité en 4 langues, suppression du compte', async () => {
  for (const lang of ['fr', 'ar', 'en', 'zh']) {
    const r = await worker.fetch(new Request(`https://api.test/legal/privacy?lang=${lang}`), env);
    assert.equal(r.status, 200);
    assert.match(r.headers.get('content-type'), /text\/html/);
    const html = await r.text();
    assert.match(html, new RegExp(`lang="${lang}"`));
    assert.match(html, /dpo@caraudit365\.com/);
  }
  const d = await worker.fetch(new Request('https://api.test/account/delete'), env);
  assert.match(await d.text(), /Supprimer mon compte/);
  const t = await worker.fetch(new Request('https://api.test/legal/terms?lang=xx'), env);
  assert.match(await t.text(), /lang="fr"/);
});
