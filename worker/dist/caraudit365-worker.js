// CarAudit365 – serveur des crédits (fichier unique à coller dans Cloudflare).
// Généré depuis worker/src : ne pas modifier à la main.

// Fonctions utilitaires du serveur CarAudit365 (sans dépendance externe).

/** Offres officielles : le prix est fixé ici, jamais par l'application. */
const OFFERS = {
  1: 5000,
  2: 9000,
  5: 22000,
};

const enc = new TextEncoder();

function b64url(bytes) {
  const b = typeof bytes === 'string' ? enc.encode(bytes) : new Uint8Array(bytes);
  let s = '';
  for (const x of b) s += String.fromCharCode(x);
  return btoa(s).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
}

function b64urlDecode(s) {
  s = s.replace(/-/g, '+').replace(/_/g, '/');
  while (s.length % 4) s += '=';
  const bin = atob(s);
  const out = new Uint8Array(bin.length);
  for (let i = 0; i < bin.length; i++) out[i] = bin.charCodeAt(i);
  return out;
}

function toHex(buf) {
  return [...new Uint8Array(buf)].map((b) => b.toString(16).padStart(2, '0')).join('');
}

/** Comparaison en temps constant. */
function safeEqual(a, b) {
  if (typeof a !== 'string' || typeof b !== 'string' || a.length !== b.length) return false;
  let r = 0;
  for (let i = 0; i < a.length; i++) r |= a.charCodeAt(i) ^ b.charCodeAt(i);
  return r === 0;
}

/** Signature Chargily : HMAC-SHA256(corps brut, clé secrète), en hexadécimal. */
async function chargilySignature(rawBody, secretKey) {
  const key = await crypto.subtle.importKey(
    'raw', enc.encode(secretKey), { name: 'HMAC', hash: 'SHA-256' }, false, ['sign']);
  return toHex(await crypto.subtle.sign('HMAC', key, enc.encode(rawBody)));
}

async function verifyChargilySignature(rawBody, header, secretKey) {
  if (!header) return false;
  return safeEqual(await chargilySignature(rawBody, secretKey), header.trim().toLowerCase());
}

function chargilyBase(secretKey) {
  return secretKey.startsWith('live_')
    ? 'https://pay.chargily.net/api/v2'
    : 'https://pay.chargily.net/test/api/v2';
}

function normalizeVin(v) {
  const s = String(v || '').toUpperCase().replace(/[^A-Z0-9]/g, '');
  return /^[A-HJ-NPR-Z0-9]{17}$/.test(s) ? s : null;
}

// ---------------------------------------------------------------- JWT

function pemToDer(pem) {
  const body = pem.replace(/-----[^-]+-----/g, '').replace(/\s+/g, '');
  return b64urlDecode(body.replace(/\+/g, '-').replace(/\//g, '_'));
}

/** JWT signé RS256 avec la clé privée du compte de service Google. */
async function signServiceJwt(sa, scope, now = Math.floor(Date.now() / 1000)) {
  const header = b64url(JSON.stringify({ alg: 'RS256', typ: 'JWT' }));
  const claims = b64url(JSON.stringify({
    iss: sa.client_email,
    scope,
    aud: sa.token_uri || 'https://oauth2.googleapis.com/token',
    iat: now,
    exp: now + 3600,
  }));
  const key = await crypto.subtle.importKey(
    'pkcs8', pemToDer(sa.private_key), { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' }, false, ['sign']);
  const sig = await crypto.subtle.sign('RSASSA-PKCS1-v1_5', key, enc.encode(`${header}.${claims}`));
  return `${header}.${claims}.${b64url(sig)}`;
}

/**
 * Vérifie un jeton d'identité Firebase (connexion Google dans l'app).
 * [jwks] : clés publiques de securetoken@system.gserviceaccount.com.
 */
async function verifyFirebaseIdToken(token, projectId, jwks, now = Math.floor(Date.now() / 1000)) {
  const parts = String(token || '').split('.');
  if (parts.length !== 3) throw new Error('jeton invalide');
  const header = JSON.parse(new TextDecoder().decode(b64urlDecode(parts[0])));
  const p = JSON.parse(new TextDecoder().decode(b64urlDecode(parts[1])));
  if (header.alg !== 'RS256') throw new Error('algorithme invalide');
  const jwk = (jwks.keys || []).find((k) => k.kid === header.kid);
  if (!jwk) throw new Error('clé inconnue');
  const key = await crypto.subtle.importKey(
    'jwk', jwk, { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' }, false, ['verify']);
  const ok = await crypto.subtle.verify(
    'RSASSA-PKCS1-v1_5', key, b64urlDecode(parts[2]), enc.encode(`${parts[0]}.${parts[1]}`));
  if (!ok) throw new Error('signature invalide');
  if (p.aud !== projectId) throw new Error('mauvais projet');
  if (p.iss !== `https://securetoken.google.com/${projectId}`) throw new Error('émetteur invalide');
  if (typeof p.exp !== 'number' || p.exp < now - 60) throw new Error('jeton expiré');
  if (typeof p.iat !== 'number' || p.iat > now + 300) throw new Error('date invalide');
  if (!p.sub) throw new Error('utilisateur absent');
  return { uid: p.sub, email: p.email || null };
}

// ----------------------------------------------------------- Firestore

/** Valeur Firestore (REST) → JavaScript. */
function fromFs(v) {
  if (!v) return null;
  if ('integerValue' in v) return Number(v.integerValue);
  if ('doubleValue' in v) return v.doubleValue;
  if ('stringValue' in v) return v.stringValue;
  if ('booleanValue' in v) return v.booleanValue;
  if ('timestampValue' in v) return v.timestampValue;
  if ('nullValue' in v) return null;
  if ('mapValue' in v) return fieldsToObj(v.mapValue.fields || {});
  if ('arrayValue' in v) return (v.arrayValue.values || []).map(fromFs);
  return null;
}

function fieldsToObj(fields) {
  const o = {};
  for (const [k, v] of Object.entries(fields || {})) o[k] = fromFs(v);
  return o;
}

/** JavaScript → valeur Firestore (REST). */
function toFs(v) {
  if (v === null || v === undefined) return { nullValue: null };
  if (typeof v === 'boolean') return { booleanValue: v };
  if (typeof v === 'number') return Number.isInteger(v) ? { integerValue: String(v) } : { doubleValue: v };
  if (v instanceof Date) return { timestampValue: v.toISOString() };
  if (Array.isArray(v)) return { arrayValue: { values: v.map(toFs) } };
  if (typeof v === 'object') return { mapValue: { fields: objToFields(v) } };
  return { stringValue: String(v) };
}

function objToFields(o) {
  const f = {};
  for (const [k, v] of Object.entries(o)) f[k] = toFs(v);
  return f;
}

// ---------------------------------------------------------------- Médias
// Photos et vidéos du carnet d'entretien, stockées dans Cloudflare R2.
const MEDIA_LIMITS = { photo: 10 * 1024 * 1024, video: 60 * 1024 * 1024 };
const MEDIA_TYPES = {
  jpg: 'image/jpeg', jpeg: 'image/jpeg', png: 'image/png', webp: 'image/webp', heic: 'image/heic',
  mp4: 'video/mp4', mov: 'video/quicktime', '3gp': 'video/3gpp', webm: 'video/webm',
};
const ID_RE = /^[A-Za-z0-9_-]{1,64}$/;

function mediaKind(ext) {
  const t = MEDIA_TYPES[String(ext || '').toLowerCase()];
  return t ? (t.startsWith('video/') ? 'video' : 'photo') : null;
}

/** Clé R2 : m/{uid}/{vin}/{entrée}/{hash16}-{aléa}.{ext} */
function buildMediaKey(uid, vin, entry, sha256, ext, rand) {
  return `m/${uid}/${vin}/${entry}/${sha256.slice(0, 16)}-${rand}.${ext.toLowerCase()}`;
}

/** Retourne {uid, vin, entry} ou null si la clé n'est pas valide. */
function parseMediaKey(key) {
  const m = /^m\/([^/]{1,128})\/([A-HJ-NPR-Z0-9]{17})\/([A-Za-z0-9_-]{1,64})\/[a-f0-9]{16}-[a-z0-9]{6,16}\.[a-z0-9]{2,5}$/
    .exec(String(key || ''));
  return m ? { uid: m[1], vin: m[2], entry: m[3] } : null;
}

/** Photo de la base partagée : c/{marque}/{modele}/{sha16}-{rand}.jpg (sans VIN ni uid). */
const SLUG_RE = /^[a-z0-9]+(?:-[a-z0-9]+)*$/;
function validSlug(s) { return typeof s === 'string' && s.length <= 40 && SLUG_RE.test(s); }
function buildCatalogKey(make, model, sha256, rand) {
  return `c/${make}/${model}/${sha256.slice(0, 16)}-${rand}.jpg`;
}
function parseCatalogKey(key) {
  const m = /^c\/([a-z0-9-]{1,40})\/([a-z0-9-]{1,40})\/[a-f0-9]{16}-[a-z0-9]{6,16}\.jpg$/.exec(String(key || ''));
  return m && validSlug(m[1]) && validSlug(m[2]) ? { make: m[1], model: m[2] } : null;
}

function validEntryId(id) { return ID_RE.test(String(id || '')); }

async function sha256Hex(buf) {
  return toHex(await crypto.subtle.digest('SHA-256', buf));
}

// Serveur CarAudit365 (Cloudflare Worker, offre gratuite).
//
// - POST /checkout  : crée le paiement Chargily (prix fixés ici)
// - POST /webhook   : Chargily confirme un paiement (signature vérifiée)
// - POST /verify    : l'app demande l'état d'un paiement (secours du webhook)
// - POST /unlock    : utilise 1 crédit pour un VIN (gratuit si déjà débloqué)
// - GET  /me        : crédits et VIN débloqués
// - PUT  /media      : envoie une photo/vidéo du carnet (R2, empreinte SHA-256)
// - GET  /media/...  : lit un média (auteur ou administrateur seulement)
// - DELETE /media/...: supprime un média (auteur)
// - PUT  /catalog    : photo floutée pour la base partagée (marque/modèle)
// - GET  /media/c/...: photo de la base partagée (tout utilisateur connecté)
//
// Stockage R2 : liaison (binding) MEDIA vers le bucket caraudit365-media.
// Secrets (wrangler secret put) : CHARGILY_SECRET_KEY, FIREBASE_SERVICE_ACCOUNT
// Variable : FIREBASE_PROJECT_ID


const SUCCESS_URL = 'https://caraudit365.app/paiement/succes';
const FAILURE_URL = 'https://caraudit365.app/paiement/echec';
const JWKS_URL =
  'https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com';

const json = (data, status = 200) =>
  new Response(JSON.stringify(data), {
    status,
    headers: { 'content-type': 'application/json; charset=utf-8' },
  });

class HttpError extends Error {
  constructor(status, code) {
    super(code);
    this.status = status;
    this.code = code;
  }
}

// ---------------------------------------------------------- Auth (app)

let jwksCache = { at: 0, keys: null };
async function jwks() {
  if (jwksCache.keys && Date.now() - jwksCache.at < 3600_000) return jwksCache.keys;
  const r = await fetch(JWKS_URL);
  if (!r.ok) throw new HttpError(503, 'auth_unavailable');
  jwksCache = { at: Date.now(), keys: await r.json() };
  return jwksCache.keys;
}

async function requireUser(req, env) {
  const m = /^Bearer (.+)$/.exec(req.headers.get('authorization') || '');
  if (!m) throw new HttpError(401, 'login_required');
  try {
    return await verifyFirebaseIdToken(m[1], env.FIREBASE_PROJECT_ID, await jwks());
  } catch {
    throw new HttpError(401, 'invalid_token');
  }
}

// ------------------------------------------------------------ Firestore

let tokenCache = { at: 0, token: null };
async function gToken(env) {
  if (tokenCache.token && Date.now() - tokenCache.at < 50 * 60_000) return tokenCache.token;
  const sa = JSON.parse(env.FIREBASE_SERVICE_ACCOUNT);
  const assertion = await signServiceJwt(sa, 'https://www.googleapis.com/auth/datastore');
  const r = await fetch('https://oauth2.googleapis.com/token', {
    method: 'POST',
    headers: { 'content-type': 'application/x-www-form-urlencoded' },
    body: `grant_type=urn%3Aietf%3Aparams%3Aoauth%3Agrant-type%3Ajwt-bearer&assertion=${assertion}`,
  });
  if (!r.ok) throw new HttpError(503, 'firestore_auth_failed');
  tokenCache = { at: Date.now(), token: (await r.json()).access_token };
  return tokenCache.token;
}

function fsRoot(env) {
  return `projects/${env.FIREBASE_PROJECT_ID}/databases/(default)/documents`;
}

async function fs(env, method, path, body) {
  const r = await fetch(`https://firestore.googleapis.com/v1/${path}`, {
    method,
    headers: { authorization: `Bearer ${await gToken(env)}`, 'content-type': 'application/json' },
    body: body ? JSON.stringify(body) : undefined,
  });
  if (r.status === 404) return null;
  if (!r.ok) throw new HttpError(503, `firestore_${r.status}`);
  return r.json();
}

/** Exécute [fn] dans une transaction Firestore (réessaie en cas de conflit). */
async function txn(env, fn) {
  const root = fsRoot(env);
  for (let attempt = 0; attempt < 4; attempt++) {
    const { transaction } = await fs(env, 'POST', `${root}:beginTransaction`, {});
    const get = async (rel) => {
      const d = await fs(env, 'GET', `${root}/${rel}?transaction=${encodeURIComponent(transaction)}`);
      return d ? fieldsToObj(d.fields) : null;
    };
    const { writes, result } = await fn(get, root);
    const r = await fetch(`https://firestore.googleapis.com/v1/${root}:commit`, {
      method: 'POST',
      headers: { authorization: `Bearer ${await gToken(env)}`, 'content-type': 'application/json' },
      body: JSON.stringify({ writes, transaction }),
    });
    if (r.ok) return result;
    if (r.status !== 409 && r.status !== 400) throw new HttpError(503, `commit_${r.status}`);
  }
  throw new HttpError(503, 'busy');
}

const doc = (root, rel) => `${root}/${rel}`;

function upsert(root, rel, data) {
  return {
    update: { name: doc(root, rel), fields: objToFields(data) },
    updateMask: { fieldPaths: Object.keys(data) },
  };
}

function increment(root, rel, field, n) {
  return {
    update: { name: doc(root, rel), fields: {} },
    updateMask: { fieldPaths: [] },
    updateTransforms: [{ fieldPath: field, increment: { integerValue: String(n) } }],
  };
}

/** Ajoute les crédits d'un paiement Chargily confirmé, une seule fois. */
async function creditPayment(env, checkout) {
  const md = checkout.metadata || {};
  const uid = md.uid;
  const reports = Number(md.reports);
  if (!uid || !OFFERS[reports] || OFFERS[reports] !== Number(checkout.amount)) {
    return { credited: false, reason: 'bad_metadata' };
  }
  return txn(env, async (get, root) => {
    const pay = await get(`payments/${checkout.id}`);
    if (pay && pay.credited) return { writes: [], result: { credited: false, already: true } };
    const now = new Date();
    return {
      writes: [
        upsert(root, `payments/${checkout.id}`, {
          uid, reports, amount: Number(checkout.amount),
          method: checkout.payment_method || null, status: 'paid', credited: true, paidAt: now,
        }),
        upsert(root, `users/${uid}/invoices/${checkout.id}`, {
          reports, amount: Number(checkout.amount), method: checkout.payment_method || null, date: now,
        }),
        increment(root, `users/${uid}`, 'credits', reports),
      ],
      result: { credited: true },
    };
  });
}

async function chargily(env, method, path, body) {
  const r = await fetch(`${chargilyBase(env.CHARGILY_SECRET_KEY)}${path}`, {
    method,
    headers: {
      authorization: `Bearer ${env.CHARGILY_SECRET_KEY}`,
      'content-type': 'application/json',
      accept: 'application/json',
    },
    body: body ? JSON.stringify(body) : undefined,
  });
  if (!r.ok) throw new HttpError(502, `chargily_${r.status}`);
  return r.json();
}

async function credits(env, uid) {
  const d = await fs(env, 'GET', `${fsRoot(env)}/users/${uid}`);
  return d ? Number(fieldsToObj(d.fields).credits || 0) : 0;
}

// --------------------------------------------------------------- Routes

// --------------------------------------------------------------- Médias

async function isAdmin(env, uid) {
  return !!(await fs(env, 'GET', `${fsRoot(env)}/admins/${uid}`));
}

async function media(req, env, user, url) {
  if (!env.MEDIA) throw new HttpError(503, 'storage_not_configured');
  if (req.method === 'PUT' && url.pathname === '/media') {
    const q = url.searchParams;
    const vin = normalizeVin(q.get('vin'));
    const entry = q.get('entry');
    const ext = String(q.get('ext') || '').toLowerCase();
    const kind = mediaKind(ext);
    if (!vin || !validEntryId(entry) || !kind) throw new HttpError(400, 'bad_media');
    const declared = Number(req.headers.get('content-length') || 0);
    if (declared > MEDIA_LIMITS[kind]) throw new HttpError(413, 'too_large');
    const buf = await req.arrayBuffer();
    if (!buf.byteLength) throw new HttpError(400, 'empty');
    if (buf.byteLength > MEDIA_LIMITS[kind]) throw new HttpError(413, 'too_large');
    const sha256 = await sha256Hex(buf);
    const rand = Math.random().toString(36).slice(2, 10).padEnd(6, '0');
    const key = buildMediaKey(user.uid, vin, entry, sha256, ext, rand);
    const meta = {
      uid: user.uid, vin, entry, kind, sha256,
      source: q.get('source') === 'live' ? 'live' : 'import',
      phase: ['before', 'during', 'after', 'control'].includes(q.get('phase')) ? q.get('phase') : 'after',
      uploadedAt: new Date().toISOString(),
    };
    await env.MEDIA.put(key, buf, {
      httpMetadata: { contentType: MEDIA_TYPES[ext] },
      customMetadata: meta,
    });
    return json({ key, sha256, size: buf.byteLength, kind });
  }
  const key = decodeURIComponent(url.pathname.slice('/media/'.length));
  if (key.startsWith('c/')) return catalogMedia(req, env, user, key);
  const k = parseMediaKey(key);
  if (!k) throw new HttpError(400, 'bad_key');
  const own = k.uid === user.uid;
  if (req.method === 'GET') {
    if (!own && !(await isAdmin(env, user.uid))) throw new HttpError(403, 'private');
    const obj = await env.MEDIA.get(key);
    if (!obj) throw new HttpError(404, 'not_found');
    return new Response(obj.body, {
      headers: {
        'content-type': obj.httpMetadata?.contentType || 'application/octet-stream',
        'cache-control': 'private, max-age=86400',
        'x-sha256': obj.customMetadata?.sha256 || '',
      },
    });
  }
  if (req.method === 'DELETE') {
    if (!own) throw new HttpError(403, 'not_yours');
    await env.MEDIA.delete(key);
    return json({ ok: true });
  }
  return json({ error: 'not_found' }, 404);
}

async function catalogPut(req, env, user, url) {
  if (!env.MEDIA) throw new HttpError(503, 'storage_not_configured');
  const q = url.searchParams;
  const make = q.get('make');
  const model = q.get('model');
  if (!validSlug(make) || !validSlug(model) || q.get('ext') !== 'jpg') throw new HttpError(400, 'bad_catalog');
  const buf = await req.arrayBuffer();
  if (!buf.byteLength) throw new HttpError(400, 'empty');
  if (buf.byteLength > MEDIA_LIMITS.photo) throw new HttpError(413, 'too_large');
  const sha256 = await sha256Hex(buf);
  const rand = Math.random().toString(36).slice(2, 10).padEnd(6, '0');
  const key = buildCatalogKey(make, model, sha256, rand);
  await env.MEDIA.put(key, buf, {
    httpMetadata: { contentType: 'image/jpeg' },
    customMetadata: { uid: user.uid, make, model, sha256, uploadedAt: new Date().toISOString() },
  });
  return json({ key, sha256, size: buf.byteLength });
}

async function catalogMedia(req, env, user, key) {
  if (!parseCatalogKey(key)) throw new HttpError(400, 'bad_key');
  const obj = await env.MEDIA.get(key);
  if (!obj) throw new HttpError(404, 'not_found');
  if (req.method === 'GET') {
    return new Response(obj.body, {
      headers: {
        'content-type': 'image/jpeg',
        'cache-control': 'private, max-age=604800',
        'x-sha256': obj.customMetadata?.sha256 || '',
      },
    });
  }
  if (req.method === 'DELETE') {
    if (obj.customMetadata?.uid !== user.uid && !(await isAdmin(env, user.uid))) {
      throw new HttpError(403, 'not_yours');
    }
    await env.MEDIA.delete(key);
    return json({ ok: true });
  }
  return json({ error: 'not_found' }, 404);
}

async function route(req, env) {
  const url = new URL(req.url);
  const p = url.pathname;

  if (req.method === 'GET' && p === '/') return json({ ok: true, service: 'caraudit365' });

  if (req.method === 'POST' && p === '/webhook') {
    const raw = await req.text();
    if (!(await verifyChargilySignature(raw, req.headers.get('signature'), env.CHARGILY_SECRET_KEY))) {
      return json({ error: 'bad_signature' }, 403);
    }
    const ev = JSON.parse(raw);
    if (ev.type === 'checkout.paid' && ev.data) {
      // On relit le paiement chez Chargily plutôt que de croire le message.
      const c = await chargily(env, 'GET', `/checkouts/${encodeURIComponent(ev.data.id)}`);
      if (c.status === 'paid') await creditPayment(env, c);
    }
    return json({ ok: true });
  }

  const user = await requireUser(req, env);

  if (req.method === 'GET' && p === '/me') {
    const d = await fs(env, 'GET', `${fsRoot(env)}/users/${user.uid}/unlocked?pageSize=300`);
    const vins = (d?.documents || []).map((x) => x.name.split('/').pop());
    return json({ credits: await credits(env, user.uid), unlocked: vins });
  }

  if (p === '/media' || p.startsWith('/media/')) return media(req, env, user, url);
  if (req.method === 'PUT' && p === '/catalog') return catalogPut(req, env, user, url);

  const body = await req.json().catch(() => ({}));

  if (req.method === 'POST' && p === '/checkout') {
    const reports = Number(body.reports);
    const amount = OFFERS[reports];
    if (!amount) throw new HttpError(400, 'bad_offer');
    const method = body.method === 'cib' ? 'cib' : 'edahabia';
    const locale = ['ar', 'en', 'fr'].includes(body.locale) ? body.locale : 'fr';
    const c = await chargily(env, 'POST', '/checkouts', {
      amount,
      currency: 'dzd',
      payment_method: method,
      success_url: SUCCESS_URL,
      failure_url: FAILURE_URL,
      webhook_endpoint: `${url.origin}/webhook`,
      locale,
      description: `CarAudit365 - ${reports} rapport(s)`,
      metadata: { uid: user.uid, reports: String(reports) },
    });
    return json({ id: c.id, checkout_url: String(c.checkout_url || '').replace(/^http:\/\//i, 'https://'), amount });
  }

  if (req.method === 'POST' && p === '/verify') {
    const id = String(body.id || '');
    if (!id) throw new HttpError(400, 'bad_id');
    const c = await chargily(env, 'GET', `/checkouts/${encodeURIComponent(id)}`);
    if ((c.metadata || {}).uid !== user.uid) throw new HttpError(403, 'not_yours');
    if (c.status === 'paid') await creditPayment(env, c);
    return json({
      status: c.status, reports: Number((c.metadata || {}).reports || 0),
      amount: c.amount, method: c.payment_method || null,
      credits: await credits(env, user.uid),
    });
  }

  if (req.method === 'POST' && p === '/unlock') {
    const vin = normalizeVin(body.vin);
    if (!vin) throw new HttpError(400, 'bad_vin');
    const res = await txn(env, async (get, root) => {
      if (await get(`users/${user.uid}/unlocked/${vin}`)) {
        return { writes: [], result: { ok: true, already: true } };
      }
      const u = (await get(`users/${user.uid}`)) || {};
      if (Number(u.credits || 0) < 1) return { writes: [], result: { ok: false } };
      return {
        writes: [
          {
            update: { name: doc(root, `users/${user.uid}/unlocked/${vin}`), fields: objToFields({ at: new Date() }) },
            currentDocument: { exists: false },
          },
          increment(root, `users/${user.uid}`, 'credits', -1),
        ],
        result: { ok: true, already: false },
      };
    });
    if (!res.ok) throw new HttpError(402, 'no_credits');
    return json({ ...res, credits: await credits(env, user.uid) });
  }

  return json({ error: 'not_found' }, 404);
}

export default {
  async fetch(req, env) {
    try {
      return await route(req, env);
    } catch (e) {
      if (e instanceof HttpError) return json({ error: e.code }, e.status);
      return json({ error: 'server_error' }, 500);
    }
  },
};
