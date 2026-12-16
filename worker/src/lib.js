// Fonctions utilitaires du serveur CarAudit365 (sans dépendance externe).

/** Offres officielles : le prix est fixé ici, jamais par l'application. */
export const OFFERS = {
  1: 5000,
  2: 9000,
  5: 22000,
};

/** Carnet : 2 véhicules gratuits, puis 500 DA par an et par véhicule. */
export const GARAGE_FREE = 2;
/** Abonnement carnet : 500 DA par an, 2 véhicules au plus par abonnement. */
export const GARAGE_PRICE = 500;
export const GARAGE_VEHICLES = 2;
export const GARAGE_DAYS = 365;

/** Nouvelle échéance d'un véhicule payé : +1 an à partir de l'échéance
 *  en cours si elle n'est pas passée, sinon à partir de maintenant. */
export function extendGarageExpiry(prev, now = new Date()) {
  const p = prev ? new Date(prev) : null;
  const base = p && !Number.isNaN(p.getTime()) && p > now ? p : now;
  return new Date(base.getTime() + GARAGE_DAYS * 86400000);
}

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

/** Code d'erreur Chargily lisible : chargily_530_1016 quand Cloudflare
 * donne son code 1xxx (1016 = serveur Chargily introuvable…). */
export function chargilyErrorCode(status, body) {
  const m = /error code:?\s*(1\d{3})/i.exec(String(body || ''));
  return m ? `chargily_${status}_${m[1]}` : `chargily_${status}`;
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

// ------------------------------------------------------- Alerte SOS
// Après un choc sans réponse : photos avant/arrière + position, visibles par
// le contact d'urgence via un lien privé, supprimées après 7 jours (loi 18-07).
export const SOS_TTL_MS = 7 * 24 * 3600 * 1000;
export const SOS_PHOTO_MAX = 4 * 1024 * 1024;
export const SOS_PER_HOUR = 5;
const SOS_ID_RE = /^[A-Za-z0-9_-]{22}$/;

export function newSosId() {
  return b64url(crypto.getRandomValues(new Uint8Array(16)));
}

/** Clé d'alerte (32 octets aléatoires) : seule son empreinte est stockée. */
export function newSosKey() {
  return b64url(crypto.getRandomValues(new Uint8Array(32)));
}

export function validSosId(id) { return SOS_ID_RE.test(String(id || '')); }

/** Vrai si les octets commencent comme un JPEG. */
export function isJpeg(bytes) {
  const b = new Uint8Array(bytes);
  return b.length > 3 && b[0] === 0xff && b[1] === 0xd8 && b[2] === 0xff;
}

export function escapeHtml(s) {
  return String(s ?? '').replace(/[&<>"']/g, (c) => (
    { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
}

/** Page vue par le contact d'urgence (français + arabe). */
export function sosPage(meta, id) {
  const at = new Date(meta.at || meta.createdAt);
  const fmt = (o) => new Intl.DateTimeFormat('fr-FR', { timeZone: 'Africa/Algiers', ...o }).format(at);
  const when = `${fmt({ day: '2-digit', month: '2-digit', year: 'numeric' })} ${fmt({ hour: '2-digit', minute: '2-digit' })}`;
  const until = new Intl.DateTimeFormat('fr-FR', { timeZone: 'Africa/Algiers', day: '2-digit', month: '2-digit', year: 'numeric' })
    .format(new Date(new Date(meta.createdAt).getTime() + SOS_TTL_MS));
  const hasPos = Number.isFinite(meta.lat) && Number.isFinite(meta.lng);
  const maps = hasPos ? `https://maps.google.com/?q=${meta.lat.toFixed(6)},${meta.lng.toFixed(6)}` : null;
  const photos = (meta.photos || []).map((slot) => {
    const label = slot === 'front' ? 'Caméra avant / الكاميرا الأمامية' : 'Caméra arrière / الكاميرا الخلفية';
    return `<figure><img src="/s/${id}/${slot}.jpg" alt="${escapeHtml(label)}"><figcaption>${escapeHtml(label)}</figcaption></figure>`;
  }).join('');
  return `<!DOCTYPE html>
<html lang="fr"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<meta name="robots" content="noindex,nofollow">
<title>Alerte SOS – CarAudit365</title>
<style>
body{font-family:system-ui,-apple-system,Segoe UI,Roboto,sans-serif;margin:0;background:#f4f4f5;color:#0a0a0a}
header{background:#e11d48;color:#fff;padding:18px 16px}
h1{margin:0;font-size:22px}
main{padding:16px;max-width:640px;margin:auto}
.card{background:#fff;border-radius:14px;padding:14px;margin-bottom:14px}
.ar{direction:rtl;text-align:right}
a.btn{display:block;text-align:center;padding:14px;border-radius:12px;margin:8px 0;font-weight:700;text-decoration:none}
.call{background:#e11d48;color:#fff}.map{background:#facc15;color:#0a0a0a}
figure{margin:0 0 12px}img{width:100%;border-radius:12px;background:#ddd}
figcaption{font-size:13px;color:#555;margin-top:4px}
small{color:#666}
</style></head><body>
<header><h1>Alerte SOS – choc ou chute détecté</h1><div class="ar">تنبيه طوارئ – تم رصد صدمة أو سقوط</div></header>
<main>
<div class="card">
<p>Le téléphone de la personne qui t'a choisi comme contact d'urgence a détecté un choc violent ou une chute le <b>${escapeHtml(when)}</b> (heure d'Algérie), sans réponse de sa part.</p>
<p><b>Appelle-la d'abord.</b> Si elle ne répond pas, préviens les secours avec la position ci-dessous.</p>
<p class="ar">اتصل بها أولاً. إذا لم تجب، اتصل بالنجدة مع الموقع أدناه.</p>
</div>
<div class="card">
${maps ? `<a class="btn map" href="${maps}">Voir la position / عرض الموقع</a><small>Précision ± ${escapeHtml(Math.round(meta.accuracy || 0))} m</small>` : '<p>Position indisponible / الموقع غير متوفر</p>'}
<a class="btn call" href="tel:14">14 – Protection civile / الحماية المدنية</a>
<a class="btn call" href="tel:17">17 – Police / الشرطة</a>
<a class="btn call" href="tel:1055">1055 – Gendarmerie / الدرك الوطني</a>
</div>
${photos ? `<div class="card">${photos}</div>` : ''}
<p><small>Lien privé : ne le partage qu'avec les secours. Photos et position supprimées automatiquement le ${escapeHtml(until)}. – CarAudit365</small></p>
</main></body></html>`;
}

/** Conversation du Marketplace : « {annonce}_{acheteur} ». */
const THREAD_RE = /^[A-Za-z0-9_-]{3,160}$/;
export function validThreadId(id) { return typeof id === 'string' && THREAD_RE.test(id); }

/** Média chiffré d'une conversation : x/{conversation}/{sha16}-{aléa}.bin */
export function buildChatKey(thread, sha256, rand) {
  return `x/${thread}/${sha256.slice(0, 16)}-${rand}.bin`;
}
export function parseChatKey(key) {
  const m = /^x\/([A-Za-z0-9_-]{3,160})\/[a-f0-9]{16}-[a-z0-9]{6,16}\.bin$/.exec(String(key || ''));
  return m ? { thread: m[1] } : null;
}
/** Taille maximale d'un média chiffré de la messagerie (vidéo comprise). */
export const CHAT_MEDIA_LIMIT = 30 * 1024 * 1024;

// ------------------------------------------------ Comptes professionnels
/** Abonnement professionnel Marketplace : 5000 DA pour 30 jours. */
export const PRO_PRICE = 5000;
export const PRO_DAYS = 30;

/** Nouvelle échéance : +[days] jours depuis l'échéance en cours si elle
 *  n'est pas passée, sinon depuis maintenant. */
export function extendExpiry(prev, days, now = new Date()) {
  const p = prev ? new Date(prev) : null;
  const base = p && !Number.isNaN(p.getTime()) && p > now ? p : now;
  return new Date(base.getTime() + days * 86400000);
}

export const PRO_DOC_KINDS = ['rc', 'nif', 'nis'];
export const PRO_DOC_TYPES = { jpg: 'image/jpeg', png: 'image/png', pdf: 'application/pdf' };
export const PRO_DOC_LIMIT = 8 * 1024 * 1024;

/** Vérifie le contenu réel du fichier (JPEG, PNG ou PDF). */
export function proDocMatches(ext, bytes) {
  const b = new Uint8Array(bytes);
  if (ext === 'jpg') return isJpeg(b);
  if (ext === 'png') return b.length > 4 && b[0] === 0x89 && b[1] === 0x50 && b[2] === 0x4e && b[3] === 0x47;
  if (ext === 'pdf') return b.length > 4 && b[0] === 0x25 && b[1] === 0x50 && b[2] === 0x44 && b[3] === 0x46;
  return false;
}

/** Document fiscal PRIVÉ : pro/{uid}/{type}-{sha16}-{aléa}.{ext} */
export function buildProDocKey(uid, kind, sha256, ext, rand) {
  return `pro/${uid}/${kind}-${sha256.slice(0, 16)}-${rand}.${ext}`;
}
export function parseProDocKey(key) {
  const m = /^pro\/([A-Za-z0-9]{1,128})\/(rc|nif|nis)-[a-f0-9]{16}-[a-z0-9]{6,16}\.(jpg|png|pdf)$/
    .exec(String(key || ''));
  return m ? { uid: m[1], kind: m[2], ext: m[3] } : null;
}

/** Média d'une annonce Marketplace (photo JPEG ou vidéo MP4) :
 *  mp/{uid}/{sha16}-{aléa}.{jpg|mp4} */
export function buildListingPhotoKey(uid, sha256, rand, ext = 'jpg') {
  return `mp/${uid}/${sha256.slice(0, 16)}-${rand}.${ext}`;
}
export function parseListingPhotoKey(key) {
  const m = /^mp\/([A-Za-z0-9]{1,128})\/[a-f0-9]{16}-[a-z0-9]{6,16}\.(jpg|mp4)$/.exec(String(key || ''));
  return m ? { uid: m[1], ext: m[2] } : null;
}
export const LISTING_VIDEO_LIMIT = 50 * 1024 * 1024;
/** Vidéo MP4/3GP : boîte « ftyp » au début du fichier. */
export function isMp4(bytes) {
  const b = new Uint8Array(bytes);
  return b.length > 12 && b[4] === 0x66 && b[5] === 0x74 && b[6] === 0x79 && b[7] === 0x70;
}
export const LISTING_PHOTO_LIMIT = 3 * 1024 * 1024;

// ---------------------------------------------- Achat de pièces (commission)
/** Commission CarAudit365 par catégorie (en %), sur le prix de l'article. */
export const COMMISSION_RATES = {
  spareParts: 5, oils: 5, consumables: 3, accessories: 3, tyres: 3, tools: 3,
};
export function commissionOf(category, price) {
  const rate = COMMISSION_RATES[category];
  if (rate === undefined) return null;
  return { rate, amount: Math.round((Number(price) * rate) / 100) };
}
export const DELIVERY_MODES = ['home', 'stopdesk'];
export const DELIVERY_FEE_MAX = 5000;

/** Mobile algérien : 05, 06 ou 07 + 8 chiffres (ou +213…). */
export function normalizeDzPhone(s) {
  const d = String(s || '').replace(/[\s.-]/g, '').replace(/^\+213/, '0').replace(/^00213/, '0');
  return /^0[5-7][0-9]{8}$/.test(d) ? d : null;
}

/** Adresse de livraison saisie par l'acheteur. null si incomplète. */
export function cleanShipping(delivery, s) {
  const t = (v, max) => String(v || '').trim().slice(0, max);
  const o = {
    name: t(s?.name, 60), phone: normalizeDzPhone(s?.phone), wilaya: t(s?.wilaya, 40),
    commune: t(s?.commune, 60), address: t(s?.address, 200), stopdesk: t(s?.stopdesk, 120),
  };
  if (o.name.length < 2 || !o.phone || !o.wilaya) return null;
  if (delivery === 'home' && (o.address.length < 4 || !o.commune)) return null;
  if (delivery === 'stopdesk' && o.stopdesk.length < 2) return null;
  return o;
}

export function newOrderId() {
  const b = crypto.getRandomValues(new Uint8Array(12));
  return [...b].map((x) => x.toString(16).padStart(2, '0')).join('');
}

// ------------------------------------------------------------ Invitations
/** Page publique d'invitation : https://…/i/{CODE} */
export function invitePage(code, downloadUrl) {
  const c = escapeHtml(code);
  const d = escapeHtml(downloadUrl || 'https://caraudit365.com');
  return `<!DOCTYPE html><html lang="fr"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>Invitation CarAudit365</title>
<style>body{margin:0;font-family:system-ui,sans-serif;background:#0b0b0c;color:#f4f4f1;display:flex;min-height:100vh;align-items:center;justify-content:center}
.c{max-width:420px;padding:28px;text-align:center}.k{font:700 34px/1.2 ui-monospace,monospace;letter-spacing:6px;color:#ffd42a;margin:18px 0}
a{display:inline-block;margin-top:18px;background:#ffd42a;color:#111;padding:14px 22px;border-radius:14px;font-weight:700;text-decoration:none}
p{color:#c9c9c4;line-height:1.5}</style></head><body><div class="c">
<h1>CarAudit365</h1><p>Un ami t'invite à rejoindre CarAudit365 : historique des véhicules, carnet d'entretien et Marketplace automobile en Algérie.</p>
<p dir="rtl">صديقك يدعوك للانضمام إلى CarAudit365.</p>
<div class="k">${c}</div><p>Ouvre l'application, puis Compte › « J'ai un code d'invitation », et saisis ce code.</p>
<a href="${d}">Télécharger CarAudit365</a></div></body></html>`;
}

// ---------------------------------------------------------------- appels
// Serveurs ICE pour les appels WebRTC : STUN public + relais TURN Cloudflare
// (identifiants temporaires). Le relais ne voit que du flux chiffré (SRTP).
export const DEFAULT_STUN = [{ urls: ['stun:stun.cloudflare.com:3478', 'stun:stun.l.google.com:19302'] }];
export const TURN_TTL = 6 * 3600;

/** Normalise la réponse de Cloudflare (ancien et nouveau format). */
export function normalizeIce(r) {
  const list = Array.isArray(r?.iceServers) ? r.iceServers : r?.iceServers ? [r.iceServers] : [];
  const out = [];
  for (const s of list) {
    const urls = (Array.isArray(s.urls) ? s.urls : [s.urls]).filter((u) => typeof u === 'string' && /^(stun|turns?):/.test(u));
    if (!urls.length) continue;
    out.push(s.username ? { urls, username: String(s.username), credential: String(s.credential || '') } : { urls });
  }
  return out;
}

// ---------------------------------------------------------------- push
// Textes des notifications (le contenu des messages reste chiffré : on
// n'annonce jamais le texte, seulement l'expéditeur).
const PUSH_TEXTS = {
  message: { fr: ['{n}', 'Nouveau message chiffré'], ar: ['{n}', 'رسالة مشفّرة جديدة'], en: ['{n}', 'New encrypted message'], zh: ['{n}', '新的加密消息'] },
  call_audio: { fr: ['Appel de {n}', 'Appel vocal entrant · touche pour répondre'], ar: ['مكالمة من {n}', 'مكالمة صوتية واردة · اضغط للرد'], en: ['Call from {n}', 'Incoming voice call · tap to answer'], zh: ['{n} 来电', '语音来电 · 点击接听'] },
  call_video: { fr: ['Appel vidéo de {n}', 'Appel vidéo entrant · touche pour répondre'], ar: ['مكالمة فيديو من {n}', 'مكالمة فيديو واردة · اضغط للرد'], en: ['Video call from {n}', 'Incoming video call · tap to answer'], zh: ['{n} 视频来电', '视频来电 · 点击接听'] },
  friend: { fr: ['Demande d\'ami', '{n} veut devenir ton ami'], ar: ['طلب صداقة', '{n} يريد أن يصبح صديقك'], en: ['Friend request', '{n} wants to be your friend'], zh: ['好友请求', '{n} 想加你为好友'] },
  friend_ok: { fr: ['Nouvel ami', '{n} a accepté ta demande'], ar: ['صديق جديد', '{n} قبل طلبك'], en: ['New friend', '{n} accepted your request'], zh: ['新好友', '{n} 接受了你的请求'] },
  order_paid: { fr: ['Nouvelle vente', '« {n} » a été payé : prépare l\'expédition'], ar: ['عملية بيع جديدة', 'تم دفع ثمن «{n}»: جهّز الشحن'], en: ['New sale', '"{n}" has been paid: get it ready to ship'], zh: ['新订单', '“{n}”已付款：请准备发货'] },
  order_shipped: { fr: ['Commande expédiée', '« {n} » est en route'], ar: ['تم شحن الطلب', '«{n}» في الطريق'], en: ['Order shipped', '"{n}" is on its way'], zh: ['订单已发货', '“{n}”已发出'] },
  order_received: { fr: ['Commande reçue', 'L\'acheteur a reçu « {n} »'], ar: ['تم استلام الطلب', 'استلم المشتري «{n}»'], en: ['Order received', 'The buyer received "{n}"'], zh: ['订单已收货', '买家已收到“{n}”'] },
};
export const PUSH_KINDS = Object.keys(PUSH_TEXTS);

export function pushText(kind, lang, name) {
  const t = PUSH_TEXTS[kind];
  if (!t) return null;
  const [title, body] = t[lang] || t.fr;
  const n = String(name || '').slice(0, 60) || '—';
  return { title: title.replace('{n}', n), body: body.replace('{n}', n) };
}

// ---------------------------------------------------------------- Boost
// Mise en avant payante d'une publication (Reel, annonce voiture, pièce).
// Prix choisis par Luka le 2026-12-13 ; -20 % pour les pros abonnés.
export const BOOST_PRICES = { 1: 200, 3: 500, 7: 1000, 30: 3000 };
export const BOOST_PRO_DISCOUNT = 20; // %
export const BOOST_TARGETS = { reel: 'market_reels', car: 'market_listings', part: 'market_parts' };
export function boostPrice(days, pro) {
  const base = BOOST_PRICES[Number(days)];
  if (!base) return 0;
  return pro ? Math.round(base * (100 - BOOST_PRO_DISCOUNT) / 100) : base;
}
/** Abonnement pro actif : documents envoyés ou validés + abonnement payé. */
export function proIsActive(pro, now = new Date()) {
  if (!pro || !['pending', 'approved'].includes(pro.status)) return false;
  const until = pro.paidUntil ? new Date(pro.paidUntil) : null;
  return !!until && until > now;
}
export function validDocId(id) {
  return typeof id === 'string' && /^[A-Za-z0-9_-]{1,128}$/.test(id);
}

// ------------------------------------------------- Diagnostic de panne (IA)
//
// Les clés des IA restent dans le Worker (secrets) : ANTHROPIC_API_KEY
// (Claude), GEMINI_API_KEY (Gemini), OPENAI_API_KEY (ChatGPT). Chacune est
// facultative : une IA sans clé est sautée.

/** Crédits diagnostic (réservés aux véhicules avec carnet payé) : prix fixés ici. */
export const DIAG_OFFERS = { 1: 150, 5: 600 };
/** Diagnostic offert au premier achat du carnet d'un véhicule. */
export const DIAG_GIFT_ON_CARNET = 1;
/** Limite de sécurité par jour et par compte. */
export const DIAG_PER_DAY = 10;
/** Un diagnostic (session) : 2 h et 4 appels au plus (1 + questions). */
export const DIAG_SESSION_MS = 2 * 3600 * 1000;
export const DIAG_SESSION_CALLS = 4;
const DIAG_SESSION_RE = /^[A-Za-z0-9_-]{22}$/;
export function validDiagSession(id) { return DIAG_SESSION_RE.test(String(id || '')); }
export function newDiagSession() { return newSosId(); }
export const DIAG_MAX_ROUNDS = 2; // tours de questions avant le résultat
export const DIAG_PHOTO_MAX = 1_500_000; // octets, après décodage
export const DIAG_PHOTOS = 3;
export const DIAG_AUDIO_MAX = 2_500_000; // WAV 16 kHz mono ≈ 78 s
export const DIAG_BODY_MAX = 12 * 1024 * 1024;
export const DIAG_LANGS = { fr: 'français', ar: 'arabe (comprend aussi la darija algérienne)', en: 'anglais', zh: 'chinois simplifié' };
export const DIAG_SYMPTOMS = {
  stall: 'le moteur coupe / cale subitement',
  no_start: 'la voiture ne démarre pas',
  warning: 'un voyant est allumé au tableau de bord',
  noise: 'bruit anormal',
  smoke: 'fumée (échappement ou moteur)',
  overheat: 'surchauffe / température élevée',
  vibration: 'vibrations',
  power_loss: 'perte de puissance / à-coups',
  brakes: 'problème de freins',
  electric: 'panne électrique (batterie, phares, vitres…)',
  leak: 'fuite de liquide',
  smell: 'odeur anormale (brûlé, essence…)',
  gearbox: 'boîte de vitesses / embrayage',
  ac: 'climatisation',
  steering: 'direction / tenue de route',
};

const clip = (v, n) => String(v ?? '').replace(/[\u0000-\u0008\u000b-\u001f]/g, ' ').trim().slice(0, n);
const b64Len = (s) => Math.floor((s.length * 3) / 4) - (s.endsWith('==') ? 2 : s.endsWith('=') ? 1 : 0);
const B64_RE = /^[A-Za-z0-9+/]+={0,2}$/;

/** Vérifie et nettoie la demande de l'application. Lance Error(code) si invalide. */
export function cleanDiagRequest(b) {
  if (!b || typeof b !== 'object') throw new Error('bad_request');
  const lang = DIAG_LANGS[b.lang] ? b.lang : 'fr';
  const c = b.car && typeof b.car === 'object' ? b.car : {};
  const car = {
    make: clip(c.make, 40), model: clip(c.model, 60), year: Number(c.year) || null,
    engine: clip(c.engine, 60), fuel: clip(c.fuel, 30), gearbox: clip(c.gearbox, 30),
    km: Number.isFinite(Number(c.km)) && Number(c.km) >= 0 && Number(c.km) < 3e6 ? Math.round(Number(c.km)) : null,
  };
  if (car.year && (car.year < 1950 || car.year > 2100)) car.year = null;
  const symptoms = (Array.isArray(b.symptoms) ? b.symptoms : [])
    .filter((s) => typeof s === 'string' && DIAG_SYMPTOMS[s]).slice(0, 8);
  const text = clip(b.text, 1500);
  const history = (Array.isArray(b.history) ? b.history : []).slice(0, 15).map((h) => clip(h, 140)).filter(Boolean);
  const answers = (Array.isArray(b.answers) ? b.answers : []).slice(0, 12)
    .map((x) => ({ q: clip(x && x.q, 300), a: clip(x && x.a, 300) })).filter((x) => x.q && x.a);
  const photos = [];
  for (const p of (Array.isArray(b.photos) ? b.photos : []).slice(0, DIAG_PHOTOS)) {
    if (typeof p !== 'string' || !B64_RE.test(p)) throw new Error('bad_photo');
    if (b64Len(p) > DIAG_PHOTO_MAX) throw new Error('too_large');
    if (!p.startsWith('/9j/')) throw new Error('not_jpeg'); // FF D8 FF
    photos.push(p);
  }
  let audio = null;
  if (b.audio != null && b.audio !== '') {
    if (typeof b.audio !== 'string' || !B64_RE.test(b.audio)) throw new Error('bad_audio');
    if (b64Len(b.audio) > DIAG_AUDIO_MAX) throw new Error('too_large');
    if (!b.audio.startsWith('UklGR')) throw new Error('not_wav'); // "RIFF"
    audio = b.audio;
  }
  const audioNotes = clip(b.audioNotes, 2000);
  if (!symptoms.length && !text && !photos.length && !audio) throw new Error('empty');
  const round = Math.max(0, Math.min(DIAG_MAX_ROUNDS, Number(b.round) || 0));
  const vin = normalizeVin(b.vin) || null;
  const session = validDiagSession(b.session) ? b.session : null;
  return { vin, session, lang, car, symptoms, text, history, answers, photos, audio, audioNotes, round, final: !!b.final };
}

export function carLine(car) {
  return [car.make, car.model, car.year, car.engine, car.fuel, car.gearbox, car.km != null ? `${car.km} km` : '']
    .filter((x) => x !== '' && x != null).join(' · ') || 'non précisé';
}

/** Consigne pour l'écoute du son du moteur (Gemini ou ChatGPT audio). */
export function audioPrompt(r) {
  return [
    'Tu es un expert en diagnostic automobile à l\'oreille. L\'enregistrement vient du micro d\'un téléphone, près d\'une voiture.',
    `Véhicule : ${carLine(r.car)}.`,
    r.text ? `Ce que dit le conducteur : « ${r.text} ».` : '',
    'Décris objectivement ce que tu entends, en 120 mots au plus, en français :',
    '- est-ce bien un moteur / une voiture ? ralenti stable ou irrégulier ?',
    '- ratés (rythme irrégulier), cliquetis ou claquement (rapide, lié au régime ?), sifflement ou grincement (courroie, roulement), souffle (fuite d\'air ou d\'échappement), grondement, frottement métallique, démarreur qui tourne sans démarrer…',
    '- ton niveau de confiance (faible, moyen, élevé).',
    'Si l\'enregistrement est inexploitable (vent, voix, silence, trop court), dis-le simplement. Ne donne pas de diagnostic définitif.',
  ].filter(Boolean).join('\n');
}

export const DIAG_SYSTEM = [
  'Tu es « Diagnostic CarAudit365 », un mécanicien automobile expérimenté qui aide les conducteurs en Algérie à comprendre une panne AVANT d\'aller au garage.',
  'Parc courant : Renault, Dacia, Peugeot, Citroën, Hyundai, Kia, Volkswagen, Toyota, Chevrolet, Suzuki, Fiat, Seat, Skoda, Nissan, marques chinoises (Chery, Geely, JAC, Great Wall…). Carburants : essence, gasoil, GPL/Sirghaz. Climat chaud, routes poussiéreuses, carburant parfois de qualité variable.',
  'Règles :',
  '1. Sécurité d\'abord. Freins, direction, fumée, odeur d\'essence, surchauffe, voyant rouge (huile, température, batterie, freins), bruit métallique fort : urgence "red" et demande de s\'arrêter dès que possible en sécurité. Ne propose jamais une vérification dangereuse (pas d\'ouverture du bouchon de radiateur à chaud, pas de travail sous une voiture non calée, pas de flamme près du carburant ou du GPL).',
  '2. Tu ne vois pas la voiture : parle de causes probables, jamais de certitude. Classe 2 à 5 causes de la plus à la moins probable, en tenant compte du modèle, du kilométrage, de l\'historique d\'entretien, des photos et de l\'analyse du son si elles sont fournies.',
  '3. Si les informations ne suffisent pas et qu\'il reste des tours de questions, réponds kind="questions" avec 2 à 4 questions courtes et concrètes, chacune avec 2 à 5 réponses possibles très courtes (le conducteur touche une réponse). Sinon réponds kind="result".',
  '4. Vérifications simples que le conducteur peut faire lui-même sans outil ni danger (niveau d\'huile moteur froid, voyants, fusibles, cosses de batterie, jauge, fuites visibles…).',
  '5. Pièces : prix indicatifs en dinars algériens (DA) au marché algérien (pièce + main-d\'œuvre approximative), en fourchette. Mets une liste vide si tu ne sais pas.',
  '6. mechanicNotes : résumé technique pour le garagiste (symptômes, conditions d\'apparition, pistes, contrôles à faire : codes défaut OBD, pression carburant, test bobines, etc.).',
  '7. Langue : écris tout le texte destiné au conducteur dans la langue demandée, simplement, sans jargon. mechanicNotes peut rester en français (langue des garages en Algérie) si la langue demandée est l\'arabe.',
  '8. Pour kind="questions", remplis result avec des valeurs vides (urgency "green", textes vides, listes vides). Pour kind="result", questions est une liste vide.',
].join('\n');

/** Texte de la demande envoyé à l'IA principale. */
export function diagPrompt(r, audioNotes) {
  const left = DIAG_MAX_ROUNDS - r.round;
  return [
    `Langue de la réponse : ${DIAG_LANGS[r.lang]}.`,
    `Véhicule : ${carLine(r.car)}.`,
    r.history.length ? `Entretien récent (carnet) :\n- ${r.history.join('\n- ')}` : 'Entretien récent : inconnu.',
    r.symptoms.length ? `Symptômes choisis : ${r.symptoms.map((s) => DIAG_SYMPTOMS[s]).join(' ; ')}.` : '',
    r.text ? `Description du conducteur : « ${r.text} »` : '',
    r.photos.length ? `${r.photos.length} photo(s) jointe(s) (voyant, fuite, pièce, fumée…). Décris ce que tu y vois dans photoNotes.` : '',
    audioNotes ? `Analyse du son du moteur (par une autre IA, indicative) : ${audioNotes}` : '',
    r.answers.length ? `Réponses du conducteur à tes questions :\n${r.answers.map((x) => `- ${x.q} → ${x.a}`).join('\n')}` : '',
    left > 0 && !r.final
      ? `Tu peux encore poser des questions (${left} tour(s) restant(s)) si c'est vraiment utile.`
      : 'Plus de questions possibles : donne maintenant le résultat (kind="result").',
    'Réponds uniquement avec l\'objet JSON demandé.',
  ].filter(Boolean).join('\n\n');
}

const str = { type: 'string' };
const strs = { type: 'array', items: str };
const obj = (properties) => ({ type: 'object', additionalProperties: false, required: Object.keys(properties), properties });
export const DIAG_SCHEMA = obj({
  kind: { type: 'string', enum: ['questions', 'result'] },
  questions: { type: 'array', items: obj({ q: str, options: strs }) },
  result: obj({
    urgency: { type: 'string', enum: ['green', 'orange', 'red'] },
    urgencyText: str,
    summary: str,
    causes: { type: 'array', items: obj({ title: str, likelihood: { type: 'string', enum: ['high', 'medium', 'low'] }, why: str, check: str }) },
    selfChecks: strs,
    avoid: strs,
    parts: { type: 'array', items: obj({ name: str, minDa: { type: 'integer' }, maxDa: { type: 'integer' } }) },
    mechanicNotes: str,
    photoNotes: str,
    soundNotes: str,
  }),
});

/** Extrait l'objet JSON d'une réponse texte (même entourée de ```json). */
export function parseJsonLoose(text) {
  const s = String(text || '');
  try { return JSON.parse(s); } catch { /* suite */ }
  const a = s.indexOf('{');
  const b = s.lastIndexOf('}');
  if (a < 0 || b <= a) return null;
  try { return JSON.parse(s.slice(a, b + 1)); } catch { return null; }
}

/** Remet la réponse de l'IA dans une forme sûre pour l'application. */
export function normalizeDiag(raw, { forceResult = false } = {}) {
  if (!raw || typeof raw !== 'object') return null;
  const t = (v, n = 1200) => clip(v, n);
  const list = (v, n, f) => (Array.isArray(v) ? v : []).slice(0, n).map(f).filter(Boolean);
  const questions = list(raw.questions, 4, (q) => {
    const text = t(q && q.q, 300);
    const options = list(q && q.options, 5, (o) => t(o, 80));
    return text ? { q: text, options } : null;
  });
  const r = raw.result && typeof raw.result === 'object' ? raw.result : {};
  const result = {
    urgency: ['green', 'orange', 'red'].includes(r.urgency) ? r.urgency : 'orange',
    urgencyText: t(r.urgencyText, 300),
    summary: t(r.summary, 1500),
    causes: list(r.causes, 5, (c) => (c && t(c.title, 160)
      ? { title: t(c.title, 160), likelihood: ['high', 'medium', 'low'].includes(c.likelihood) ? c.likelihood : 'medium', why: t(c.why, 600), check: t(c.check, 600) }
      : null)),
    selfChecks: list(r.selfChecks, 8, (x) => t(x, 300)),
    avoid: list(r.avoid, 6, (x) => t(x, 300)),
    parts: list(r.parts, 8, (p) => {
      if (!p || !t(p.name, 100)) return null;
      const lo = Math.max(0, Math.round(Number(p.minDa) || 0));
      const hi = Math.max(lo, Math.round(Number(p.maxDa) || 0));
      return { name: t(p.name, 100), minDa: lo, maxDa: hi };
    }),
    mechanicNotes: t(r.mechanicNotes, 2500),
    photoNotes: t(r.photoNotes, 800),
    soundNotes: t(r.soundNotes, 800),
  };
  const kind = !forceResult && raw.kind === 'questions' && questions.length ? 'questions' : 'result';
  if (kind === 'result' && !result.causes.length && !result.summary) return null;
  return kind === 'questions' ? { kind, questions } : { kind, result };
}

// ---------------------------------------------------------- Site web (CORS)

/// Origines autorisées à appeler le serveur depuis un navigateur : le site
/// www.caraudit365.com, ses aperçus Cloudflare Pages et le poste du développeur.
export function corsOrigin(origin) {
  if (!origin) return null;
  let u;
  try { u = new URL(origin); } catch { return null; }
  const h = u.hostname;
  if (u.protocol === 'https:' && (h === 'caraudit365.com' || h.endsWith('.caraudit365.com'))) return origin;
  if (u.protocol === 'https:' && (h === 'caraudit365.pages.dev' || h.endsWith('.caraudit365.pages.dev'))) return origin;
  if (u.protocol === 'http:' && (h === 'localhost' || h === '127.0.0.1')) return origin;
  return null;
}

export function corsHeaders(origin) {
  return {
    'access-control-allow-origin': origin,
    'access-control-allow-methods': 'GET, POST, PUT, DELETE, OPTIONS',
    'access-control-allow-headers': 'authorization, content-type, x-sos-key, x-api-key, cardog-version, accept',
    'access-control-max-age': '86400',
    vary: 'Origin',
  };
}

// ------------------------------------------- Sources véhicules (site web)

/// Le site web ne contient aucune clé : il appelle GET /vp?u=<adresse> et le
/// serveur remplace la valeur « __srv__ » par la clé gardée en secret.
export const VP_PLACEHOLDER = '__srv__';
export const VP_SOURCES = {
  'vpic.nhtsa.dot.gov': {},
  'api.nhtsa.gov': {},
  'commons.wikimedia.org': {},
  'api.api-ninjas.com': { secret: 'API_NINJAS_KEY' },
  'api.carapi.dev': { secret: 'CARAPI_DEV_KEY' },
  'api.auto.dev': { secret: 'AUTO_DEV_KEY' },
  'api.carsxe.com': { secret: 'CARSXE_KEY' },
  'api.sinoauto360.com': { secret: 'SINOAUTO_KEY' },
  'vehicleapi.dev': { secret: 'VEHICLEAPI_KEY' },
  'api.cardog.app': { secret: 'CARDOG_KEY' },
};
const VP_FORWARD = ['accept', 'authorization', 'x-api-key', 'cardog-version'];

/// Prépare l'appel vers la source : null si l'adresse n'est pas autorisée,
/// { missing } si la clé de cette source n'est pas configurée.
export function vpRequest(target, headers, env) {
  let u;
  try { u = new URL(target); } catch { return null; }
  if (u.protocol !== 'https:') return null;
  const src = VP_SOURCES[u.hostname];
  if (!src) return null;
  const key = src.secret ? env[src.secret] || '' : '';
  const out = {};
  let needsKey = false;
  for (const [k, v] of u.searchParams) {
    if (v === VP_PLACEHOLDER) { needsKey = true; u.searchParams.set(k, key); }
  }
  for (const name of VP_FORWARD) {
    const v = headers.get(name);
    if (v == null) continue;
    if (v.includes(VP_PLACEHOLDER)) needsKey = true;
    out[name] = v.split(VP_PLACEHOLDER).join(key);
  }
  if (needsKey && !key) return { missing: src.secret };
  return { url: u.toString(), headers: out };
}
