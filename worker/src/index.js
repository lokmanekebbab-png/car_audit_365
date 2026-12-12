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
// - POST /sos        : alerte après un choc (photos avant/arrière + position)
// - GET  /s/{id}     : page de l'alerte pour le contact d'urgence (lien privé)
// - DELETE /sos/{id} : « je vais bien », supprime l'alerte (auteur)
// - POST /sos/key    : clé d'envoi pour l'alerte appli fermée (sans jeton Google)
// - DELETE /sos/key  : révoque cette clé
// - DELETE /account  : supprime le compte et ses données (exigé par Google Play)
// - GET /legal/privacy|terms|cookies?lang=fr|ar|en|zh : pages juridiques
// - GET /account/delete : comment supprimer son compte (page web pour Google Play)
//
// Stockage R2 : liaison (binding) MEDIA vers le bucket caraudit365-media.
// Secrets (wrangler secret put) : CHARGILY_SECRET_KEY, FIREBASE_SERVICE_ACCOUNT
// Variable : FIREBASE_PROJECT_ID

import {
  MEDIA_LIMITS, MEDIA_TYPES, buildMediaKey, mediaKind, parseMediaKey, sha256Hex, validEntryId,
  buildCatalogKey, parseCatalogKey, validSlug,
  SOS_TTL_MS, SOS_PHOTO_MAX, SOS_PER_HOUR, newSosId, newSosKey, validSosId, isJpeg, sosPage,
  OFFERS, GARAGE_PRICE, extendGarageExpiry, chargilyBase, fieldsToObj, normalizeVin, objToFields,
  signServiceJwt, verifyChargilySignature, verifyFirebaseIdToken,
} from './lib.js';
import { LEGAL } from './legal.js';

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

const tokenCache = {};
async function gToken(env, scope = 'https://www.googleapis.com/auth/datastore') {
  const c = tokenCache[scope];
  if (c && Date.now() - c.at < 50 * 60_000) return c.token;
  const sa = JSON.parse(env.FIREBASE_SERVICE_ACCOUNT);
  const assertion = await signServiceJwt(sa, scope);
  const r = await fetch('https://oauth2.googleapis.com/token', {
    method: 'POST',
    headers: { 'content-type': 'application/x-www-form-urlencoded' },
    body: `grant_type=urn%3Aietf%3Aparams%3Aoauth%3Agrant-type%3Ajwt-bearer&assertion=${assertion}`,
  });
  if (!r.ok) throw new HttpError(503, 'firestore_auth_failed');
  const token = (await r.json()).access_token;
  tokenCache[scope] = { at: Date.now(), token };
  return token;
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
  if (md.kind === 'garage') return creditGarage(env, checkout);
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

/** Paiement d'un véhicule du carnet (3e et suivants) : +1 an, une seule fois. */
async function creditGarage(env, checkout) {
  const md = checkout.metadata || {};
  const uid = md.uid;
  const vin = normalizeVin(md.vin);
  if (!uid || !vin || Number(checkout.amount) !== GARAGE_PRICE) {
    return { credited: false, reason: 'bad_metadata' };
  }
  return txn(env, async (get, root) => {
    const pay = await get(`payments/${checkout.id}`);
    if (pay && pay.credited) return { writes: [], result: { credited: false, already: true } };
    const now = new Date();
    const sub = await get(`users/${uid}/vehicleSubs/${vin}`);
    const expiresAt = extendGarageExpiry(sub && sub.expiresAt, now);
    return {
      writes: [
        upsert(root, `payments/${checkout.id}`, {
          uid, kind: 'garage', vin, amount: Number(checkout.amount),
          method: checkout.payment_method || null, status: 'paid', credited: true, paidAt: now,
        }),
        upsert(root, `users/${uid}/invoices/${checkout.id}`, {
          kind: 'garage', vin, reports: 0, amount: Number(checkout.amount),
          method: checkout.payment_method || null, date: now,
        }),
        upsert(root, `users/${uid}/vehicleSubs/${vin}`, { vin, expiresAt, paidAt: now }),
      ],
      result: { credited: true, expiresAt },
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

// ------------------------------------------------------------ Alerte SOS

const SOS_SLOTS = ['front', 'back'];
const privateHeaders = {
  'cache-control': 'private, no-store',
  'x-robots-tag': 'noindex, nofollow',
  'referrer-policy': 'no-referrer',
};

async function sosDelete(env, id) {
  await Promise.all(['meta.json', ...SOS_SLOTS.map((s) => `${s}.jpg`)]
    .map((f) => env.MEDIA.delete(`sos/${id}/${f}`)));
}

async function sosMeta(env, id) {
  const o = await env.MEDIA.get(`sos/${id}/meta.json`);
  if (!o) return null;
  const meta = JSON.parse(await new Response(o.body).text());
  if (Date.now() - new Date(meta.createdAt).getTime() > SOS_TTL_MS) {
    await sosDelete(env, id);
    return null;
  }
  return meta;
}

/** Repères sosu/{uid}/{horodatage}-{id} : limite d'envoi + suppression à 7 jours. */
async function sosHousekeeping(env, uid) {
  const now = Date.now();
  const list = await env.MEDIA.list({ prefix: `sosu/${uid}/`, limit: 1000 });
  let recent = 0;
  for (const o of list.objects || []) {
    const m = /\/(\d+)-([A-Za-z0-9_-]{22})$/.exec(o.key);
    if (!m) continue;
    const age = now - Number(m[1]);
    if (age > SOS_TTL_MS) {
      await sosDelete(env, m[2]);
      await env.MEDIA.delete(o.key);
    } else if (age < 3600_000) {
      recent++;
    }
  }
  return recent;
}

/** Clé d'alerte : le téléphone l'utilise quand l'application est fermée. */
async function sosKeyCreate(env, user) {
  if (!env.MEDIA) throw new HttpError(503, 'storage_not_configured');
  await sosKeyRevoke(env, user);
  const key = newSosKey();
  const h = await sha256Hex(new TextEncoder().encode(key));
  await env.MEDIA.put(`sosk/${h}`, '', { customMetadata: { uid: user.uid } });
  await env.MEDIA.put(`soskuid/${user.uid}`, h);
  return json({ key });
}

async function sosKeyRevoke(env, user) {
  const o = await env.MEDIA.get(`soskuid/${user.uid}`);
  if (!o) return;
  const h = await new Response(o.body).text();
  if (/^[a-f0-9]{64}$/.test(h)) await env.MEDIA.delete(`sosk/${h}`);
  await env.MEDIA.delete(`soskuid/${user.uid}`);
}

async function sosKeyUser(req, env) {
  const key = req.headers.get('x-sos-key');
  if (!key || !env.MEDIA || !/^[A-Za-z0-9_-]{43}$/.test(key)) return null;
  const o = await env.MEDIA.get(`sosk/${await sha256Hex(new TextEncoder().encode(key))}`);
  const uid = o?.customMetadata?.uid;
  if (!uid) throw new HttpError(401, 'invalid_key');
  return { uid };
}

async function sosCreate(req, env, user, url) {
  if (!env.MEDIA) throw new HttpError(503, 'storage_not_configured');
  if (Number(req.headers.get('content-length') || 0) > 2 * SOS_PHOTO_MAX + 64 * 1024) {
    throw new HttpError(413, 'too_large');
  }
  if ((await sosHousekeeping(env, user.uid)) >= SOS_PER_HOUR) throw new HttpError(429, 'too_many');
  let form;
  try {
    form = await req.formData();
  } catch {
    throw new HttpError(400, 'bad_form');
  }
  const num = (k, lo, hi) => {
    const v = Number(form.get(k));
    return form.get(k) != null && Number.isFinite(v) && v >= lo && v <= hi ? v : null;
  };
  const id = newSosId();
  const photos = [];
  for (const slot of SOS_SLOTS) {
    const f = form.get(slot);
    if (!f || typeof f === 'string') continue;
    const buf = await f.arrayBuffer();
    if (buf.byteLength > SOS_PHOTO_MAX) throw new HttpError(413, 'too_large');
    if (!isJpeg(buf)) throw new HttpError(400, 'not_jpeg');
    await env.MEDIA.put(`sos/${id}/${slot}.jpg`, buf, {
      httpMetadata: { contentType: 'image/jpeg' }, customMetadata: { uid: user.uid },
    });
    photos.push(slot);
  }
  const at = new Date(String(form.get('at') || ''));
  const createdAt = new Date().toISOString();
  const meta = {
    uid: user.uid,
    at: Number.isNaN(at.getTime()) ? createdAt : at.toISOString(),
    createdAt,
    lat: num('lat', -90, 90),
    lng: num('lng', -180, 180),
    accuracy: num('accuracy', 0, 100000),
    photos,
  };
  await env.MEDIA.put(`sos/${id}/meta.json`, JSON.stringify(meta), {
    httpMetadata: { contentType: 'application/json' }, customMetadata: { uid: user.uid },
  });
  await env.MEDIA.put(`sosu/${user.uid}/${Date.now()}-${id}`, '');
  return json({ id, url: `${url.origin}/s/${id}`, expiresAt: new Date(Date.now() + SOS_TTL_MS).toISOString() });
}

async function sosDeleteRoute(env, user, p) {
  const id = p.slice('/sos/'.length);
  if (!validSosId(id) || !env.MEDIA) throw new HttpError(400, 'bad_id');
  const meta = await sosMeta(env, id);
  if (meta && meta.uid !== user.uid) throw new HttpError(403, 'not_yours');
  if (meta) await sosDelete(env, id);
  return json({ ok: true });
}

/** Partie publique : page et photos, seulement avec l'identifiant secret. */
async function sosPublic(req, env, p) {
  const m = /^\/s\/([A-Za-z0-9_-]{22})(?:\/(front|back)\.jpg)?$/.exec(p);
  if (!m || req.method !== 'GET' || !env.MEDIA) return null;
  const meta = await sosMeta(env, m[1]);
  if (!meta) {
    return new Response('<!DOCTYPE html><meta charset="utf-8"><p>Alerte expirée ou supprimée. / انتهت صلاحية التنبيه.</p>',
      { status: 404, headers: { 'content-type': 'text/html; charset=utf-8', ...privateHeaders } });
  }
  if (!m[2]) {
    return new Response(sosPage(meta, m[1]), {
      headers: {
        'content-type': 'text/html; charset=utf-8',
        'content-security-policy': "default-src 'none'; img-src 'self'; style-src 'unsafe-inline'",
        ...privateHeaders,
      },
    });
  }
  const o = await env.MEDIA.get(`sos/${m[1]}/${m[2]}.jpg`);
  if (!o) return json({ error: 'not_found' }, 404);
  return new Response(o.body, { headers: { 'content-type': 'image/jpeg', ...privateHeaders } });
}


// ------------------------------------------------- Suppression du compte

/** Tous les documents sous [parent] (sous-collections comprises). */
async function listTree(env, parent) {
  const out = [];
  const ids = await fs(env, 'POST', `${parent}:listCollectionIds`, { pageSize: 100 });
  for (const id of ids?.collectionIds || []) {
    let token = '';
    do {
      const q = `${parent}/${id}?pageSize=300&showMissing=true&mask.fieldPaths=__name__` +
        (token ? `&pageToken=${encodeURIComponent(token)}` : '');
      const d = await fs(env, 'GET', q);
      for (const x of d?.documents || []) {
        out.push(...(await listTree(env, x.name)));
        out.push(x.name);
      }
      token = d?.nextPageToken || '';
    } while (token);
  }
  return out;
}

async function commitWrites(env, writes) {
  for (let i = 0; i < writes.length; i += 400) {
    await fs(env, 'POST', `${fsRoot(env)}:commit`, { writes: writes.slice(i, i + 400) });
  }
}

/** Documents d'une collection où uid == [uid] (index simple automatique). */
async function byUid(env, parent, collection, uid) {
  const d = await fs(env, 'POST', `${parent}:runQuery`, {
    structuredQuery: {
      from: [{ collectionId: collection }],
      where: { fieldFilter: { field: { fieldPath: 'uid' }, op: 'EQUAL', value: { stringValue: uid } } },
      limit: 500,
    },
  });
  return (d || []).filter((x) => x.document).map((x) => x.document);
}

async function r2DeletePrefix(env, prefix) {
  if (!env.MEDIA) return;
  let cursor;
  do {
    const l = await env.MEDIA.list({ prefix, cursor });
    if (l.objects.length) await env.MEDIA.delete(l.objects.map((o) => o.key));
    cursor = l.truncated ? l.cursor : undefined;
  } while (cursor);
}

/**
 * Supprime le compte : données privées (users/{uid} et sous-collections),
 * photos et vidéos du carnet, photos de la base partagée, alertes SOS,
 * interventions non validées, puis le compte Firebase Auth.
 * Les interventions déjà validées restent dans l'historique du VIN, sans
 * lien avec la personne (uid remplacé). Les paiements restent archivés
 * (obligation comptable), rattachés à un compte qui n'existe plus.
 */
async function deleteAccount(env, uid) {
  const root = fsRoot(env);
  const user = `${root}/users/${uid}`;

  // Véhicules du carnet : pour retrouver les interventions publiées.
  const garage = await fs(env, 'GET', `${user}/garage?pageSize=300&mask.fieldPaths=__name__`);
  const vins = (garage?.documents || []).map((x) => x.name.split('/').pop());
  const writes = [];
  for (const vin of vins) {
    for (const e of await byUid(env, `${root}/vehicles/${vin}`, 'maintenance', uid)) {
      const status = e.fields?.status?.stringValue;
      if (status === 'approved') {
        writes.push({
          update: { name: e.name, fields: { uid: { stringValue: 'compte-supprime' } } },
          updateMask: { fieldPaths: ['uid'] },
        });
      } else {
        for (const f of await listTree(env, e.name)) writes.push({ delete: f });
        writes.push({ delete: e.name });
      }
    }
  }
  for (const c of await byUid(env, root, 'catalog', uid)) {
    const key = c.fields?.key?.stringValue;
    if (key && env.MEDIA) await env.MEDIA.delete(key);
    writes.push({ delete: c.name });
  }
  for (const name of await listTree(env, user)) writes.push({ delete: name });
  writes.push({ delete: user });
  await commitWrites(env, writes);

  await r2DeletePrefix(env, `m/${uid}/`);
  if (env.MEDIA) {
    await sosKeyRevoke(env, { uid });
    const l = await env.MEDIA.list({ prefix: `sosu/${uid}/`, limit: 1000 });
    for (const o of l.objects || []) {
      const m = /\/\d+-([A-Za-z0-9_-]{22})$/.exec(o.key);
      if (m) await sosDelete(env, m[1]);
      await env.MEDIA.delete(o.key);
    }
  }

  const r = await fetch(
    `https://identitytoolkit.googleapis.com/v1/projects/${env.FIREBASE_PROJECT_ID}/accounts:delete`, {
      method: 'POST',
      headers: {
        authorization: `Bearer ${await gToken(env, 'https://www.googleapis.com/auth/cloud-platform')}`,
        'content-type': 'application/json',
      },
      body: JSON.stringify({ localId: uid }),
    });
  if (!r.ok && r.status !== 404) throw new HttpError(503, `auth_delete_${r.status}`);
}

// ---------------------------------------------------------- Pages web

const esc = (s) => String(s).replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]));

function htmlPage(lang, title, body) {
  const dir = lang === 'ar' ? 'rtl' : 'ltr';
  const langs = ['fr', 'ar', 'en', 'zh'].map((l) => `<a href="?lang=${l}">${l.toUpperCase()}</a>`).join(' · ');
  return new Response(`<!DOCTYPE html><html lang="${lang}" dir="${dir}"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1"><title>${esc(title)} – CarAudit365</title>
<style>body{font:16px/1.6 system-ui,sans-serif;max-width:760px;margin:0 auto;padding:24px;color:#111;background:#f5f5f2}
h1{font-size:26px}h2{font-size:19px;margin-top:28px}p{white-space:pre-line}.m{color:#666;font-size:14px}
header{display:flex;justify-content:space-between;align-items:center}b.y{color:#d9a800}</style></head>
<body><header><strong><b class="y">CAR</b>AUDIT365</strong><nav class="m">${langs}</nav></header>${body}</body></html>`,
  { headers: { 'content-type': 'text/html; charset=utf-8', 'cache-control': 'public, max-age=3600' } });
}

function legalPage(kind, lang) {
  const d = LEGAL[`${kind}_${lang}`];
  if (!d) return null;
  const sections = d.sections.map(([h, t]) => `<h2>${esc(h)}</h2><p>${esc(t)}</p>`).join('');
  return htmlPage(lang, d.title, `<h1>${esc(d.title)}</h1><p class="m">${esc(d.updated)}</p>` +
    (d.notice ? `<p class="m">${esc(d.notice)}</p>` : '') + sections);
}

const DELETE_PAGE = {
  fr: ['Supprimer votre compte CarAudit365',
    `Dans l'application : Compte > Supprimer mon compte, puis confirmez. La suppression est immédiate.

Sont supprimés : votre compte (Google ou e-mail), vos réglages, vos rapports achetés et crédits restants, vos factures enregistrées dans l'application, votre carnet d'entretien (véhicules, dépenses, photos, vidéos, rappels), votre contact d'urgence et vos alertes, vos photos de la base partagée et vos interventions non validées.

Sont conservés : les interventions déjà validées dans l'historique d'un VIN, sans aucun lien avec vous ; les données de paiement exigées par la loi (obligations comptables et fiscales), pendant la durée légale.

Vous ne pouvez plus ouvrir l'application ? Écrivez à dpo@caraudit365.com depuis l'adresse de votre compte en demandant la suppression : elle est faite sous 30 jours.`],
  ar: ['حذف حسابك في CarAudit365',
    `في التطبيق: الحساب > حذف حسابي، ثم أكّد. يتم الحذف فورًا.

يُحذف: حسابك (Google أو البريد الإلكتروني)، إعداداتك، التقارير المشتراة والرصيد المتبقي، الفواتير المحفوظة في التطبيق، دفتر الصيانة (المركبات، المصاريف، الصور، الفيديوهات، التذكيرات)، جهة اتصال الطوارئ والتنبيهات، صورك في القاعدة المشتركة والتدخلات غير المعتمدة.

يُحتفظ بـ: التدخلات المعتمدة في سجل رقم الهيكل دون أي صلة بك؛ بيانات الدفع التي يفرضها القانون طوال المدة القانونية.

لا يمكنك فتح التطبيق؟ راسل dpo@caraudit365.com من عنوان حسابك طالبًا الحذف، ويتم خلال 30 يومًا.`],
  en: ['Delete your CarAudit365 account',
    `In the app: Account > Delete my account, then confirm. Deletion is immediate.

Deleted: your account (Google or email), your settings, purchased reports and remaining credits, invoices stored in the app, your maintenance log (vehicles, expenses, photos, videos, reminders), your emergency contact and alerts, your photos in the shared database and your unapproved entries.

Kept: entries already approved in a VIN's history, with no link to you; payment records required by law (accounting and tax obligations), for the legal period.

Can't open the app? Email dpo@caraudit365.com from your account address asking for deletion: it is done within 30 days.`],
  zh: ['删除您的 CarAudit365 账户',
    `在应用中：账户 > 删除我的账户，然后确认。立即删除。

删除内容：您的账户（Google 或电子邮件）、设置、已购买的报告和剩余点数、应用中保存的发票、保养记录（车辆、费用、照片、视频、提醒）、紧急联系人和警报、您在共享库中的照片以及未审核的记录。

保留内容：已审核并进入车辆识别码历史的记录（与您无任何关联）；法律要求的付款记录（会计和税务义务），保留法定期限。

无法打开应用？请用账户邮箱发送邮件至 dpo@caraudit365.com 申请删除，我们将在 30 天内完成。`],
};

function webPage(p, url) {
  const q = url.searchParams.get('lang');
  const lang = ['fr', 'ar', 'en', 'zh'].includes(q) ? q : 'fr';
  const m = /^\/legal\/(privacy|terms|cookies)\/?$/.exec(p);
  if (m) return legalPage(m[1], lang);
  if (p === '/account/delete' || p === '/account/delete/') {
    const [t, b] = DELETE_PAGE[lang];
    return htmlPage(lang, t, `<h1>${esc(t)}</h1><p>${esc(b)}</p>`);
  }
  return null;
}

async function route(req, env) {
  const url = new URL(req.url);
  const p = url.pathname;

  if (req.method === 'GET' && p === '/') return json({ ok: true, service: 'caraudit365' });
  if (req.method === 'GET') {
    const page = webPage(p, url);
    if (page) return page;
  }

  if (p.startsWith('/s/')) {
    const r = await sosPublic(req, env, p);
    if (r) return r;
    return json({ error: 'not_found' }, 404);
  }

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

  // Alerte envoyée par le téléphone, application fermée : clé d'alerte.
  if ((p === '/sos' || /^\/sos\/[A-Za-z0-9_-]{22}$/.test(p)) && req.headers.get('x-sos-key')) {
    const keyed = await sosKeyUser(req, env);
    if (req.method === 'POST' && p === '/sos') return sosCreate(req, env, keyed, url);
    if (req.method === 'DELETE') return sosDeleteRoute(env, keyed, p);
  }

  const user = await requireUser(req, env);

  if (req.method === 'GET' && p === '/me') {
    const d = await fs(env, 'GET', `${fsRoot(env)}/users/${user.uid}/unlocked?pageSize=300`);
    const vins = (d?.documents || []).map((x) => x.name.split('/').pop());
    return json({ credits: await credits(env, user.uid), unlocked: vins });
  }

  if (req.method === 'DELETE' && p === '/account') {
    await deleteAccount(env, user.uid);
    return json({ ok: true });
  }

  if (p === '/media' || p.startsWith('/media/')) return media(req, env, user, url);
  if (req.method === 'PUT' && p === '/catalog') return catalogPut(req, env, user, url);
  if (req.method === 'POST' && p === '/sos') return sosCreate(req, env, user, url);
  if (p === '/sos/key') {
    if (req.method === 'POST') return sosKeyCreate(env, user);
    if (req.method === 'DELETE') {
      if (env.MEDIA) await sosKeyRevoke(env, user);
      return json({ ok: true });
    }
  }
  if (req.method === 'DELETE' && p.startsWith('/sos/')) return sosDeleteRoute(env, user, p);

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

  if (req.method === 'POST' && p === '/garage/checkout') {
    const vin = normalizeVin(body.vin);
    if (!vin) throw new HttpError(400, 'bad_vin');
    const method = body.method === 'cib' ? 'cib' : 'edahabia';
    const locale = ['ar', 'en', 'fr'].includes(body.locale) ? body.locale : 'fr';
    const c = await chargily(env, 'POST', '/checkouts', {
      amount: GARAGE_PRICE,
      currency: 'dzd',
      payment_method: method,
      success_url: SUCCESS_URL,
      failure_url: FAILURE_URL,
      webhook_endpoint: `${url.origin}/webhook`,
      locale,
      description: `CarAudit365 - carnet d'entretien, 1 véhicule, 1 an (${vin})`,
      metadata: { uid: user.uid, kind: 'garage', vin },
    });
    return json({
      id: c.id, checkout_url: String(c.checkout_url || '').replace(/^http:\/\//i, 'https://'),
      amount: GARAGE_PRICE,
    });
  }

  if (req.method === 'POST' && p === '/verify') {
    const id = String(body.id || '');
    if (!id) throw new HttpError(400, 'bad_id');
    const c = await chargily(env, 'GET', `/checkouts/${encodeURIComponent(id)}`);
    if ((c.metadata || {}).uid !== user.uid) throw new HttpError(403, 'not_yours');
    if (c.status === 'paid') await creditPayment(env, c);
    let expiresAt = null;
    if ((c.metadata || {}).kind === 'garage') {
      const vin = normalizeVin(c.metadata.vin);
      const d = vin && await fs(env, 'GET', `${fsRoot(env)}/users/${user.uid}/vehicleSubs/${vin}`);
      expiresAt = d ? fieldsToObj(d.fields).expiresAt || null : null;
    }
    return json({
      status: c.status, reports: Number((c.metadata || {}).reports || 0),
      kind: (c.metadata || {}).kind || 'reports', expiresAt,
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
