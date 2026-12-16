import test from 'node:test';
import assert from 'node:assert/strict';
import {
  b64url, chargilySignature, verifyChargilySignature, verifyFirebaseIdToken,
  normalizeVin, toFs, fromFs, fieldsToObj, objToFields, signServiceJwt, OFFERS, enc, GARAGE_PRICE, extendGarageExpiry, PRO_PRICE, extendExpiry, commissionOf, cleanShipping, boostPrice,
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
  const pushes = [];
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
    if (u.host === 'fcm.googleapis.com') {
      pushes.push(JSON.parse(init.body).message);
      return ok({ name: 'm1' });
    }
    if (u.host === 'rtc.live.cloudflare.com') {
      assert.equal(init.headers.authorization, 'Bearer turn_tok');
      return ok({ iceServers: [{ urls: ['stun:stun.cloudflare.com:3478'] }, { urls: ['turn:turn.cloudflare.com:3478?transport=udp', 'javascript:x'], username: 'u', credential: 'c' }] });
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
  return { docs, checkouts, pushes };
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
    async put(k, v, o) { m.set(k, { body: typeof v === 'string' ? enc.encode(v) : new Uint8Array(v), ...o }); },
    async get(k) {
      const o = m.get(k);
      return o ? { body: o.body, httpMetadata: o.httpMetadata, customMetadata: o.customMetadata, text: async () => new TextDecoder().decode(o.body) } : null;
    },
    async delete(k) { m.delete(k); },
    async list({ prefix = '', limit = 1000 } = {}) {
      return { objects: [...m.keys()].filter((k) => k.startsWith(prefix)).slice(0, limit).map((key) => ({ key })) };
    },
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

test('carnet : un abonnement 500 DA couvre 2 véhicules', async () => {
  const w = fakeWorld();
  const tok = await idToken(goodClaims('g2'));
  const a = 'VF1BB05CF26012345', b = 'WVWZZZ1JZXW000001';
  assert.equal((await call('/garage/checkout', { body: { vins: [a, b, 'VF1BB05CF26012346'] }, token: tok })).status, 400);
  assert.equal((await call('/garage/checkout', { body: { vins: [a, 'x'] }, token: tok })).status, 400);
  const co = await call('/garage/checkout', { body: { vins: [a.toLowerCase(), b] }, token: tok });
  assert.equal(co.status, 200);
  assert.equal(co.data.amount, 500);
  const sent = w.checkouts.get(co.data.id);
  assert.deepEqual(sent.metadata, { uid: 'g2', kind: 'garage', vin: a, vin2: b });
  sent.status = 'paid';
  const v = await call('/verify', { body: { id: co.data.id }, token: tok });
  assert.ok(v.data.expiresAt);
  assert.ok(w.docs.get(`users/g2/vehicleSubs/${a}`).expiresAt);
  assert.ok(w.docs.get(`users/g2/vehicleSubs/${b}`).expiresAt);
  // Même VIN deux fois : un seul véhicule.
  const co2 = await call('/garage/checkout', { body: { vins: [a, a] }, token: tok });
  assert.deepEqual(w.checkouts.get(co2.data.id).metadata, { uid: 'g2', kind: 'garage', vin: a });
});

test('messagerie : médias chiffrés réservés aux participants', async () => {
  const w = fakeWorld();
  const bucket = fakeBucket();
  const menv = { ...env, MEDIA: bucket };
  const t1 = await idToken(goodClaims('u1'));
  const t2 = await idToken(goodClaims('u2'));
  const t3 = await idToken(goodClaims('u3'));
  w.docs.set('market_threads/L1_u1', { participants: ['u1', 'u2'] });
  const bytes = new Uint8Array([1, 2, 3, 4, 5, 6, 7, 8]);
  const put = (q, tok, body = bytes) => worker.fetch(new Request(`https://api.test/chat?${q}`, {
    method: 'PUT', headers: { authorization: `Bearer ${tok}`, 'content-type': 'application/octet-stream' }, body,
  }), menv);
  const get = (key, tok) => worker.fetch(new Request(
    `https://api.test/chat/${encodeURIComponent(key)}`, { headers: { authorization: `Bearer ${tok}` } }), menv);

  assert.equal((await put('thread=../x', t1)).status, 400);
  assert.equal((await put('thread=L1_u1', t3)).status, 403);
  assert.equal((await put('thread=L9_u1', t1)).status, 403);
  const r = await put('thread=L1_u1', t1);
  assert.equal(r.status, 200);
  const up = await r.json();
  assert.ok(up.key.startsWith('x/L1_u1/'));
  const g = await get(up.key, t2);
  assert.equal(g.status, 200);
  assert.deepEqual([...new Uint8Array(await g.arrayBuffer())], [...bytes]);
  assert.equal((await get(up.key, t3)).status, 403);
  assert.equal((await get('x/../y', t1)).status, 400);
});

test('compte pro : documents privés, abonnement 5000 DA / 30 jours', async () => {
  const w = fakeWorld();
  const bucket = fakeBucket();
  const menv = { ...env, MEDIA: bucket };
  const tp = await idToken(goodClaims('p1'));
  const tx = await idToken(goodClaims('x9'));
  const ta = await idToken(goodClaims('ad'));
  w.docs.set('admins/ad', { at: 1 });
  const pdf = new TextEncoder().encode('%PDF-1.4 registre');
  const jpg = new Uint8Array([0xff, 0xd8, 0xff, 0xe0, 1, 2, 3]);
  const req = (path, tok, init = {}) => worker.fetch(new Request(`https://api.test${path}`, {
    ...init, headers: { authorization: `Bearer ${tok}`, ...(init.headers || {}) },
  }), menv);

  assert.equal((await req('/pro/doc?kind=rc&ext=pdf', tp, { method: 'PUT', body: jpg })).status, 400);
  assert.equal((await req('/pro/doc?kind=xx&ext=pdf', tp, { method: 'PUT', body: pdf })).status, 400);
  const r = await req('/pro/doc?kind=rc&ext=pdf', tp, { method: 'PUT', body: pdf });
  assert.equal(r.status, 200);
  const { key } = await r.json();
  assert.ok(key.startsWith('pro/p1/rc-'));
  const path = `/pro/doc/${encodeURIComponent(key)}`;
  assert.equal((await req(path, tp)).status, 200);
  assert.equal((await req(path, ta)).status, 200);
  assert.equal((await req(path, tx)).status, 403);

  // Paiement refusé sans documents ou si la demande est refusée ; dès
  // l'envoi des documents (« pending »), paiement immédiat.
  assert.equal((await call('/pro/checkout', { body: {}, token: tp })).status, 403);
  w.docs.set('market_pro/p1', { status: 'rejected' });
  assert.equal((await call('/pro/checkout', { body: {}, token: tp })).status, 403);
  w.docs.set('market_pro/p1', { status: 'pending' });
  const co = await call('/pro/checkout', { body: { method: 'edahabia' }, token: tp });
  assert.equal(co.status, 200);
  assert.equal(co.data.amount, PRO_PRICE);
  assert.equal(PRO_PRICE, 5000);
  const c = w.checkouts.get(co.data.id);
  assert.deepEqual(c.metadata, { uid: 'p1', kind: 'pro' });
  c.status = 'paid';
  const v = await call('/verify', { body: { id: co.data.id }, token: tp });
  assert.equal(v.data.kind, 'pro');
  const until = new Date(w.docs.get('market_pro/p1').paidUntil);
  assert.ok(Math.abs(until - Date.now() - 30 * 86400000) < 60000);
  assert.equal(w.docs.get('market_pro/p1').status, 'pending');
  await call('/verify', { body: { id: co.data.id }, token: tp });
  assert.equal(new Date(w.docs.get('market_pro/p1').paidUntil).getTime(), until.getTime());
  const n = new Date('2026-12-12T00:00:00Z');
  assert.equal(extendExpiry('2026-12-20T00:00:00Z', 30, n).toISOString(), '2027-01-19T00:00:00.000Z');

  // Photos d'annonces : JPEG seulement, visibles par les connectés.
  assert.equal((await req('/mp/photo', tp, { method: 'PUT', body: pdf })).status, 400);
  const ph = await (await req('/mp/photo', tp, { method: 'PUT', body: jpg })).json();
  assert.ok(ph.key.startsWith('mp/p1/'));
  assert.equal((await req(`/${ph.key}`, tx)).status, 200);
  assert.equal((await req(`/${ph.key}`, tx, { method: 'DELETE' })).status, 403);
  const mp4 = new Uint8Array([0, 0, 0, 24, 0x66, 0x74, 0x79, 0x70, 0x6d, 0x70, 0x34, 0x32, 0, 0]);
  assert.equal((await req('/mp/video', tp, { method: 'PUT', body: jpg })).status, 400);
  const vd = await (await req('/mp/video', tp, { method: 'PUT', body: mp4 })).json();
  assert.ok(vd.key.endsWith('.mp4'));
  const gv = await req(`/${vd.key}`, tx);
  assert.equal(gv.headers.get('content-type'), 'video/mp4');
  assert.equal((await req(`/${vd.key}`, tp, { method: 'DELETE' })).status, 200);
});

test('achat de pièce : paiement sur la plateforme, commission, anonymat, livraison', async () => {
  const w = fakeWorld();
  const tb = await idToken(goodClaims('b1'));
  const ts = await idToken(goodClaims('s1'));
  const tc = await idToken(goodClaims('c1'));
  assert.deepEqual(commissionOf('spareParts', 10000), { rate: 5, amount: 500 });
  assert.deepEqual(commissionOf('tyres', 10000), { rate: 3, amount: 300 });
  assert.equal(commissionOf('voiture', 10000), null);
  assert.equal(cleanShipping('home', { name: 'Ali', phone: '0555 12 34 56', wilaya: 'Oran' }), null);
  assert.equal(cleanShipping('stopdesk', { name: 'Ali', phone: '+213555123456', wilaya: 'Oran', stopdesk: 'Bir El Djir' }).phone, '0555123456');

  w.docs.set('market_parts/P1', {
    ownerUid: 's1', status: 'published', title: 'Rétroviseur Clio 4', price: 8000,
    category: 'spareParts', homeFee: 700, stopDeskFee: 400, photos: [],
  });
  w.docs.set('market_parts/P1/private/contact', { name: 'Karim', phone: '0661000000' });
  const ship = { name: 'Luka B', phone: '0555123456', wilaya: 'Constantine', commune: 'El Khroub', address: 'Cité 500 logts' };

  assert.equal((await call('/order/checkout', { body: { partId: 'P1', delivery: 'home', shipping: ship }, token: ts })).status, 400);
  assert.equal((await call('/order/checkout', { body: { partId: 'P1', delivery: 'drone', shipping: ship }, token: tb })).status, 400);
  assert.equal((await call('/order/checkout', { body: { partId: 'P1', delivery: 'home', shipping: { ...ship, phone: '12' } }, token: tb })).status, 400);
  const co = await call('/order/checkout', { body: { partId: 'P1', delivery: 'home', shipping: ship, method: 'cib' }, token: tb });
  assert.equal(co.status, 200);
  assert.equal(co.data.amount, 8700);
  const o = w.docs.get(`market_orders/${co.data.orderId}`);
  assert.equal(o.status, 'awaitingPayment');
  assert.equal(o.commission, 400);
  assert.equal(o.sellerNet, 8000 - 400 + 700);
  assert.equal(o.sellerContact, undefined);
  assert.equal(w.docs.get('market_threads/P1_b1'), undefined);

  // Un 2e acheteur commande aussi, mais paie après le premier.
  const co2 = await call('/order/checkout', { body: { partId: 'P1', delivery: 'stopdesk', shipping: { ...ship, stopdesk: 'Yalidine Khroub' } }, token: tc });
  assert.equal(co2.data.amount, 8400);

  w.checkouts.get(co.data.id).status = 'paid';
  const v = await call('/verify', { body: { id: co.data.id }, token: tb });
  assert.equal(v.data.order, 'paid');
  const paid = w.docs.get(`market_orders/${co.data.orderId}`);
  assert.deepEqual(paid.sellerContact, { name: 'Karim', phone: '0661000000' });
  assert.equal(w.docs.get('market_parts/P1').status, 'sold');
  assert.deepEqual(w.docs.get('market_threads/P1_b1').participants, ['b1', 's1']);
  assert.equal(w.docs.get('market_threads/P1_b1').kind, 'part');

  w.checkouts.get(co2.data.id).status = 'paid';
  await call('/verify', { body: { id: co2.data.id }, token: tc });
  assert.equal(w.docs.get(`market_orders/${co2.data.orderId}`).status, 'refundDue');
  assert.equal(w.docs.get('market_threads/P1_c1'), undefined);
  // Nouvelle commande impossible : article vendu.
  assert.equal((await call('/order/checkout', { body: { partId: 'P1', delivery: 'home', shipping: ship }, token: tc })).status, 409);
});

test('page d\'invitation publique', async () => {
  const r = await worker.fetch(new Request('https://api.test/i/ABC123'), { ...env, DOWNLOAD_URL: 'https://x.test/app' });
  assert.equal(r.status, 200);
  const h = await r.text();
  assert.ok(h.includes('ABC123') && h.includes('https://x.test/app'));
  const bad = await worker.fetch(new Request('https://api.test/i/<script>'), env);
  assert.notEqual(bad.status, 200);
});

test('appels : serveurs ICE (STUN seul ou relais TURN Cloudflare)', async () => {
  fakeWorld();
  const tok = await idToken(goodClaims('u1'));
  assert.equal((await call('/turn')).status, 401);
  const a = await call('/turn', { token: tok });
  assert.equal(a.status, 200);
  assert.equal(a.data.turn, false);
  assert.ok(a.data.iceServers[0].urls[0].startsWith('stun:'));
  env.TURN_KEY_ID = 'k1';
  env.TURN_KEY_API_TOKEN = 'turn_tok';
  try {
    const b = await call('/turn', { token: tok });
    assert.equal(b.data.turn, true);
    assert.deepEqual(b.data.iceServers[1], { urls: ['turn:turn.cloudflare.com:3478?transport=udp'], username: 'u', credential: 'c' });
  } finally {
    delete env.TURN_KEY_ID;
    delete env.TURN_KEY_API_TOKEN;
  }
});

test('notifications push : seulement pour un événement réel', async () => {
  const w = fakeWorld();
  const ta = await idToken(goodClaims('a'));
  const tb = await idToken(goodClaims('b'));
  w.docs.set('push_tokens/b', { tokens: ['tokB'], lang: 'ar' });
  w.docs.set('push_tokens/a', { tokens: ['tokA'], lang: 'fr' });
  w.docs.set('market_threads/dm_a_b', { participants: ['a', 'b'], names: { a: 'Amine', b: 'Luka' }, lastFrom: 'a' });
  const r = await call('/push', { body: { kind: 'message', ref: 'dm_a_b' }, token: ta });
  assert.equal(r.status, 200);
  assert.equal(r.data.sent, 1);
  assert.equal(w.pushes[0].token, 'tokB');
  assert.equal(w.pushes[0].notification.title, 'Amine');
  assert.equal(w.pushes[0].notification.body, 'رسالة مشفّرة جديدة');
  // b n'a pas écrit le dernier message : refusé (pas de fausse notification).
  assert.equal((await call('/push', { body: { kind: 'message', ref: 'dm_a_b' }, token: tb })).status, 403);
  // Appel vidéo qui sonne.
  w.docs.set('calls/c1', { caller: 'b', callee: 'a', callerName: 'Luka', video: true, status: 'ringing' });
  assert.equal((await call('/push', { body: { kind: 'call', ref: 'c1' }, token: ta })).status, 403);
  await call('/push', { body: { kind: 'call', ref: 'c1' }, token: tb });
  const last = w.pushes.at(-1);
  assert.equal(last.token, 'tokA');
  // Appel : message data seul, affiché en plein écran par le téléphone.
  assert.equal(last.notification, undefined);
  assert.equal(last.data.title, 'Appel vidéo de Luka');
  assert.equal(last.data.kind, 'call_video');
  assert.equal(last.android.ttl, '45s');
  assert.equal(last.data.kind, 'call_video');
  // Demande d'ami puis acceptation.
  w.docs.set('friends/a_b', { from: 'a', to: 'b', fromName: 'Amine', toName: 'Luka', status: 'pending' });
  assert.equal((await call('/push', { body: { kind: 'friend_ok', ref: 'a_b' }, token: tb })).status, 403);
  assert.equal((await call('/push', { body: { kind: 'friend', ref: 'a_b' }, token: ta })).status, 200);
  assert.equal(w.pushes.at(-1).notification.title, 'طلب صداقة');
  assert.equal((await call('/push', { body: { kind: 'nope', ref: 'a_b' }, token: ta })).status, 400);
  assert.equal((await call('/push', { body: { kind: 'friend', ref: '../x' }, token: ta })).status, 400);
});

test('boost : 200/500/1000/3000 DA, -20 % pro, publication à moi et en ligne', async () => {
  const w = fakeWorld();
  const tu = await idToken(goodClaims('u1'));
  const tx = await idToken(goodClaims('x9'));
  assert.deepEqual([1, 3, 7, 30].map((d) => boostPrice(d, false)), [200, 500, 1000, 3000]);
  assert.deepEqual([1, 3, 7, 30].map((d) => boostPrice(d, true)), [160, 400, 800, 2400]);
  assert.equal(boostPrice(2, false), 0);
  w.docs.set('market_reels/r1', { ownerUid: 'u1', status: 'published' });
  w.docs.set('market_listings/c1', { ownerUid: 'u1', status: 'awaitingVerification' });
  assert.equal((await call('/boost/checkout', { body: { target: 'reel', id: 'r1', days: 2 }, token: tu })).status, 400);
  assert.equal((await call('/boost/checkout', { body: { target: 'xx', id: 'r1', days: 1 }, token: tu })).status, 400);
  assert.equal((await call('/boost/checkout', { body: { target: 'reel', id: 'r1', days: 1 }, token: tx })).status, 403);
  assert.equal((await call('/boost/checkout', { body: { target: 'car', id: 'c1', days: 1 }, token: tu })).status, 409);
  assert.equal((await call('/boost/checkout', { body: { target: 'reel', id: 'nope', days: 1 }, token: tu })).status, 404);
  const co = await call('/boost/checkout', { body: { target: 'reel', id: 'r1', days: 7 }, token: tu });
  assert.equal(co.status, 200);
  assert.equal(co.data.amount, 1000);
  const c = w.checkouts.get(co.data.id);
  c.status = 'paid';
  const v = await call('/verify', { body: { id: co.data.id }, token: tu });
  assert.equal(v.data.kind, 'boost');
  const until = new Date(w.docs.get('market_reels/r1').boostUntil);
  assert.ok(Math.abs(until - Date.now() - 7 * 86400000) < 60000);
  await call('/verify', { body: { id: co.data.id }, token: tu });
  assert.equal(new Date(w.docs.get('market_reels/r1').boostUntil).getTime(), until.getTime());
  // Pro abonné : -20 %, et le boost se cumule.
  w.docs.set('market_pro/u1', { status: 'approved', paidUntil: new Date(Date.now() + 86400000) });
  const co2 = await call('/boost/checkout', { body: { target: 'reel', id: 'r1', days: 1 }, token: tu });
  assert.equal(co2.data.amount, 160);
  w.checkouts.get(co2.data.id).status = 'paid';
  await call('/verify', { body: { id: co2.data.id }, token: tu });
  assert.equal(new Date(w.docs.get('market_reels/r1').boostUntil).getTime(), until.getTime() + 86400000);
  // Montant trafiqué : rien.
  const co3 = await call('/boost/checkout', { body: { target: 'reel', id: 'r1', days: 30 }, token: tu });
  const c3 = w.checkouts.get(co3.data.id);
  c3.status = 'paid'; c3.amount = 10;
  await call('/verify', { body: { id: co3.data.id }, token: tu });
  assert.equal(new Date(w.docs.get('market_reels/r1').boostUntil).getTime(), until.getTime() + 86400000);
});

test('plaques étrangères : RegCheck via le serveur, limite par jour', async () => {
  fakeWorld();
  const inner = globalThis.fetch;
  const seen = [];
  globalThis.fetch = async (url, init = {}) => {
    if (String(url).startsWith('https://www.regcheck.org.uk/')) {
      seen.push([String(url), init.headers.authorization]);
      return new Response('{"Description":"RENAULT CLIO","VechileIdentificationNumber":"VF1RFB00X12345678"}', { status: 200 });
    }
    return inner(url, init);
  };
  const tok = await idToken(goodClaims('u1'));
  const get = (path, e) => worker.fetch(new Request(`https://api.test${path}`, { headers: { authorization: `Bearer ${tok}` } }), e);
  assert.equal((await worker.fetch(new Request('https://api.test/plate/CheckFrance/HG647QY'), env)).status, 401);
  assert.equal((await get('/plate/CheckFrance/HG647QY', env)).status, 503);
  const penv = { ...env, MEDIA: fakeBucket(), REGCHECK_USERNAME: 'luka', REGCHECK_API_KEY: 'k' };
  assert.equal((await get('/plate/Evil/HG647QY', penv)).status, 400);
  assert.equal((await get('/plate/CheckFrance/HG-647', penv)).status, 400);
  const r = await get('/plate/CheckUSA/jxv7422/pa', penv);
  assert.equal(r.status, 200);
  assert.match(await r.text(), /RENAULT/);
  assert.equal(seen[0][0], 'https://www.regcheck.org.uk/api/json.aspx/CheckUSA/jxv7422/pa');
  assert.equal(seen[0][1], `Basic ${btoa('luka:k')}`);
  for (let i = 1; i < 20; i++) await get('/plate/CheckFrance/HG647QY', penv);
  assert.equal((await get('/plate/CheckFrance/HG647QY', penv)).status, 429);
});

test('plaques étrangères : CarsXE en premier, RegCheck en secours', async () => {
  fakeWorld();
  const inner = globalThis.fetch;
  const calls = [];
  globalThis.fetch = async (url, init = {}) => {
    const u = String(url);
    if (u.startsWith('https://api.carsxe.com/')) {
      calls.push(u);
      const q = new URL(u).searchParams;
      if (q.get('plate') === 'HG647QY') return new Response(JSON.stringify({ success: true, vin: 'VF1RFB00X12345678', make: 'Renault', model: 'Clio', year: 2019 }), { status: 200 });
      return new Response(JSON.stringify({ success: false, message: 'not found' }), { status: 404 });
    }
    if (u.startsWith('https://www.regcheck.org.uk/')) { calls.push(u); return new Response('{"Description":"FORD"}', { status: 200 }); }
    return inner(url, init);
  };
  const tok = await idToken(goodClaims('u2'));
  const get = (path, e) => worker.fetch(new Request(`https://api.test${path}`, { headers: { authorization: `Bearer ${tok}` } }), e);
  const xenv = { ...env, MEDIA: fakeBucket(), CARSXE_KEY: 'cx' };
  const a = await get('/plate/CheckFrance/HG647QY', xenv);
  assert.equal(a.status, 200);
  const d = await a.json();
  assert.equal(d.VechileIdentificationNumber, 'VF1RFB00X12345678');
  assert.equal(d.CarMake, 'Renault');
  assert.match(calls[0], /country=FR/);
  await get('/plate/CheckUSA/JXV7422/PA', xenv);
  assert.match(calls.at(-1), /plate=JXV7422&country=US&state=PA/);
  assert.equal((await get('/plate/CheckSpain/1234BCD', xenv)).status, 404);
  const both = { ...xenv, REGCHECK_USERNAME: 'l', REGCHECK_API_KEY: 'k' };
  const b = await get('/plate/CheckSpain/1234BCD', both);
  assert.equal(b.status, 200);
  assert.match(calls.at(-1), /regcheck/);
  globalThis.fetch = inner;
});

test('plaques étrangères : MyCarPlate quand CarsXE ne trouve pas', async () => {
  fakeWorld();
  const inner = globalThis.fetch;
  let hdr = '';
  globalThis.fetch = async (url, init = {}) => {
    const u = String(url);
    if (u.startsWith('https://api.carsxe.com/')) return new Response('{"success":false}', { status: 404 });
    if (u.startsWith('https://mycarplate.online/')) {
      hdr = init.headers['x-api-key'];
      return new Response(JSON.stringify({ data: { vehicle: { brand: 'Volkswagen', model: 'Golf', vin: 'WVWZZZAUZKW123456' } } }), { status: 200 });
    }
    return inner(url, init);
  };
  const tok = await idToken(goodClaims('u3'));
  const r = await worker.fetch(new Request('https://api.test/plate/CheckNetherlands/G243XP', { headers: { authorization: `Bearer ${tok}` } }),
    { ...env, MEDIA: fakeBucket(), CARSXE_KEY: 'cx', MYCARPLATE_KEY: 'mk' });
  assert.equal(r.status, 200);
  const d = await r.json();
  assert.equal(d.VechileIdentificationNumber, 'WVWZZZAUZKW123456');
  assert.equal(d.CarMake, 'Volkswagen');
  assert.equal(hdr, 'mk');
  globalThis.fetch = inner;
});

test('plaques étrangères : CarAPI (jeton de connexion puis recherche)', async () => {
  fakeWorld();
  const inner = globalThis.fetch;
  const seen = [];
  const jwt = `x.${btoa(JSON.stringify({ exp: Math.floor(Date.now() / 1000) + 3600 }))}.y`;
  globalThis.fetch = async (url, init = {}) => {
    const u = String(url);
    if (u === 'https://carapi.app/api/auth/login') { seen.push(JSON.parse(init.body)); return new Response(jwt, { status: 200 }); }
    if (u.startsWith('https://carapi.app/api/license-plate')) {
      seen.push([u, init.headers.authorization]);
      return new Response(JSON.stringify({ year: 2018, make: 'Honda', model: 'Civic', vin: '2HGFC2F59JH123456' }), { status: 200 });
    }
    return inner(url, init);
  };
  const tok = await idToken(goodClaims('u4'));
  const r = await worker.fetch(new Request('https://api.test/plate/CheckUSA/830UNL/ny', { headers: { authorization: `Bearer ${tok}` } }),
    { ...env, MEDIA: fakeBucket(), CARAPI_APP_TOKEN: 't', CARAPI_APP_SECRET: 's' });
  assert.equal(r.status, 200);
  assert.equal((await r.json()).VechileIdentificationNumber, '2HGFC2F59JH123456');
  assert.deepEqual(seen[0], { api_token: 't', api_secret: 's' });
  assert.equal(seen[1][0], 'https://carapi.app/api/license-plate?country_code=US&lookup=830UNL&region=ny');
  assert.equal(seen[1][1], `Bearer ${jwt}`);
  globalThis.fetch = inner;
});

test('plaques étrangères : VinAudit pour les États-Unis', async () => {
  fakeWorld();
  const inner = globalThis.fetch;
  let seen = '';
  globalThis.fetch = async (url, init = {}) => {
    const u = String(url);
    if (u.startsWith('https://plate2vin.vinaudit.com/')) { seen = u; return new Response('{"success":true,"vin":"1FTFW1ET5DFC12345"}', { status: 200 }); }
    return inner(url, init);
  };
  const tok = await idToken(goodClaims('u5'));
  const e = { ...env, MEDIA: fakeBucket(), VINAUDIT_KEY: 'va' };
  const r = await worker.fetch(new Request('https://api.test/plate/CheckUSA/JXV7422/pa', { headers: { authorization: `Bearer ${tok}` } }), e);
  assert.equal(r.status, 200);
  assert.equal((await r.json()).VechileIdentificationNumber, '1FTFW1ET5DFC12345');
  assert.equal(seen, 'https://plate2vin.vinaudit.com/v1/licenselookup?key=va&plate=JXV7422&state=PA&format=json');
  const fr = await worker.fetch(new Request('https://api.test/plate/CheckFrance/HG647QY', { headers: { authorization: `Bearer ${tok}` } }), e);
  assert.equal(fr.status, 404);
  globalThis.fetch = inner;
});


test('chargilyErrorCode garde le code Cloudflare 1xxx', async () => {
  const { chargilyErrorCode } = await import('../src/lib.js');
  assert.equal(chargilyErrorCode(530, 'error code: 1016'), 'chargily_530_1016');
  assert.equal(chargilyErrorCode(422, '{"message":"x"}'), 'chargily_422');
});

// ------------------------------------------------- diagnostic de panne (IA)
test('diagnostic : nettoyage de la demande', async () => {
  const { cleanDiagRequest, normalizeDiag, parseJsonLoose, diagPrompt } = await import('../src/lib.js');
  assert.throws(() => cleanDiagRequest({}), /empty/);
  assert.throws(() => cleanDiagRequest({ text: 'x', photos: ['iVBORw0KGgo='] }), /not_jpeg/);
  assert.throws(() => cleanDiagRequest({ text: 'x', audio: '/9j/AAAA' }), /not_wav/);
  const r = cleanDiagRequest({
    lang: 'xx', vin: 'vf1bb05cf26012345', symptoms: ['stall', 'evil'], text: 'Le moteur coupe',
    car: { make: 'Renault', model: 'Clio', year: 1800, km: 120000 }, round: 9,
  });
  assert.equal(r.lang, 'fr');
  assert.equal(r.vin, 'VF1BB05CF26012345');
  assert.deepEqual(r.symptoms, ['stall']);
  assert.equal(r.car.year, null);
  assert.equal(r.round, 2);
  const p = diagPrompt(r, '');
  assert.doesNotMatch(p, /VF1BB05CF26012345/); // le VIN ne part jamais vers l'IA
  assert.match(p, /Renault · Clio · 120000 km/);
  assert.match(p, /Plus de questions possibles/);
  assert.deepEqual(parseJsonLoose('```json\n{"a":1}\n```'), { a: 1 });
  const q = normalizeDiag({ kind: 'questions', questions: [{ q: 'À chaud ?', options: ['Oui', 'Non'] }] });
  assert.equal(q.kind, 'questions');
  assert.equal(normalizeDiag({ kind: 'questions', questions: [{ q: 'x', options: [] }] }, { forceResult: true }), null);
  const res = normalizeDiag({ kind: 'result', result: { urgency: 'bad', summary: 'S', causes: [{ title: 'Pompe', likelihood: 'high' }], parts: [{ name: 'Pompe', minDa: 9000, maxDa: 4000 }] } });
  assert.equal(res.result.urgency, 'orange');
  assert.equal(res.result.parts[0].maxDa, 9000);
});

test('diagnostic : Claude, son par Gemini, carnet payant, crédits, session', async () => {
  const w = fakeWorld();
  const inner = globalThis.fetch;
  const seen = [];
  let claudeFails = false;
  let geminiFails = true; // Gemini (texte) en panne : Claude prend le relais
  let gemini404 = true; // 1er modèle Gemini inconnu : on passe au suivant
  globalThis.fetch = async (url, init = {}) => {
    const u = String(url);
    if (u.startsWith('https://api.anthropic.com/')) {
      const b = JSON.parse(init.body);
      seen.push(['claude', init.headers['x-api-key'], b]);
      if (claudeFails) return new Response('{"error":{"type":"invalid_request_error","message":"Your credit balance is too low"}}', { status: 400 });
      const out = b.messages[0].content.at(-1).text.includes('Réponses du conducteur')
        ? { kind: 'result', questions: [], result: { urgency: 'red', urgencyText: 'Arrête-toi', summary: 'Pompe à carburant probable', causes: [{ title: 'Pompe à carburant', likelihood: 'high', why: 'w', check: 'c' }], selfChecks: [], avoid: [], parts: [], mechanicNotes: 'm', photoNotes: '', soundNotes: '' } }
        : { kind: 'questions', questions: [{ q: 'À chaud ?', options: ['Oui', 'Non'] }], result: {} };
      return new Response(JSON.stringify({ stop_reason: 'end_turn', content: [{ type: 'text', text: JSON.stringify(out) }] }), { status: 200 });
    }
    if (u.startsWith('https://generativelanguage.googleapis.com/')) {
      const b = JSON.parse(init.body);
      seen.push(['gemini', init.headers['x-goog-api-key'], b]);
      const audio = b.contents[0].parts.some((x) => x.inline_data?.mime_type === 'audio/wav');
      seen.at(-1).push(u.split('/models/')[1].split(':')[0]);
      if (gemini404 && u.includes('gemini-3.8-flash')) return new Response('{"error":{"message":"high demand"}}', { status: 503 });
      if (geminiFails && !audio) return new Response('{"error":{"message":"overloaded"}}', { status: 503 });
      const text = audio ? 'Ralenti irrégulier, ratés probables.'
        : JSON.stringify({ kind: 'result', result: { urgency: 'orange', summary: 'Secours Gemini', causes: [{ title: 'Bobine', likelihood: 'medium' }] } });
      return new Response(JSON.stringify({ candidates: [{ content: { parts: [{ text }] } }] }), { status: 200 });
    }
    return inner(url, init);
  };
  const tok = await idToken(goodClaims('u1'));
  const post = (body, e, path = '/diag') => worker.fetch(new Request(`https://api.test${path}`, {
    method: 'POST', headers: { authorization: `Bearer ${tok}` }, body: JSON.stringify(body),
  }), e);
  const vin = 'VF1BB05CF26012345';
  const ask = { vin, lang: 'fr', symptoms: ['stall'], text: 'Le moteur coupe', audio: 'UklGRiQAAABXQVZF', photos: ['/9j/4AAQ'] };

  assert.equal((await post(ask, { ...env, MEDIA: fakeBucket() })).status, 503); // aucune clé
  const denv = { ...env, MEDIA: fakeBucket(), ANTHROPIC_API_KEY: 'sk-ant', GEMINI_API_KEY: 'gk', GEMINI_RETRY_MS: 0 };
  const me = async () => (await worker.fetch(new Request('https://api.test/me', { headers: { authorization: `Bearer ${tok}` } }), denv)).json();
  assert.equal((await me()).diagWelcome, true);
  // 1er diagnostic offert à chaque compte : sans véhicule ni carnet.
  const w1 = await post({ lang: 'fr', text: 'Le moteur coupe' }, denv);
  assert.equal(w1.status, 200);
  assert.equal(w.docs.get('users/u1').diagWelcomeUsed, true);
  assert.equal((await me()).diagWelcome, false);
  assert.equal((await me()).diagFree, false);
  assert.equal((await post(ask, denv)).status, 402); // ensuite : carnet payé nécessaire

  // Achat du carnet : 1 diagnostic offert (une seule fois par véhicule).
  const co = await post({ vin }, denv, '/garage/checkout');
  const ch = w.checkouts.get((await co.json()).id);
  ch.status = 'paid'; ch.amount = 500;
  await post({ id: ch.id }, denv, '/verify');
  assert.equal(w.docs.get('users/u1').diagCredits, 1);

  seen.length = 0;
  const r1 = await post(ask, denv);
  assert.equal(r1.status, 200);
  const d1 = await r1.json();
  assert.equal(d1.kind, 'questions');
  assert.equal(d1.by, 'claude');
  assert.equal(d1.heardBy, 'gemini');
  assert.equal(d1.diagCredits, 0);
  assert.match(d1.session, /^[A-Za-z0-9_-]{22}$/);
  assert.match(d1.audioNotes, /ratés/);
  const claudeReq = seen.find((s) => s[0] === 'claude');
  assert.equal(claudeReq[1], 'sk-ant');
  assert.equal(claudeReq[2].messages[0].content[0].type, 'image');
  assert.match(claudeReq[2].messages[0].content.at(-1).text, /Analyse du son du moteur.*ratés/);
  assert.doesNotMatch(JSON.stringify(seen), new RegExp(vin));
  assert.deepEqual(seen.filter((x) => x[0] === 'gemini').map((x) => x[3]), ['gemini-3.8-flash', 'gemini-3.8-flash', 'gemini-3.5-flash-lite', 'gemini-3.8-flash', 'gemini-3.8-flash', 'gemini-3.5-flash-lite', 'gemini-3.5-flash-lite', 'gemini-3.6-flash', 'gemini-3.6-flash', 'gemini-2.5-flash', 'gemini-2.5-flash']);
  assert.ok(seen.findIndex((x) => x[0] === 'gemini' && !x[2].contents[0].parts.some((y) => y.inline_data?.mime_type === 'audio/wav')) < seen.findIndex((x) => x[0] === 'claude'));

  // Suite du même diagnostic : comprise, sans nouveau crédit ; le son n'est pas réécouté.
  seen.length = 0;
  const r2 = await post({ ...ask, session: d1.session, audio: null, audioNotes: d1.audioNotes, round: 1, answers: [{ q: 'À chaud ?', a: 'Oui' }] }, denv);
  const d2 = await r2.json();
  assert.equal(d2.kind, 'result');
  assert.equal(d2.result.urgency, 'red');
  assert.ok(!seen.some((s) => s[0] === 'gemini' && s[2].contents[0].parts.some((y) => y.inline_data?.mime_type === 'audio/wav')));
  // Nouveau diagnostic sans crédit : refusé.
  assert.equal((await post(ask, denv)).status, 402);
  assert.equal((await post({ ...ask, session: 'AAAAAAAAAAAAAAAAAAAAAA' }, denv)).status, 410);

  // Crédits payés : 5 pour 600 DA.
  assert.equal((await post({ diags: 3 }, denv, '/diag/checkout')).status, 400);
  const c5 = await (await post({ diags: 5 }, denv, '/diag/checkout')).json();
  assert.equal(c5.amount, 600);
  const ch5 = w.checkouts.get(c5.id);
  ch5.status = 'paid';
  const v5 = await (await post({ id: c5.id }, denv, '/verify')).json();
  assert.equal(v5.diagCredits, 5);
  await post({ id: c5.id }, denv, '/verify'); // pas de double crédit
  assert.equal(w.docs.get('users/u1').diagCredits, 5);

  // Gemini et Claude en panne : erreur précise par IA, aucun crédit pris.
  claudeFails = true;
  const f = await post({ ...ask, audio: null }, denv);
  assert.equal(f.status, 502);
  const fj = await f.json();
  assert.equal(fj.error, 'diag_failed');
  assert.match(fj.detail.gemini, /http_503: overloaded/);
  assert.match(fj.detail.claude, /http_400: Your credit balance is too low/);
  assert.equal(w.docs.get('users/u1').diagCredits, 5);

  geminiFails = false;
  gemini404 = false;
  const d3 = await (await post({ ...ask, audio: null }, denv)).json();
  assert.equal(d3.by, 'gemini');
  assert.equal(d3.result.summary, 'Secours Gemini');
  assert.equal(w.docs.get('users/u1').diagCredits, 4);

  // Essais : DIAG_FREE = gratuit, sans carnet ; 10 diagnostics par jour au plus.
  const free = { ...denv, DIAG_FREE: '1', MEDIA: fakeBucket() };
  claudeFails = false;
  for (let i = 0; i < 10; i++) assert.equal((await post({ ...ask, vin: undefined, audio: null }, free)).status, 200);
  assert.equal((await post({ ...ask, vin: undefined, audio: null }, free)).status, 429);
  assert.equal(w.docs.get('users/u1').diagCredits, 4);
  globalThis.fetch = inner;
});
