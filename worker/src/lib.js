// Fonctions utilitaires du serveur CarAudit365 (sans dépendance externe).

/** Offres officielles : le prix est fixé ici, jamais par l'application. */
export const OFFERS = {
  1: 5000,
  2: 9000,
  5: 22000,
};

export const enc = new TextEncoder();

export function b64url(bytes) {
  const b = typeof bytes === 'string' ? enc.encode(bytes) : new Uint8Array(bytes);
  let s = '';
  for (const x of b) s += String.fromCharCode(x);
  return btoa(s).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
}

export function b64urlDecode(s) {
  s = s.replace(/-/g, '+').replace(/_/g, '/');
  while (s.length % 4) s += '=';
  const bin = atob(s);
  const out = new Uint8Array(bin.length);
  for (let i = 0; i < bin.length; i++) out[i] = bin.charCodeAt(i);
  return out;
}

export function toHex(buf) {
  return [...new Uint8Array(buf)].map((b) => b.toString(16).padStart(2, '0')).join('');
}

/** Comparaison en temps constant. */
export function safeEqual(a, b) {
  if (typeof a !== 'string' || typeof b !== 'string' || a.length !== b.length) return false;
  let r = 0;
  for (let i = 0; i < a.length; i++) r |= a.charCodeAt(i) ^ b.charCodeAt(i);
  return r === 0;
}

/** Signature Chargily : HMAC-SHA256(corps brut, clé secrète), en hexadécimal. */
export async function chargilySignature(rawBody, secretKey) {
  const key = await crypto.subtle.importKey(
    'raw', enc.encode(secretKey), { name: 'HMAC', hash: 'SHA-256' }, false, ['sign']);
  return toHex(await crypto.subtle.sign('HMAC', key, enc.encode(rawBody)));
}

export async function verifyChargilySignature(rawBody, header, secretKey) {
  if (!header) return false;
  return safeEqual(await chargilySignature(rawBody, secretKey), header.trim().toLowerCase());
}

export function chargilyBase(secretKey) {
  return secretKey.startsWith('live_')
    ? 'https://pay.chargily.net/api/v2'
    : 'https://pay.chargily.net/test/api/v2';
}

export function normalizeVin(v) {
  const s = String(v || '').toUpperCase().replace(/[^A-Z0-9]/g, '');
  return /^[A-HJ-NPR-Z0-9]{17}$/.test(s) ? s : null;
}

// ---------------------------------------------------------------- JWT

function pemToDer(pem) {
  const body = pem.replace(/-----[^-]+-----/g, '').replace(/\s+/g, '');
  return b64urlDecode(body.replace(/\+/g, '-').replace(/\//g, '_'));
}

/** JWT signé RS256 avec la clé privée du compte de service Google. */
export async function signServiceJwt(sa, scope, now = Math.floor(Date.now() / 1000)) {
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
export async function verifyFirebaseIdToken(token, projectId, jwks, now = Math.floor(Date.now() / 1000)) {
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
export function fromFs(v) {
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

export function fieldsToObj(fields) {
  const o = {};
  for (const [k, v] of Object.entries(fields || {})) o[k] = fromFs(v);
  return o;
}

/** JavaScript → valeur Firestore (REST). */
export function toFs(v) {
  if (v === null || v === undefined) return { nullValue: null };
  if (typeof v === 'boolean') return { booleanValue: v };
  if (typeof v === 'number') return Number.isInteger(v) ? { integerValue: String(v) } : { doubleValue: v };
  if (v instanceof Date) return { timestampValue: v.toISOString() };
  if (Array.isArray(v)) return { arrayValue: { values: v.map(toFs) } };
  if (typeof v === 'object') return { mapValue: { fields: objToFields(v) } };
  return { stringValue: String(v) };
}

export function objToFields(o) {
  const f = {};
  for (const [k, v] of Object.entries(o)) f[k] = toFs(v);
  return f;
}

// ---------------------------------------------------------------- Médias
// Photos et vidéos du carnet d'entretien, stockées dans Cloudflare R2.
export const MEDIA_LIMITS = { photo: 10 * 1024 * 1024, video: 60 * 1024 * 1024 };
export const MEDIA_TYPES = {
  jpg: 'image/jpeg', jpeg: 'image/jpeg', png: 'image/png', webp: 'image/webp', heic: 'image/heic',
  mp4: 'video/mp4', mov: 'video/quicktime', '3gp': 'video/3gpp', webm: 'video/webm',
};
const ID_RE = /^[A-Za-z0-9_-]{1,64}$/;

export function mediaKind(ext) {
  const t = MEDIA_TYPES[String(ext || '').toLowerCase()];
  return t ? (t.startsWith('video/') ? 'video' : 'photo') : null;
}

/** Clé R2 : m/{uid}/{vin}/{entrée}/{hash16}-{aléa}.{ext} */
export function buildMediaKey(uid, vin, entry, sha256, ext, rand) {
  return `m/${uid}/${vin}/${entry}/${sha256.slice(0, 16)}-${rand}.${ext.toLowerCase()}`;
}

/** Retourne {uid, vin, entry} ou null si la clé n'est pas valide. */
export function parseMediaKey(key) {
  const m = /^m\/([^/]{1,128})\/([A-HJ-NPR-Z0-9]{17})\/([A-Za-z0-9_-]{1,64})\/[a-f0-9]{16}-[a-z0-9]{6,16}\.[a-z0-9]{2,5}$/
    .exec(String(key || ''));
  return m ? { uid: m[1], vin: m[2], entry: m[3] } : null;
}

/** Photo de la base partagée : c/{marque}/{modele}/{sha16}-{rand}.jpg (sans VIN ni uid). */
const SLUG_RE = /^[a-z0-9]+(?:-[a-z0-9]+)*$/;
export function validSlug(s) { return typeof s === 'string' && s.length <= 40 && SLUG_RE.test(s); }
export function buildCatalogKey(make, model, sha256, rand) {
  return `c/${make}/${model}/${sha256.slice(0, 16)}-${rand}.jpg`;
}
export function parseCatalogKey(key) {
  const m = /^c\/([a-z0-9-]{1,40})\/([a-z0-9-]{1,40})\/[a-f0-9]{16}-[a-z0-9]{6,16}\.jpg$/.exec(String(key || ''));
  return m && validSlug(m[1]) && validSlug(m[2]) ? { make: m[1], model: m[2] } : null;
}

export function validEntryId(id) { return ID_RE.test(String(id || '')); }

export async function sha256Hex(buf) {
  return toHex(await crypto.subtle.digest('SHA-256', buf));
}
