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
//
// Stockage R2 : liaison (binding) MEDIA vers le bucket caraudit365-media.
// Secrets (wrangler secret put) : CHARGILY_SECRET_KEY, FIREBASE_SERVICE_ACCOUNT
// Variable : FIREBASE_PROJECT_ID

import {
  MEDIA_LIMITS, MEDIA_TYPES, buildMediaKey, mediaKind, parseMediaKey, sha256Hex, validEntryId,
  buildCatalogKey, parseCatalogKey, validSlug,
  SOS_TTL_MS, SOS_PHOTO_MAX, SOS_PER_HOUR, newSosId, newSosKey, validSosId, isJpeg, sosPage,
  OFFERS, GARAGE_PRICE, extendGarageExpiry, chargilyBase,
  normalizeDzMobile, newOtp, phoneUid, signCustomToken, OTP_TTL_MS, OTP_MAX_TRIES, OTP_RESEND_MS,
  OTP_PER_HOUR, sha256Hex as _sha256Hex, enc as _enc, fieldsToObj, normalizeVin, objToFields,
  signServiceJwt, verifyChargilySignature, verifyFirebaseIdToken,
} from './lib.js';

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

// ------------------------------------------- Connexion par SMS (numéro)
// Secrets Cloudflare : TWILIO_ACCOUNT_SID, TWILIO_AUTH_TOKEN, et TWILIO_FROM
// (numéro Twilio ou nom d'expéditeur, ex. « CarAudit »).

const otpHash = async (phone, code, salt) =>
  _sha256Hex(_enc.encode(`${salt}:${phone}:${code}`));

async function sendSms(env, to, body) {
  if (!env.TWILIO_ACCOUNT_SID || !env.TWILIO_AUTH_TOKEN || !env.TWILIO_FROM) {
    throw new HttpError(503, 'sms_not_configured');
  }
  const r = await fetch(
    `https://api.twilio.com/2010-04-01/Accounts/${encodeURIComponent(env.TWILIO_ACCOUNT_SID)}/Messages.json`, {
      method: 'POST',
      headers: {
        authorization: `Basic ${btoa(`${env.TWILIO_ACCOUNT_SID}:${env.TWILIO_AUTH_TOKEN}`)}`,
        'content-type': 'application/x-www-form-urlencoded',
      },
      body: new URLSearchParams({ To: to, From: env.TWILIO_FROM, Body: body }).toString(),
    });
  if (!r.ok) throw new HttpError(502, `sms_${r.status}`);
}

async function phoneStart(req, env, body) {
  const phone = normalizeDzMobile(body.phone);
  if (!phone) throw new HttpError(400, 'bad_phone');
  const id = (await _sha256Hex(_enc.encode(phone))).slice(0, 40);
  const ipId = (await _sha256Hex(_enc.encode(`ip:${req.headers.get('cf-connecting-ip') || '?'}`))).slice(0, 40);
  const now = Date.now();
  const code = newOtp();
  const salt = crypto.randomUUID();
  const hash = await otpHash(phone, code, salt);
  const res = await txn(env, async (get, root) => {
    const cur = (await get(`otp/${id}`)) || {};
    const ip = (await get(`otpIp/${ipId}`)) || {};
    if (cur.sentAt && now - Number(cur.sentAt) < OTP_RESEND_MS) return { writes: [], result: 'wait' };
    const fresh = (x) => x.hourStart && now - Number(x.hourStart) < 3600000;
    const n = fresh(cur) ? Number(cur.hourCount || 0) : 0;
    const ni = fresh(ip) ? Number(ip.hourCount || 0) : 0;
    if (n >= OTP_PER_HOUR || ni >= OTP_PER_HOUR * 4) return { writes: [], result: 'limit' };
    return {
      writes: [
        upsert(root, `otp/${id}`, {
          hash, salt, sentAt: now, expiresAt: now + OTP_TTL_MS, tries: 0,
          hourStart: fresh(cur) ? Number(cur.hourStart) : now, hourCount: n + 1,
        }),
        upsert(root, `otpIp/${ipId}`, { hourStart: fresh(ip) ? Number(ip.hourStart) : now, hourCount: ni + 1 }),
      ],
      result: 'ok',
    };
  });
  if (res === 'wait') throw new HttpError(429, 'wait');
  if (res === 'limit') throw new HttpError(429, 'too_many');
  await sendSms(env, phone, `CarAudit365 : ton code de connexion est ${code}. Il expire dans 5 minutes. Ne le donne à personne.`);
  return json({ ok: true, phone, resendIn: OTP_RESEND_MS / 1000 });
}

async function phoneVerify(env, body) {
  const phone = normalizeDzMobile(body.phone);
  const code = String(body.code || '').replace(/\D/g, '');
  if (!phone || code.length !== 6) throw new HttpError(400, 'bad_code');
  const id = (await _sha256Hex(_enc.encode(phone))).slice(0, 40);
  const now = Date.now();
  const ok = await txn(env, async (get, root) => {
    const cur = await get(`otp/${id}`);
    if (!cur || !cur.hash || now > Number(cur.expiresAt) || Number(cur.tries) >= OTP_MAX_TRIES) {
      return { writes: [], result: 'expired' };
    }
    const good = (await otpHash(phone, code, cur.salt)) === cur.hash;
    return {
      // Bon code : il ne resservira pas. Mauvais : un essai de moins.
      writes: [upsert(root, `otp/${id}`, good
        ? { hash: '', expiresAt: 0, tries: Number(cur.tries) }
        : { tries: Number(cur.tries || 0) + 1 })],
      result: good ? 'ok' : 'bad',
    };
  });
  if (ok === 'expired') throw new HttpError(410, 'expired');
  if (ok === 'bad') throw new HttpError(401, 'bad_code');
  const sa = JSON.parse(env.FIREBASE_SERVICE_ACCOUNT);
  const uid = await phoneUid(phone);
  const token = await signCustomToken(sa, uid, { phone });
  return json({ token, uid });
}

async function route(req, env) {
  const url = new URL(req.url);
  const p = url.pathname;

  if (req.method === 'GET' && p === '/') return json({ ok: true, service: 'caraudit365' });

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

  if (req.method === 'POST' && (p === '/phone/start' || p === '/phone/verify')) {
    const b = await req.json().catch(() => ({}));
    return p === '/phone/start' ? phoneStart(req, env, b) : phoneVerify(env, b);
  }

  const user = await requireUser(req, env);

  if (req.method === 'GET' && p === '/me') {
    const d = await fs(env, 'GET', `${fsRoot(env)}/users/${user.uid}/unlocked?pageSize=300`);
    const vins = (d?.documents || []).map((x) => x.name.split('/').pop());
    return json({ credits: await credits(env, user.uid), unlocked: vins });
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
