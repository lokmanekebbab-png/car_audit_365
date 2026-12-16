// CarAudit365 – serveur des crédits (fichier unique à coller dans Cloudflare).
// Généré depuis worker/src : ne pas modifier à la main.

// Fonctions utilitaires du serveur CarAudit365 (sans dépendance externe).

/** Offres officielles : le prix est fixé ici, jamais par l'application. */
const OFFERS = {
  1: 5000,
  2: 9000,
  5: 22000,
};

/** Carnet : 2 véhicules gratuits, puis 500 DA par an et par véhicule. */
const GARAGE_FREE = 2;
/** Abonnement carnet : 500 DA par an, 2 véhicules au plus par abonnement. */
const GARAGE_PRICE = 500;
const GARAGE_VEHICLES = 2;
const GARAGE_DAYS = 365;

/** Nouvelle échéance d'un véhicule payé : +1 an à partir de l'échéance
 *  en cours si elle n'est pas passée, sinon à partir de maintenant. */
function extendGarageExpiry(prev, now = new Date()) {
  const p = prev ? new Date(prev) : null;
  const base = p && !Number.isNaN(p.getTime()) && p > now ? p : now;
  return new Date(base.getTime() + GARAGE_DAYS * 86400000);
}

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

/** Code d'erreur Chargily lisible : chargily_530_1016 quand Cloudflare
 * donne son code 1xxx (1016 = serveur Chargily introuvable…). */
function chargilyErrorCode(status, body) {
  const m = /error code:?\s*(1\d{3})/i.exec(String(body || ''));
  return m ? `chargily_${status}_${m[1]}` : `chargily_${status}`;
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

// ------------------------------------------------------- Alerte SOS
// Après un choc sans réponse : photos avant/arrière + position, visibles par
// le contact d'urgence via un lien privé, supprimées après 7 jours (loi 18-07).
const SOS_TTL_MS = 7 * 24 * 3600 * 1000;
const SOS_PHOTO_MAX = 4 * 1024 * 1024;
const SOS_PER_HOUR = 5;
const SOS_ID_RE = /^[A-Za-z0-9_-]{22}$/;

function newSosId() {
  return b64url(crypto.getRandomValues(new Uint8Array(16)));
}

/** Clé d'alerte (32 octets aléatoires) : seule son empreinte est stockée. */
function newSosKey() {
  return b64url(crypto.getRandomValues(new Uint8Array(32)));
}

function validSosId(id) { return SOS_ID_RE.test(String(id || '')); }

/** Vrai si les octets commencent comme un JPEG. */
function isJpeg(bytes) {
  const b = new Uint8Array(bytes);
  return b.length > 3 && b[0] === 0xff && b[1] === 0xd8 && b[2] === 0xff;
}

function escapeHtml(s) {
  return String(s ?? '').replace(/[&<>"']/g, (c) => (
    { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
}

/** Page vue par le contact d'urgence (français + arabe). */
function sosPage(meta, id) {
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
function validThreadId(id) { return typeof id === 'string' && THREAD_RE.test(id); }

/** Média chiffré d'une conversation : x/{conversation}/{sha16}-{aléa}.bin */
function buildChatKey(thread, sha256, rand) {
  return `x/${thread}/${sha256.slice(0, 16)}-${rand}.bin`;
}
function parseChatKey(key) {
  const m = /^x\/([A-Za-z0-9_-]{3,160})\/[a-f0-9]{16}-[a-z0-9]{6,16}\.bin$/.exec(String(key || ''));
  return m ? { thread: m[1] } : null;
}
/** Taille maximale d'un média chiffré de la messagerie (vidéo comprise). */
const CHAT_MEDIA_LIMIT = 30 * 1024 * 1024;

// ------------------------------------------------ Comptes professionnels
/** Abonnement professionnel Marketplace : 5000 DA pour 30 jours. */
const PRO_PRICE = 5000;
const PRO_DAYS = 30;

/** Nouvelle échéance : +[days] jours depuis l'échéance en cours si elle
 *  n'est pas passée, sinon depuis maintenant. */
function extendExpiry(prev, days, now = new Date()) {
  const p = prev ? new Date(prev) : null;
  const base = p && !Number.isNaN(p.getTime()) && p > now ? p : now;
  return new Date(base.getTime() + days * 86400000);
}

const PRO_DOC_KINDS = ['rc', 'nif', 'nis'];
const PRO_DOC_TYPES = { jpg: 'image/jpeg', png: 'image/png', pdf: 'application/pdf' };
const PRO_DOC_LIMIT = 8 * 1024 * 1024;

/** Vérifie le contenu réel du fichier (JPEG, PNG ou PDF). */
function proDocMatches(ext, bytes) {
  const b = new Uint8Array(bytes);
  if (ext === 'jpg') return isJpeg(b);
  if (ext === 'png') return b.length > 4 && b[0] === 0x89 && b[1] === 0x50 && b[2] === 0x4e && b[3] === 0x47;
  if (ext === 'pdf') return b.length > 4 && b[0] === 0x25 && b[1] === 0x50 && b[2] === 0x44 && b[3] === 0x46;
  return false;
}

/** Document fiscal PRIVÉ : pro/{uid}/{type}-{sha16}-{aléa}.{ext} */
function buildProDocKey(uid, kind, sha256, ext, rand) {
  return `pro/${uid}/${kind}-${sha256.slice(0, 16)}-${rand}.${ext}`;
}
function parseProDocKey(key) {
  const m = /^pro\/([A-Za-z0-9]{1,128})\/(rc|nif|nis)-[a-f0-9]{16}-[a-z0-9]{6,16}\.(jpg|png|pdf)$/
    .exec(String(key || ''));
  return m ? { uid: m[1], kind: m[2], ext: m[3] } : null;
}

/** Média d'une annonce Marketplace (photo JPEG ou vidéo MP4) :
 *  mp/{uid}/{sha16}-{aléa}.{jpg|mp4} */
function buildListingPhotoKey(uid, sha256, rand, ext = 'jpg') {
  return `mp/${uid}/${sha256.slice(0, 16)}-${rand}.${ext}`;
}
function parseListingPhotoKey(key) {
  const m = /^mp\/([A-Za-z0-9]{1,128})\/[a-f0-9]{16}-[a-z0-9]{6,16}\.(jpg|mp4)$/.exec(String(key || ''));
  return m ? { uid: m[1], ext: m[2] } : null;
}
const LISTING_VIDEO_LIMIT = 50 * 1024 * 1024;
/** Vidéo MP4/3GP : boîte « ftyp » au début du fichier. */
function isMp4(bytes) {
  const b = new Uint8Array(bytes);
  return b.length > 12 && b[4] === 0x66 && b[5] === 0x74 && b[6] === 0x79 && b[7] === 0x70;
}
const LISTING_PHOTO_LIMIT = 3 * 1024 * 1024;

// ---------------------------------------------- Achat de pièces (commission)
/** Commission CarAudit365 par catégorie (en %), sur le prix de l'article. */
const COMMISSION_RATES = {
  spareParts: 5, oils: 5, consumables: 3, accessories: 3, tyres: 3, tools: 3,
};
function commissionOf(category, price) {
  const rate = COMMISSION_RATES[category];
  if (rate === undefined) return null;
  return { rate, amount: Math.round((Number(price) * rate) / 100) };
}
const DELIVERY_MODES = ['home', 'stopdesk'];
const DELIVERY_FEE_MAX = 5000;

/** Mobile algérien : 05, 06 ou 07 + 8 chiffres (ou +213…). */
function normalizeDzPhone(s) {
  const d = String(s || '').replace(/[\s.-]/g, '').replace(/^\+213/, '0').replace(/^00213/, '0');
  return /^0[5-7][0-9]{8}$/.test(d) ? d : null;
}

/** Adresse de livraison saisie par l'acheteur. null si incomplète. */
function cleanShipping(delivery, s) {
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

function newOrderId() {
  const b = crypto.getRandomValues(new Uint8Array(12));
  return [...b].map((x) => x.toString(16).padStart(2, '0')).join('');
}

// ------------------------------------------------------------ Invitations
/** Page publique d'invitation : https://…/i/{CODE} */
function invitePage(code, downloadUrl) {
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
const DEFAULT_STUN = [{ urls: ['stun:stun.cloudflare.com:3478', 'stun:stun.l.google.com:19302'] }];
const TURN_TTL = 6 * 3600;

/** Normalise la réponse de Cloudflare (ancien et nouveau format). */
function normalizeIce(r) {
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
const PUSH_KINDS = Object.keys(PUSH_TEXTS);

function pushText(kind, lang, name) {
  const t = PUSH_TEXTS[kind];
  if (!t) return null;
  const [title, body] = t[lang] || t.fr;
  const n = String(name || '').slice(0, 60) || '—';
  return { title: title.replace('{n}', n), body: body.replace('{n}', n) };
}

// ---------------------------------------------------------------- Boost
// Mise en avant payante d'une publication (Reel, annonce voiture, pièce).
// Prix choisis par Luka le 2026-12-13 ; -20 % pour les pros abonnés.
const BOOST_PRICES = { 1: 200, 3: 500, 7: 1000, 30: 3000 };
const BOOST_PRO_DISCOUNT = 20; // %
const BOOST_TARGETS = { reel: 'market_reels', car: 'market_listings', part: 'market_parts' };
function boostPrice(days, pro) {
  const base = BOOST_PRICES[Number(days)];
  if (!base) return 0;
  return pro ? Math.round(base * (100 - BOOST_PRO_DISCOUNT) / 100) : base;
}
/** Abonnement pro actif : documents envoyés ou validés + abonnement payé. */
function proIsActive(pro, now = new Date()) {
  if (!pro || !['pending', 'approved'].includes(pro.status)) return false;
  const until = pro.paidUntil ? new Date(pro.paidUntil) : null;
  return !!until && until > now;
}
function validDocId(id) {
  return typeof id === 'string' && /^[A-Za-z0-9_-]{1,128}$/.test(id);
}

// ------------------------------------------------- Diagnostic de panne (IA)
//
// Les clés des IA restent dans le Worker (secrets) : ANTHROPIC_API_KEY
// (Claude), GEMINI_API_KEY (Gemini), OPENAI_API_KEY (ChatGPT). Chacune est
// facultative : une IA sans clé est sautée.

/** Crédits diagnostic (réservés aux véhicules avec carnet payé) : prix fixés ici. */
const DIAG_OFFERS = { 1: 150, 5: 600 };
/** Diagnostic offert au premier achat du carnet d'un véhicule. */
const DIAG_GIFT_ON_CARNET = 1;
/** Limite de sécurité par jour et par compte. */
const DIAG_PER_DAY = 10;
/** Un diagnostic (session) : 2 h et 4 appels au plus (1 + questions). */
const DIAG_SESSION_MS = 2 * 3600 * 1000;
const DIAG_SESSION_CALLS = 4;
const DIAG_SESSION_RE = /^[A-Za-z0-9_-]{22}$/;
function validDiagSession(id) { return DIAG_SESSION_RE.test(String(id || '')); }
function newDiagSession() { return newSosId(); }
const DIAG_MAX_ROUNDS = 2; // tours de questions avant le résultat
const DIAG_PHOTO_MAX = 1_500_000; // octets, après décodage
const DIAG_PHOTOS = 3;
const DIAG_AUDIO_MAX = 2_500_000; // WAV 16 kHz mono ≈ 78 s
const DIAG_BODY_MAX = 12 * 1024 * 1024;
const DIAG_LANGS = { fr: 'français', ar: 'arabe (comprend aussi la darija algérienne)', en: 'anglais', zh: 'chinois simplifié' };
const DIAG_SYMPTOMS = {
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
function cleanDiagRequest(b) {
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

function carLine(car) {
  return [car.make, car.model, car.year, car.engine, car.fuel, car.gearbox, car.km != null ? `${car.km} km` : '']
    .filter((x) => x !== '' && x != null).join(' · ') || 'non précisé';
}

/** Consigne pour l'écoute du son du moteur (Gemini ou ChatGPT audio). */
function audioPrompt(r) {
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

const DIAG_SYSTEM = [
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
function diagPrompt(r, audioNotes) {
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
const DIAG_SCHEMA = obj({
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
function parseJsonLoose(text) {
  const s = String(text || '');
  try { return JSON.parse(s); } catch { /* suite */ }
  const a = s.indexOf('{');
  const b = s.lastIndexOf('}');
  if (a < 0 || b <= a) return null;
  try { return JSON.parse(s.slice(a, b + 1)); } catch { return null; }
}

/** Remet la réponse de l'IA dans une forme sûre pour l'application. */
function normalizeDiag(raw, { forceResult = false } = {}) {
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
function corsOrigin(origin) {
  if (!origin) return null;
  let u;
  try { u = new URL(origin); } catch { return null; }
  const h = u.hostname;
  if (u.protocol === 'https:' && (h === 'caraudit365.com' || h.endsWith('.caraudit365.com'))) return origin;
  if (u.protocol === 'https:' && (h === 'caraudit365.pages.dev' || h.endsWith('.caraudit365.pages.dev'))) return origin;
  if (u.protocol === 'http:' && (h === 'localhost' || h === '127.0.0.1')) return origin;
  return null;
}

function corsHeaders(origin) {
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
const VP_PLACEHOLDER = '__srv__';
const VP_SOURCES = {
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
function vpRequest(target, headers, env) {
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
// - PUT  /pro/doc     : registre du commerce / NIF / NIS (privé : auteur + admin)
// - GET  /pro/doc/... : lit un document fiscal (auteur ou administrateur)
// - POST /pro/checkout: abonnement professionnel Marketplace (5000 DA / 30 jours)
// - PUT  /mp/photo|video : photo ou vidéo d'une annonce (visible par les connectés)
// - GET  /mp/...      : lit une photo d'annonce
// - GET  /i/{CODE}   : page publique d'invitation (variable DOWNLOAD_URL facultative)
// - POST /order/checkout : achat d'une pièce (prix + livraison), payé sur la
//   plateforme ; vendeur et acheteur ne se connaissent qu'après paiement.
//
// - POST /diag       : diagnostic de panne par IA (texte, photos, son du moteur)
// - POST /diag/checkout : crédits diagnostic (1 = 150 DA, 5 = 600 DA)
//
// - GET  /vp?u=…     : site web www.caraudit365.com : appelle une source
//   véhicule (NHTSA, carapi.dev, CarsXE…) avec la clé gardée ici en secret
//   (API_NINJAS_KEY, CARAPI_DEV_KEY, AUTO_DEV_KEY, CARSXE_KEY, SINOAUTO_KEY,
//   VEHICLEAPI_KEY, CARDOG_KEY ; une source sans clé est ignorée).
//   Toutes les réponses autorisent le site (CORS) : caraudit365.com,
//   *.caraudit365.com, *.caraudit365.pages.dev.
//
// Stockage R2 : liaison (binding) MEDIA vers le bucket caraudit365-media.
// Secrets (wrangler secret put) : CHARGILY_SECRET_KEY, FIREBASE_SERVICE_ACCOUNT
// Diagnostic IA (facultatifs) : ANTHROPIC_API_KEY, GEMINI_API_KEY, OPENAI_API_KEY
// Variable : FIREBASE_PROJECT_ID ; DIAG_FREE = "1" : diagnostic gratuit pour
// tous (démonstration), sinon réservé aux véhicules avec carnet payé.
// Modèles (facultatif) : CLAUDE_MODEL, GEMINI_MODEL, OPENAI_MODEL, OPENAI_AUDIO_MODEL


const WORKER_VERSION = '2026-12-16.6';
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
  constructor(status, code, detail) {
    super(code);
    this.status = status;
    this.code = code;
    this.detail = detail;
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
  const assertion = await signServiceJwt(sa, 'https://www.googleapis.com/auth/datastore https://www.googleapis.com/auth/firebase.messaging');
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
  if (md.kind === 'diag') return creditDiag(env, checkout);
  if (md.kind === 'pro') return creditPro(env, checkout);
  if (md.kind === 'boost') return creditBoost(env, checkout);
  if (md.kind === 'order') {
    const r = await creditOrder(env, checkout);
    if (r.credited && !r.refundDue && r.seller) await sendPush(env, r.seller, 'order_paid', r.title, { ref: r.order });
    return r;
  }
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

/** Abonnement carnet (500 DA/an pour 2 véhicules au plus, après le mois
 *  d'essai gratuit) : +1 an pour chaque véhicule, une seule fois. */
async function creditGarage(env, checkout) {
  const md = checkout.metadata || {};
  const uid = md.uid;
  const vins = garageVins(md);
  if (!uid || !vins.length || Number(checkout.amount) !== GARAGE_PRICE) {
    return { credited: false, reason: 'bad_metadata' };
  }
  return txn(env, async (get, root) => {
    const pay = await get(`payments/${checkout.id}`);
    if (pay && pay.credited) return { writes: [], result: { credited: false, already: true } };
    const now = new Date();
    const writes = [
      upsert(root, `payments/${checkout.id}`, {
        uid, kind: 'garage', vin: vins[0], vin2: vins[1] || null, amount: Number(checkout.amount),
        method: checkout.payment_method || null, status: 'paid', credited: true, paidAt: now,
      }),
      upsert(root, `users/${uid}/invoices/${checkout.id}`, {
        kind: 'garage', vin: vins[0], vin2: vins[1] || null, reports: 0, amount: Number(checkout.amount),
        method: checkout.payment_method || null, date: now,
      }),
    ];
    let expiresAt = null;
    for (const vin of vins) {
      const sub = await get(`users/${uid}/vehicleSubs/${vin}`);
      const e = extendGarageExpiry(sub && sub.expiresAt, now);
      if (!expiresAt) expiresAt = e;
      writes.push(upsert(root, `users/${uid}/vehicleSubs/${vin}`, { vin, expiresAt: e, paidAt: now }));
      // 1er achat du carnet pour ce véhicule : un diagnostic IA offert.
      if (!sub) writes.push(increment(root, `users/${uid}`, 'diagCredits', DIAG_GIFT_ON_CARNET));
    }
    return { writes, result: { credited: true, expiresAt } };
  });
}

/** VIN couverts par un paiement carnet (1 ou 2, distincts). */
function garageVins(md) {
  const out = [];
  for (const v of [md.vin, md.vin2]) {
    const n = normalizeVin(v);
    if (n && !out.includes(n)) out.push(n);
  }
  return out.slice(0, GARAGE_VEHICLES);
}

/** Crédits diagnostic payés : ajoutés une seule fois par paiement. */
async function creditDiag(env, checkout) {
  const md = checkout.metadata || {};
  const uid = md.uid;
  const n = Number(md.diags);
  if (!uid || !DIAG_OFFERS[n] || DIAG_OFFERS[n] !== Number(checkout.amount)) {
    return { credited: false, reason: 'bad_metadata' };
  }
  return txn(env, async (get, root) => {
    const pay = await get(`payments/${checkout.id}`);
    if (pay && pay.credited) return { writes: [], result: { credited: false, already: true } };
    const now = new Date();
    return {
      writes: [
        upsert(root, `payments/${checkout.id}`, {
          uid, kind: 'diag', diags: n, amount: Number(checkout.amount),
          method: checkout.payment_method || null, status: 'paid', credited: true, paidAt: now,
        }),
        upsert(root, `users/${uid}/invoices/${checkout.id}`, {
          kind: 'diag', diags: n, reports: 0, amount: Number(checkout.amount),
          method: checkout.payment_method || null, date: now,
        }),
        increment(root, `users/${uid}`, 'diagCredits', n),
      ],
      result: { credited: true },
    };
  });
}

/** Abonnement professionnel payé : +30 jours, une seule fois par paiement. */
async function creditPro(env, checkout) {
  const uid = (checkout.metadata || {}).uid;
  if (!uid || Number(checkout.amount) !== PRO_PRICE) return { credited: false, reason: 'bad_metadata' };
  return txn(env, async (get, root) => {
    const pay = await get(`payments/${checkout.id}`);
    if (pay && pay.credited) return { writes: [], result: { credited: false, already: true } };
    const now = new Date();
    const pro = await get(`market_pro/${uid}`);
    const paidUntil = extendExpiry(pro && pro.paidUntil, PRO_DAYS, now);
    return {
      writes: [
        upsert(root, `payments/${checkout.id}`, {
          uid, kind: 'pro', amount: Number(checkout.amount),
          method: checkout.payment_method || null, status: 'paid', credited: true, paidAt: now,
        }),
        upsert(root, `users/${uid}/invoices/${checkout.id}`, {
          kind: 'pro', reports: 0, amount: Number(checkout.amount),
          method: checkout.payment_method || null, date: now,
        }),
        upsert(root, `market_pro/${uid}`, { paidUntil, lastPaymentAt: now }),
      ],
      result: { credited: true, expiresAt: paidUntil },
    };
  });
}

/** Boost payé : la publication passe en tête (badge « Sponsorisé ») jusqu'à
 *  boostUntil. Prolonge un boost en cours. Une seule fois par paiement. */
async function creditBoost(env, checkout) {
  const md = checkout.metadata || {};
  const coll = BOOST_TARGETS[md.target];
  const days = Number(md.days);
  const amount = Number(checkout.amount);
  if (!md.uid || !coll || !validDocId(md.id)
      || (amount !== boostPrice(days, false) && amount !== boostPrice(days, true)) || !amount) {
    return { credited: false, reason: 'bad_metadata' };
  }
  return txn(env, async (get, root) => {
    const pay = await get(`payments/${checkout.id}`);
    if (pay && pay.credited) return { writes: [], result: { credited: false, already: true } };
    const target = await get(`${coll}/${md.id}`);
    if (!target || target.ownerUid !== md.uid) {
      return { writes: [], result: { credited: false, reason: 'target_missing' } };
    }
    const now = new Date();
    const boostUntil = extendExpiry(target.boostUntil, days, now);
    return {
      writes: [
        upsert(root, `payments/${checkout.id}`, {
          uid: md.uid, kind: 'boost', target: md.target, id: md.id, days, amount,
          method: checkout.payment_method || null, status: 'paid', credited: true, paidAt: now,
        }),
        upsert(root, `users/${md.uid}/invoices/${checkout.id}`, {
          kind: 'boost', target: md.target, id: md.id, days, reports: 0, amount,
          method: checkout.payment_method || null, date: now,
        }),
        upsert(root, `${coll}/${md.id}`, { boostUntil, boostDays: days }),
      ],
      result: { credited: true, expiresAt: boostUntil },
    };
  });
}

/** Paiement d'un boost : vérifie que la publication est à moi et en ligne. */
async function boostCheckout(env, user, url, body) {
  const coll = BOOST_TARGETS[body.target];
  const id = String(body.id || '');
  const days = Number(body.days);
  if (!coll || !validDocId(id)) throw new HttpError(400, 'bad_target');
  if (!boostPrice(days, false)) throw new HttpError(400, 'bad_offer');
  const d = await fs(env, 'GET', `${fsRoot(env)}/${coll}/${id}`);
  const t = d ? fieldsToObj(d.fields) : null;
  if (!t) throw new HttpError(404, 'not_found');
  if (t.ownerUid !== user.uid) throw new HttpError(403, 'not_yours');
  if (t.status !== 'published') throw new HttpError(409, 'not_published');
  const pd = await fs(env, 'GET', `${fsRoot(env)}/market_pro/${user.uid}`);
  const pro = proIsActive(pd ? fieldsToObj(pd.fields) : null);
  const amount = boostPrice(days, pro);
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
    description: `CarAudit365 - boost ${days} jour(s)`,
    metadata: { uid: user.uid, kind: 'boost', target: body.target, id, days: String(days) },
  });
  return json({
    id: c.id, checkout_url: String(c.checkout_url || '').replace(/^http:\/\//i, 'https://'),
    amount, pro,
  });
}

/** Achat de pièce payé : la commande passe « paid », l'annonce « sold »,
 *  les coordonnées sont échangées et la conversation s'ouvre. Si l'article
 *  a été vendu entre-temps, la commande est marquée « refundDue ». */
async function creditOrder(env, checkout) {
  const md = checkout.metadata || {};
  const id = String(md.order || '');
  if (!/^[a-f0-9]{24}$/.test(id)) return { credited: false, reason: 'bad_metadata' };
  return txn(env, async (get, root) => {
    const o = await get(`market_orders/${id}`);
    if (!o || o.status !== 'awaitingPayment') return { writes: [], result: { credited: false, already: true } };
    if (o.buyerUid !== md.uid || Number(checkout.amount) !== Number(o.amount)) {
      return { writes: [], result: { credited: false, reason: 'bad_metadata' } };
    }
    const now = new Date();
    const pay = upsert(root, `payments/${checkout.id}`, {
      uid: o.buyerUid, kind: 'order', order: id, amount: Number(checkout.amount),
      method: checkout.payment_method || null, status: 'paid', credited: true, paidAt: now,
    });
    const part = await get(`market_parts/${o.partId}`);
    if (!part || part.status !== 'published') {
      return {
        writes: [pay, upsert(root, `market_orders/${id}`, { status: 'refundDue', paidAt: now, checkoutId: checkout.id })],
        result: { credited: true, refundDue: true },
      };
    }
    const contact = (await get(`market_parts/${o.partId}/private/contact`)) || {};
    const tid = `${o.partId}_${o.buyerUid}`;
    const buyerFirst = String(o.shipping?.name || '').split(/\s+/)[0] || 'Acheteur';
    const sellerName = String(contact.name || '') || 'Vendeur';
    return {
      writes: [
        pay,
        upsert(root, `market_orders/${id}`, {
          status: 'paid', paidAt: now, checkoutId: checkout.id,
          sellerContact: { name: sellerName, phone: String(contact.phone || '') },
          payout: 'due',
        }),
        upsert(root, `market_parts/${o.partId}`, { status: 'sold', soldOrder: id }),
        upsert(root, `users/${o.buyerUid}/invoices/${checkout.id}`, {
          kind: 'order', order: id, reports: 0, amount: Number(checkout.amount),
          method: checkout.payment_method || null, date: now,
        }),
        upsert(root, `market_threads/${tid}`, {
          kind: 'part', listingId: o.partId, listingTitle: o.partTitle, price: Number(o.price),
          sellerUid: o.sellerUid, buyerUid: o.buyerUid, participants: [o.buyerUid, o.sellerUid],
          names: { [o.buyerUid]: buyerFirst, [o.sellerUid]: sellerName },
          lastFrom: '', lastType: '', lastAt: now, order: id,
        }),
      ],
      result: { credited: true, seller: o.sellerUid, title: o.partTitle, order: id },
    };
  });
}

// ------------------------------------------------------------ plaques
// Recherche par immatriculation étrangère : CarsXE (secret CARSXE_KEY),
// MyCarPlate (secret MYCARPLATE_KEY), CarAPI (CARAPI_APP_TOKEN +
// CARAPI_APP_SECRET), VinAudit (VINAUDIT_KEY, USA), puis
// RegCheck (secrets REGCHECK_USERNAME + REGCHECK_API_KEY) en secours ; chaque
// recherche coûte un crédit RegCheck, d'où la limite par utilisateur.
const PLATE_PER_DAY = 20;

// Méthode RegCheck → code pays ISO (pour CarsXE).
const PLATE_ISO = {
  Check: 'GB', CheckFrance: 'FR', CheckSpain: 'ES', CheckItaly: 'IT', CheckPortugal: 'PT',
  CheckGermany: 'DE', CheckIreland: 'IE', CheckNetherlands: 'NL', CheckSwitzerland: 'CH',
  CheckSweden: 'SE', CheckNorway: 'NO', CheckDenmark: 'DK', CheckFinland: 'FI', CheckPoland: 'PL',
  CheckGreece: 'GR', CheckTunisia: 'TN', CheckSouthAfrica: 'ZA', CheckUSA: 'US', CheckCanada: 'CA',
  CheckMexico: 'MX', CheckBrazil: 'BR', CheckIndia: 'IN', CheckMalaysia: 'MY', CheckSingapore: 'SG',
  CheckAustralia: 'AU', CheckNewZealand: 'NZ',
};
const PLATE_WITH_STATE = new Set(['US', 'CA', 'AU']);

/** CarsXE (clé CARSXE_KEY) : réponse remise au format lu par l'appli, ou null. */
async function carsxePlate(env, method, segs) {
  const country = PLATE_ISO[method];
  if (!env.CARSXE_KEY || !country) return null;
  const withState = PLATE_WITH_STATE.has(country);
  const plate = (withState ? segs.slice(0, -1) : segs).join('');
  const q = new URLSearchParams({ key: env.CARSXE_KEY, plate, country });
  if (withState) q.set('state', segs[segs.length - 1]);
  try {
    const r = await fetch(`https://api.carsxe.com/v2/platedecoder?${q}`);
    if (!r.ok) return null;
    const d = await r.json();
    if (!d || d.success === false || !(d.vin || d.make || d.description)) return null;
    return {
      Description: d.description || [d.make, d.model, d.year].filter(Boolean).join(' '),
      CarMake: d.make || '', CarModel: d.model || '', RegistrationYear: d.year ? String(d.year) : '',
      VechileIdentificationNumber: d.vin || '', source: 'carsxe',
    };
  } catch {
    return null;
  }
}

/** Cherche une valeur par nom de champ (n'importe quelle profondeur). */
function pickField(o, names, depth = 0) {
  if (!o || typeof o !== 'object' || depth > 4) return '';
  for (const [k, v] of Object.entries(o)) {
    if (names.includes(k.toLowerCase()) && (typeof v === 'string' || typeof v === 'number')) return String(v);
  }
  for (const v of Object.values(o)) {
    const x = pickField(v, names, depth + 1);
    if (x) return x;
  }
  return '';
}

/** MyCarPlate (clé MYCARPLATE_KEY, Europe surtout) : même format, ou null. */
async function mycarplatePlate(env, method, segs) {
  const country = PLATE_ISO[method];
  if (!env.MYCARPLATE_KEY || !country) return null;
  const plate = (PLATE_WITH_STATE.has(country) ? segs.slice(0, -1) : segs).join('');
  try {
    const r = await fetch(`https://mycarplate.online/api/v1/vehicle?${new URLSearchParams({ plate, country })}`, {
      headers: { 'x-api-key': env.MYCARPLATE_KEY, accept: 'application/json' },
    });
    if (!r.ok) return null;
    const d = await r.json();
    const vin = pickField(d, ['vin', 'vin_number', 'chassis', 'chassisnumber']);
    const make = pickField(d, ['make', 'brand', 'manufacturer']);
    const model = pickField(d, ['model']);
    const year = pickField(d, ['year', 'model_year', 'registrationyear', 'first_registration_year']);
    if (!vin && !make) return null;
    return {
      Description: [make, model, year].filter(Boolean).join(' '),
      CarMake: make, CarModel: model, RegistrationYear: year,
      VechileIdentificationNumber: vin, source: 'mycarplate',
    };
  } catch {
    return null;
  }
}

/** CarAPI (carapi.app, secrets CARAPI_APP_TOKEN + CARAPI_APP_SECRET). */
const CARAPI_COUNTRIES = { US: 'US', CA: 'CA', AU: 'AU', GB: 'UK', FR: 'FR', IE: 'IE', NZ: 'NZ', MX: 'MX', PT: 'PT' };
let carapiJwt = { token: '', exp: 0 };
async function carapiAppPlate(env, method, segs) {
  const iso = PLATE_ISO[method];
  const cc = CARAPI_COUNTRIES[iso];
  if (!env.CARAPI_APP_TOKEN || !env.CARAPI_APP_SECRET || !cc) return null;
  try {
    if (!carapiJwt.token || carapiJwt.exp < Date.now() + 60000) {
      const l = await fetch('https://carapi.app/api/auth/login', {
        method: 'POST',
        headers: { 'content-type': 'application/json', accept: 'text/plain' },
        body: JSON.stringify({ api_token: env.CARAPI_APP_TOKEN, api_secret: env.CARAPI_APP_SECRET }),
      });
      if (!l.ok) return null;
      const jwt = (await l.text()).trim().replace(/^"|"$/g, '');
      let exp = Date.now() + 6 * 86400000;
      try { exp = JSON.parse(atob(jwt.split('.')[1].replace(/-/g, '+').replace(/_/g, '/'))).exp * 1000; } catch { /* durée par défaut */ }
      carapiJwt = { token: jwt, exp };
    }
    const withState = PLATE_WITH_STATE.has(iso);
    const q = new URLSearchParams({ country_code: cc, lookup: (withState ? segs.slice(0, -1) : segs).join('') });
    if (withState) q.set('region', segs[segs.length - 1]);
    const r = await fetch(`https://carapi.app/api/license-plate?${q}`, {
      headers: { authorization: `Bearer ${carapiJwt.token}`, accept: 'application/json' },
    });
    if (r.status === 401) carapiJwt = { token: '', exp: 0 };
    if (!r.ok) return null;
    const d = await r.json();
    const vin = pickField(d, ['vin']);
    const make = pickField(d, ['make']);
    const model = pickField(d, ['model']);
    const year = pickField(d, ['year']);
    if (!vin && !make) return null;
    return {
      Description: [make, model, year].filter(Boolean).join(' '),
      CarMake: make, CarModel: model, RegistrationYear: year,
      VechileIdentificationNumber: vin, source: 'carapi',
    };
  } catch {
    return null;
  }
}

/** VinAudit (secret VINAUDIT_KEY) : États-Unis seulement, renvoie le VIN. */
async function vinauditPlate(env, method, segs) {
  if (!env.VINAUDIT_KEY || PLATE_ISO[method] !== 'US' || segs.length < 2) return null;
  try {
    const q = new URLSearchParams({ key: env.VINAUDIT_KEY, plate: segs.slice(0, -1).join(''), state: segs[segs.length - 1].toUpperCase(), format: 'json' });
    const r = await fetch(`https://plate2vin.vinaudit.com/v1/licenselookup?${q}`);
    if (!r.ok) return null;
    const d = await r.json();
    const vin = pickField(d, ['vin']);
    if (!d || d.success === false || !vin) return null;
    const make = pickField(d, ['make']);
    const model = pickField(d, ['model']);
    const year = pickField(d, ['year']);
    return {
      Description: [make, model, year].filter(Boolean).join(' '),
      CarMake: make, CarModel: model, RegistrationYear: year,
      VechileIdentificationNumber: vin, source: 'vinaudit',
    };
  } catch {
    return null;
  }
}

async function plateLookup(env, user, path) {
  const parts = path.split('/').slice(2).map((x) => decodeURIComponent(x));
  const [method, ...segs] = parts;
  if (!/^Check[A-Za-z]{0,24}$/.test(method || '') || segs.length < 1 || segs.length > 3
    || !segs.every((x) => /^[A-Za-z0-9]{1,15}$/.test(x))) throw new HttpError(400, 'bad_plate');
  const regcheck = env.REGCHECK_USERNAME && env.REGCHECK_API_KEY;
  if (!env.CARSXE_KEY && !env.MYCARPLATE_KEY && !env.CARAPI_APP_TOKEN && !env.VINAUDIT_KEY && !regcheck) throw new HttpError(503, 'plate_not_configured');
  if (env.MEDIA) {
    const day = new Date().toISOString().slice(0, 10);
    const prefix = `plateu/${user.uid}/${day}/`;
    const list = await env.MEDIA.list({ prefix, limit: PLATE_PER_DAY + 1 });
    if (list.objects.length >= PLATE_PER_DAY) throw new HttpError(429, 'too_many');
    await env.MEDIA.put(`${prefix}${Date.now()}-${crypto.randomUUID().slice(0, 8)}`, new Uint8Array([1]));
  }
  // 1. CarsXE (60+ pays), 2. MyCarPlate, 3. CarAPI, 4. VinAudit (USA),
  // 5. RegCheck en secours.
  const x = (await carsxePlate(env, method, segs)) || (await mycarplatePlate(env, method, segs))
    || (await carapiAppPlate(env, method, segs)) || (await vinauditPlate(env, method, segs));
  if (x) return json(x);
  if (!regcheck) return new Response('Immatriculation introuvable', { status: 404 });
  const auth = btoa(`${env.REGCHECK_USERNAME}:${env.REGCHECK_API_KEY}`);
  const r = await fetch(`https://www.regcheck.org.uk/api/json.aspx/${[method, ...segs].map(encodeURIComponent).join('/')}`, {
    headers: { authorization: `Basic ${auth}`, accept: 'application/json' },
  });
  const body = await r.text();
  if (r.status === 401) throw new HttpError(503, 'plate_rejected');
  return new Response(body, {
    status: r.status === 200 ? 200 : (r.status >= 500 ? 404 : r.status),
    headers: { 'content-type': 'text/plain; charset=utf-8' },
  });
}

// ------------------------------------------------------------ notifications
/** Envoie une notification à tous les téléphones de [uid] (jamais bloquant). */
async function sendPush(env, uid, kind, name, data = {}) {
  try {
    const d = await fs(env, 'GET', `${fsRoot(env)}/push_tokens/${uid}`);
    const p = d ? fieldsToObj(d.fields) : null;
    const tokens = Array.isArray(p?.tokens) ? p.tokens.filter((t) => typeof t === 'string').slice(-5) : [];
    const text = pushText(kind, p?.lang, name);
    if (!tokens.length || !text) return 0;
    let sent = 0;
    for (const token of tokens) {
      const call = kind.startsWith('call_');
      const r = await fetch(`https://fcm.googleapis.com/v1/projects/${env.FIREBASE_PROJECT_ID}/messages:send`, {
        method: 'POST',
        headers: { authorization: `Bearer ${await gToken(env)}`, 'content-type': 'application/json' },
        // Appel : message « data » uniquement, pour que le téléphone affiche
        // lui-même l'appel en plein écran (écran allumé, même verrouillé).
        body: JSON.stringify({
          message: call
            ? {
                token,
                data: Object.fromEntries(Object.entries({ kind, ...data, title: text.title, body: text.body }).map(([k, v]) => [k, String(v)])),
                android: { priority: 'HIGH', ttl: '45s' },
              }
            : {
                token,
                notification: text,
                data: Object.fromEntries(Object.entries({ kind, ...data }).map(([k, v]) => [k, String(v)])),
                android: {
                  priority: 'HIGH',
                  ttl: '86400s',
                  notification: { channel_id: 'caraudit_default', tag: `${kind}:${data.ref || ''}` },
                },
              },
        }),
      });
      if (r.ok) sent++;
    }
    return sent;
  } catch {
    return 0;
  }
}

/** POST /push : l'app signale un événement ; le serveur vérifie qu'il est réel. */
async function pushRoute(env, user, body) {
  const kind = String(body.kind || '');
  const ref = String(body.ref || '');
  if (!/^[A-Za-z0-9_-]{1,160}$/.test(ref)) throw new HttpError(400, 'bad_ref');
  const get = async (rel) => {
    const d = await fs(env, 'GET', `${fsRoot(env)}/${rel}`);
    return d ? fieldsToObj(d.fields) : null;
  };
  let to = null;
  let name = '';
  let k = kind;
  if (kind === 'message') {
    const t = await get(`market_threads/${ref}`);
    if (!t || !Array.isArray(t.participants) || !t.participants.includes(user.uid) || t.lastFrom !== user.uid) throw new HttpError(403, 'forbidden');
    to = t.participants.find((u) => u !== user.uid);
    name = t.names?.[user.uid] || '';
  } else if (kind === 'call') {
    const c = await get(`calls/${ref}`);
    if (!c || c.caller !== user.uid || c.status !== 'ringing') throw new HttpError(403, 'forbidden');
    to = c.callee;
    name = c.callerName;
    k = c.video ? 'call_video' : 'call_audio';
  } else if (kind === 'friend' || kind === 'friend_ok') {
    const f = await get(`friends/${ref}`);
    if (!f) throw new HttpError(403, 'forbidden');
    if (kind === 'friend' && f.from === user.uid && f.status === 'pending') { to = f.to; name = f.fromName; }
    else if (kind === 'friend_ok' && f.to === user.uid && f.status === 'accepted') { to = f.from; name = f.toName; }
    else throw new HttpError(403, 'forbidden');
  } else if (kind === 'order_shipped' || kind === 'order_received') {
    const o = await get(`market_orders/${ref}`);
    if (!o) throw new HttpError(403, 'forbidden');
    if (kind === 'order_shipped' && o.sellerUid === user.uid && o.status === 'shipped') to = o.buyerUid;
    else if (kind === 'order_received' && o.buyerUid === user.uid && o.status === 'received') to = o.sellerUid;
    else throw new HttpError(403, 'forbidden');
    name = o.partTitle;
  } else {
    throw new HttpError(400, 'bad_kind');
  }
  if (!to || to === user.uid) throw new HttpError(403, 'forbidden');
  const sent = await sendPush(env, to, k, name, { ref });
  return json({ ok: true, sent });
}

async function orderCheckout(env, user, url, body) {
  const partId = String(body.partId || '');
  if (!/^[A-Za-z0-9_-]{1,64}$/.test(partId)) throw new HttpError(400, 'bad_part');
  const delivery = String(body.delivery || '');
  if (!DELIVERY_MODES.includes(delivery)) throw new HttpError(400, 'bad_delivery');
  const d = await fs(env, 'GET', `${fsRoot(env)}/market_parts/${partId}`);
  const part = d ? fieldsToObj(d.fields) : null;
  if (!part || part.status !== 'published') throw new HttpError(409, 'not_available');
  if (part.ownerUid === user.uid) throw new HttpError(400, 'own_listing');
  const fee = Number(delivery === 'home' ? part.homeFee : part.stopDeskFee);
  if (!Number.isInteger(fee) || fee < 0 || fee > DELIVERY_FEE_MAX) throw new HttpError(400, 'delivery_unavailable');
  const shipping = cleanShipping(delivery, body.shipping);
  if (!shipping) throw new HttpError(400, 'bad_shipping');
  const price = Number(part.price);
  const com = commissionOf(part.category, price);
  if (!Number.isInteger(price) || price <= 0 || !com) throw new HttpError(400, 'bad_part');
  const amount = price + fee;
  const id = newOrderId();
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
    description: `CarAudit365 - achat ${String(part.title || '').slice(0, 60)}`,
    metadata: { uid: user.uid, kind: 'order', order: id },
  });
  const root = fsRoot(env);
  await fs(env, 'POST', `${root}:commit`, {
    writes: [{
      update: {
        name: `${root}/market_orders/${id}`,
        fields: objToFields({
          partId, partTitle: String(part.title || ''), category: part.category, photo: (part.photos || [])[0] || '',
          price, delivery, deliveryFee: fee, amount,
          commissionRate: com.rate, commission: com.amount, sellerNet: price - com.amount + fee,
          buyerUid: user.uid, sellerUid: part.ownerUid, participants: [user.uid, part.ownerUid],
          shipping, status: 'awaitingPayment', checkoutId: c.id, createdAt: new Date(),
        }),
      },
      currentDocument: { exists: false },
    }],
  });
  return json({
    id: c.id, orderId: id, amount,
    checkout_url: String(c.checkout_url || '').replace(/^http:\/\//i, 'https://'),
  });
}

// Chargily est derrière Cloudflare : un 52x / 530 veut dire que Cloudflare
// n'a pas pu joindre le serveur de Chargily (la demande ne lui est pas
// parvenue), donc on peut réessayer sans risque de double paiement.
const CHARGILY_RETRY = new Set([520, 521, 522, 523, 524, 525, 526, 530]);

async function chargily(env, method, path, body, { tries = 3, wait = 700 } = {}) {
  let last = 'chargily_network';
  for (let i = 0; i < tries; i++) {
    if (i) await new Promise((ok) => setTimeout(ok, wait * i));
    let r;
    try {
      r = await fetch(`${chargilyBase(env.CHARGILY_SECRET_KEY)}${path}`, {
        method,
        headers: {
          authorization: `Bearer ${env.CHARGILY_SECRET_KEY}`,
          'content-type': 'application/json',
          accept: 'application/json',
        },
        body: body ? JSON.stringify(body) : undefined,
      });
    } catch (e) {
      console.log(`chargily ${method} ${path} réseau: ${e}`);
      last = 'chargily_network';
      continue;
    }
    if (r.ok) return r.json();
    const text = await r.text().catch(() => '');
    last = chargilyErrorCode(r.status, text);
    console.log(`chargily ${method} ${path} -> ${r.status} ${text.slice(0, 300)}`);
    if (!CHARGILY_RETRY.has(r.status)) break;
  }
  throw new HttpError(502, last);
}

async function credits(env, uid) {
  const d = await fs(env, 'GET', `${fsRoot(env)}/users/${uid}`);
  return d ? Number(fieldsToObj(d.fields).credits || 0) : 0;
}

async function diagAccount(env, uid) {
  const d = await fs(env, 'GET', `${fsRoot(env)}/users/${uid}`);
  const u = d ? fieldsToObj(d.fields) : {};
  return { credits: Number(u.diagCredits || 0), welcome: u.diagWelcomeUsed !== true };
}

async function diagCredits(env, uid) {
  return (await diagAccount(env, uid)).credits;
}

const diagFreeMode = (env) => env.DIAG_FREE === '1' || env.DIAG_FREE === 'true';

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

// ------------------------------------------- Comptes professionnels / photos

async function readBody(req, limit) {
  if (Number(req.headers.get('content-length') || 0) > limit) throw new HttpError(413, 'too_large');
  const buf = await req.arrayBuffer();
  if (!buf.byteLength) throw new HttpError(400, 'empty');
  if (buf.byteLength > limit) throw new HttpError(413, 'too_large');
  return buf;
}

/** Documents fiscaux : privés (le commerçant et les administrateurs). */
async function proDoc(req, env, user, url) {
  if (!env.MEDIA) throw new HttpError(503, 'storage_not_configured');
  if (req.method === 'PUT' && url.pathname === '/pro/doc') {
    const kind = url.searchParams.get('kind');
    const ext = String(url.searchParams.get('ext') || '').toLowerCase();
    if (!PRO_DOC_KINDS.includes(kind) || !PRO_DOC_TYPES[ext]) throw new HttpError(400, 'bad_doc');
    const buf = await readBody(req, PRO_DOC_LIMIT);
    if (!proDocMatches(ext, buf)) throw new HttpError(400, 'bad_doc');
    const sha256 = await sha256Hex(buf);
    const rand = Math.random().toString(36).slice(2, 10).padEnd(6, '0');
    const key = buildProDocKey(user.uid, kind, sha256, ext, rand);
    await env.MEDIA.put(key, buf, {
      httpMetadata: { contentType: PRO_DOC_TYPES[ext] },
      customMetadata: { uid: user.uid, kind, sha256, uploadedAt: new Date().toISOString() },
    });
    return json({ key, sha256, size: buf.byteLength });
  }
  const key = decodeURIComponent(url.pathname.slice('/pro/doc/'.length));
  const k = parseProDocKey(key);
  if (!k || req.method !== 'GET') throw new HttpError(400, 'bad_key');
  if (k.uid !== user.uid && !(await isAdmin(env, user.uid))) throw new HttpError(403, 'private');
  const obj = await env.MEDIA.get(key);
  if (!obj) throw new HttpError(404, 'not_found');
  return new Response(obj.body, {
    headers: { 'content-type': PRO_DOC_TYPES[k.ext], 'cache-control': 'private, no-store' },
  });
}

/** Photos d'annonces de pièces : visibles par tout utilisateur connecté. */
async function listingPhoto(req, env, user, url) {
  if (!env.MEDIA) throw new HttpError(503, 'storage_not_configured');
  if (req.method === 'PUT' && (url.pathname === '/mp/photo' || url.pathname === '/mp/video')) {
    const video = url.pathname === '/mp/video';
    const buf = await readBody(req, video ? LISTING_VIDEO_LIMIT : LISTING_PHOTO_LIMIT);
    if (video ? !isMp4(buf) : !isJpeg(buf)) throw new HttpError(400, video ? 'not_mp4' : 'not_jpeg');
    const sha256 = await sha256Hex(buf);
    const rand = Math.random().toString(36).slice(2, 10).padEnd(6, '0');
    const key = buildListingPhotoKey(user.uid, sha256, rand, video ? 'mp4' : 'jpg');
    await env.MEDIA.put(key, buf, {
      httpMetadata: { contentType: video ? 'video/mp4' : 'image/jpeg' },
      customMetadata: { uid: user.uid, sha256, uploadedAt: new Date().toISOString() },
    });
    return json({ key, sha256, size: buf.byteLength });
  }
  const key = decodeURIComponent(url.pathname.slice('/'.length));
  const k = parseListingPhotoKey(key);
  if (!k) throw new HttpError(400, 'bad_key');
  if (req.method === 'GET') {
    // Lecture vidéo (Reels) : le lecteur demande des morceaux (Range).
    const range = k.ext === 'mp4' ? req.headers.get('range') : null;
    const obj = range ? await env.MEDIA.get(key, { range: req.headers }) : await env.MEDIA.get(key);
    if (!obj) throw new HttpError(404, 'not_found');
    const headers = {
      'content-type': k.ext === 'mp4' ? 'video/mp4' : 'image/jpeg',
      'cache-control': 'private, max-age=604800',
      'accept-ranges': 'bytes',
    };
    if (range && obj.range && typeof obj.size === 'number') {
      const off = obj.range.offset ?? (obj.range.suffix != null ? obj.size - obj.range.suffix : 0);
      const len = obj.range.length ?? (obj.size - off);
      headers['content-range'] = `bytes ${off}-${off + len - 1}/${obj.size}`;
      headers['content-length'] = String(len);
      return new Response(obj.body, { status: 206, headers });
    }
    return new Response(obj.body, { headers });
  }
  if (req.method === 'DELETE') {
    if (k.uid !== user.uid && !(await isAdmin(env, user.uid))) throw new HttpError(403, 'not_yours');
    await env.MEDIA.delete(key);
    return json({ ok: true });
  }
  return json({ error: 'not_found' }, 404);
}

// ------------------------------------------------- Messagerie Marketplace
// Les médias (photos, vidéos, vocaux) arrivent DÉJÀ CHIFFRÉS par le
// téléphone (chiffrement de bout en bout) : le serveur ne peut pas les lire.
// Il vérifie seulement que l'utilisateur participe à la conversation.

async function chatParticipant(env, thread, uid) {
  const d = await fs(env, 'GET', `${fsRoot(env)}/market_threads/${thread}`);
  const parts = fromFs(d?.fields?.participants) || [];
  return Array.isArray(parts) && parts.includes(uid);
}

async function chatMedia(req, env, user, url) {
  if (!env.MEDIA) throw new HttpError(503, 'storage_not_configured');
  if (req.method === 'PUT' && url.pathname === '/chat') {
    const thread = url.searchParams.get('thread');
    if (!validThreadId(thread)) throw new HttpError(400, 'bad_thread');
    if (!(await chatParticipant(env, thread, user.uid))) throw new HttpError(403, 'not_participant');
    const declared = Number(req.headers.get('content-length') || 0);
    if (declared > CHAT_MEDIA_LIMIT) throw new HttpError(413, 'too_large');
    const buf = await req.arrayBuffer();
    if (!buf.byteLength) throw new HttpError(400, 'empty');
    if (buf.byteLength > CHAT_MEDIA_LIMIT) throw new HttpError(413, 'too_large');
    const sha256 = await sha256Hex(buf);
    const rand = Math.random().toString(36).slice(2, 10).padEnd(6, '0');
    const key = buildChatKey(thread, sha256, rand);
    await env.MEDIA.put(key, buf, {
      httpMetadata: { contentType: 'application/octet-stream' },
      customMetadata: { uid: user.uid, thread, sha256, uploadedAt: new Date().toISOString() },
    });
    return json({ key, sha256, size: buf.byteLength });
  }
  const key = decodeURIComponent(url.pathname.slice('/chat/'.length));
  const k = parseChatKey(key);
  if (!k) throw new HttpError(400, 'bad_key');
  if (!(await chatParticipant(env, k.thread, user.uid))) throw new HttpError(403, 'not_participant');
  if (req.method === 'GET') {
    const obj = await env.MEDIA.get(key);
    if (!obj) throw new HttpError(404, 'not_found');
    return new Response(obj.body, {
      headers: { 'content-type': 'application/octet-stream', 'cache-control': 'private, max-age=86400' },
    });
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

// ------------------------------------------------- Diagnostic de panne (IA)

const DIAG_MODELS = {
  claude: 'claude-sonnet-5-5',
  // gemini-2.5-* est réservé aux anciens comptes : les nouveaux reçoivent 404.
  gemini: ['gemini-3.8-flash', 'gemini-3.5-flash-lite', 'gemini-3.6-flash', 'gemini-2.5-flash'],
  openai: 'gpt-6.1-terra',
  openaiAudio: 'gpt-audio-1.5',
};

/** Raison courte d'un échec d'IA (code HTTP + message), pour l'afficher dans l'appli. */
function aiError(res) {
  if (!res) return 'none';
  if (res.status === 0) return 'timeout_or_network';
  const e = res.data?.error;
  const m = (typeof e === 'string' ? e : (e?.message || e?.type || e?.status || '')) || '';
  return `http_${res.status}${m ? `: ${String(m).replace(/\s+/g, ' ').slice(0, 120)}` : ''}`;
}

const geminiModels = (env) => (env.GEMINI_MODEL ? [env.GEMINI_MODEL] : DIAG_MODELS.gemini);

/**
 * Gemini : essaie les modèles dans l'ordre. Sur 503 (surcharge) on réessaie
 * une fois après une courte pause, puis on passe au modèle suivant ; on
 * s'arrête seulement si la clé est refusée (401/403).
 */
async function geminiCall(env, body, errs, tag, timeoutMs) {
  let res = null;
  const fails = [];
  for (const model of geminiModels(env)) {
    for (let attempt = 0; attempt < 2; attempt++) {
      res = await aiFetch(
        `https://generativelanguage.googleapis.com/v1beta/models/${encodeURIComponent(model)}:generateContent`,
        { 'x-goog-api-key': env.GEMINI_API_KEY }, body, timeoutMs);
      if (res.ok) return res;
      if (res.status !== 503 || attempt) break;
      await new Promise((ok) => setTimeout(ok, env.GEMINI_RETRY_MS === undefined ? 1500 : Number(env.GEMINI_RETRY_MS)));
    }
    fails.push(`${model} ${aiError(res)}`.slice(0, 90));
    errs[tag] = fails.join(' | ');
    if (res.status === 401 || res.status === 403) return res;
  }
  return res;
}

/** Appel HTTP JSON vers une IA ; renvoie null en cas d'échec (on passe à la suivante). */
async function aiFetch(url, headers, body, timeoutMs = 60_000) {
  const ctl = new AbortController();
  const timer = setTimeout(() => ctl.abort(), timeoutMs);
  try {
    const r = await fetch(url, {
      method: 'POST', signal: ctl.signal,
      headers: { 'content-type': 'application/json', ...headers },
      body: JSON.stringify(body),
    });
    const data = await r.json().catch(() => null);
    return { ok: r.ok, status: r.status, data };
  } catch {
    return { ok: false, status: 0, data: null };
  } finally {
    clearTimeout(timer);
  }
}

const geminiText = (d) => ((d?.candidates?.[0]?.content?.parts) || []).map((x) => x.text || '').join('').trim();
const openaiText = (d) => String(d?.choices?.[0]?.message?.content || '').trim();

/** Écoute le son du moteur : Gemini d'abord (gratuit), ChatGPT audio en secours. */
async function diagListen(env, r, errs = {}) {
  const prompt = audioPrompt(r);
  if (env.GEMINI_API_KEY) {
    const res = await geminiCall(env, {
      contents: [{ role: 'user', parts: [{ text: prompt }, { inline_data: { mime_type: 'audio/wav', data: r.audio } }] }],
      generationConfig: { maxOutputTokens: 2048 },
    }, errs, 'gemini_audio', 60_000);
    const t = res?.ok && geminiText(res.data);
    if (t) return { notes: t.slice(0, 2000), by: 'gemini' };
    if (res?.ok) errs.gemini_audio = 'empty';
  }
  if (env.OPENAI_API_KEY) {
    const res = await aiFetch('https://api.openai.com/v1/chat/completions',
      { authorization: `Bearer ${env.OPENAI_API_KEY}` },
      {
        model: env.OPENAI_AUDIO_MODEL || DIAG_MODELS.openaiAudio,
        modalities: ['text'], store: false,
        messages: [{ role: 'user', content: [
          { type: 'text', text: prompt },
          { type: 'input_audio', input_audio: { data: r.audio, format: 'wav' } },
        ] }],
      });
    const t = res.ok && openaiText(res.data);
    if (t) return { notes: t.slice(0, 2000), by: 'openai' };
    errs.openai_audio = res.ok ? 'empty' : aiError(res);
  }
  return null;
}

async function diagClaude(env, r, prompt, errs = {}) {
  const content = [
    ...r.photos.map((data) => ({ type: 'image', source: { type: 'base64', media_type: 'image/jpeg', data } })),
    { type: 'text', text: prompt },
  ];
  const body = {
    model: env.CLAUDE_MODEL || DIAG_MODELS.claude,
    max_tokens: 16000,
    system: DIAG_SYSTEM,
    messages: [{ role: 'user', content }],
    output_config: { effort: 'medium', format: { type: 'json_schema', schema: DIAG_SCHEMA } },
  };
  const headers = { 'x-api-key': env.ANTHROPIC_API_KEY, 'anthropic-version': '2023-06-01' };
  // Si Claude refuse (filtre de sécurité), l'API bascule sur un autre modèle.
  let res = await aiFetch('https://api.anthropic.com/v1/messages',
    { ...headers, 'anthropic-beta': 'server-side-fallback-2026-07-01' }, { ...body, fallbacks: 'default' }, 90_000);
  if (res.status === 400) res = await aiFetch('https://api.anthropic.com/v1/messages', headers, body, 90_000);
  if (!res.ok || res.data?.stop_reason === 'refusal') {
    errs.claude = res.ok ? 'refusal' : aiError(res);
    return null;
  }
  const text = (res.data?.content || []).filter((b) => b.type === 'text').map((b) => b.text).join('');
  return parseJsonLoose(text);
}

async function diagGemini(env, r, prompt, errs = {}) {
  const res = await geminiCall(env, {
    systemInstruction: { parts: [{ text: `${DIAG_SYSTEM}\n\nSchéma JSON de la réponse :\n${JSON.stringify(DIAG_SCHEMA)}` }] },
    contents: [{ role: 'user', parts: [
      ...r.photos.map((data) => ({ inline_data: { mime_type: 'image/jpeg', data } })),
      { text: prompt },
    ] }],
    generationConfig: { responseMimeType: 'application/json', maxOutputTokens: 8192 },
  }, errs, 'gemini', 90_000);
  if (!res?.ok) return null;
  const out = parseJsonLoose(geminiText(res.data));
  if (!out) errs.gemini = 'bad_json';
  return out;
}

async function diagOpenai(env, r, prompt, errs = {}) {
  const res = await aiFetch('https://api.openai.com/v1/chat/completions',
    { authorization: `Bearer ${env.OPENAI_API_KEY}` },
    {
      model: env.OPENAI_MODEL || DIAG_MODELS.openai, store: false,
      response_format: { type: 'json_schema', json_schema: { name: 'diagnostic', strict: true, schema: DIAG_SCHEMA } },
      messages: [
        { role: 'system', content: DIAG_SYSTEM },
        { role: 'user', content: [
          ...r.photos.map((data) => ({ type: 'image_url', image_url: { url: `data:image/jpeg;base64,${data}` } })),
          { type: 'text', text: prompt },
        ] },
      ],
    }, 90_000);
  if (!res.ok) {
    errs.openai = aiError(res);
    return null;
  }
  const out = parseJsonLoose(openaiText(res.data));
  if (!out) errs.openai = 'bad_json';
  return out;
}

/**
 * GET /diag/check : teste chaque IA avec une toute petite question (ouvrable
 * dans un navigateur). Résultat gardé 2 min pour éviter les abus.
 */
async function diagCheck(env) {
  const key = 'diagcheck/last';
  if (env.MEDIA) {
    const o = await env.MEDIA.get(key);
    if (o) {
      const c = JSON.parse(await o.text());
      if (Date.now() - c.at < 120_000) return json({ ...c.res, cached: true });
    }
  }
  const ping = 'Réponds seulement {"ok":true}';
  const res = { version: WORKER_VERSION };
  const errs = {};
  if (env.GEMINI_API_KEY) {
    const r = await geminiCall(env, { contents: [{ role: 'user', parts: [{ text: ping }] }], generationConfig: { maxOutputTokens: 50 } }, errs, 'gemini', 30_000);
    res.gemini = r?.ok ? 'ok' : errs.gemini;
  } else res.gemini = 'no_key';
  if (env.OPENAI_API_KEY) {
    const r = await aiFetch('https://api.openai.com/v1/chat/completions', { authorization: `Bearer ${env.OPENAI_API_KEY}` },
      { model: env.OPENAI_MODEL || DIAG_MODELS.openai, store: false, messages: [{ role: 'user', content: ping }] }, 30_000);
    res.openai = r.ok ? 'ok' : aiError(r);
  } else res.openai = 'no_key';
  if (env.ANTHROPIC_API_KEY) {
    const r = await aiFetch('https://api.anthropic.com/v1/messages', { 'x-api-key': env.ANTHROPIC_API_KEY, 'anthropic-version': '2023-06-01' },
      { model: env.CLAUDE_MODEL || DIAG_MODELS.claude, max_tokens: 50, messages: [{ role: 'user', content: ping }] }, 30_000);
    res.claude = r.ok ? 'ok' : aiError(r);
  } else res.claude = 'no_key';
  if (env.MEDIA) await env.MEDIA.put(key, JSON.stringify({ at: Date.now(), res }));
  return json(res);
}

/** Nombre de diagnostics commencés aujourd'hui (marqueurs R2 diagu/{uid}/{jour}/…). */
async function diagCount(env, uid, day) {
  if (!env.MEDIA) return 0;
  const l = await env.MEDIA.list({ prefix: `diagu/${uid}/${day}/`, limit: 100 });
  return l.objects.length;
}

/** Carnet payé et en cours de validité pour ce VIN ? */
async function hasPaidCarnet(env, uid, vin) {
  if (!vin) return false;
  const d = await fs(env, 'GET', `${fsRoot(env)}/users/${uid}/vehicleSubs/${vin}`);
  const exp = d ? fieldsToObj(d.fields).expiresAt : null;
  return !!exp && new Date(exp).getTime() > Date.now();
}

async function diagRoute(req, env, user) {
  if (!env.ANTHROPIC_API_KEY && !env.GEMINI_API_KEY && !env.OPENAI_API_KEY) {
    throw new HttpError(503, 'diag_not_configured');
  }
  if (Number(req.headers.get('content-length') || 0) > DIAG_BODY_MAX) throw new HttpError(413, 'too_large');
  let r;
  try {
    r = cleanDiagRequest(await req.json());
  } catch (e) {
    throw new HttpError(e instanceof SyntaxError ? 400 : (e.message === 'too_large' ? 413 : 400),
      e instanceof SyntaxError ? 'bad_json' : e.message);
  }
  const body = r;
  if (!env.MEDIA) throw new HttpError(503, 'storage_not_configured');
  // Le VIN sert seulement à vérifier le carnet payé : il n'est jamais envoyé aux IA.
  // DIAG_FREE = "1" : essais (gratuit, sans carnet ni crédit).
  // Sinon : 1er diagnostic offert à chaque compte (sans véhicule ni carnet),
  // puis carnet payé + 1 crédit par diagnostic.
  const free = diagFreeMode(env);
  let welcome = false;
  const day = new Date().toISOString().slice(0, 10);
  // Un diagnostic = une session : le crédit est pris au premier appel, les
  // questions suivantes (même session) sont comprises.
  let session = null;
  const sessKey = body.session && `diags/${user.uid}/${body.session}`;
  if (sessKey) {
    const o = await env.MEDIA.get(sessKey);
    session = o ? JSON.parse(await o.text()) : null;
    if (!session || Date.now() - session.at > DIAG_SESSION_MS) throw new HttpError(410, 'session_expired');
    if (session.calls >= DIAG_SESSION_CALLS) body.final = true;
    if (session.calls > DIAG_SESSION_CALLS) throw new HttpError(429, 'session_done');
  } else {
    if (!free) {
      const acc = await diagAccount(env, user.uid);
      welcome = acc.welcome;
      if (!welcome) {
        if (!(await hasPaidCarnet(env, user.uid, body.vin))) throw new HttpError(402, 'carnet_required');
        if (acc.credits < 1) throw new HttpError(402, 'no_diag_credits');
      }
    }
    if ((await diagCount(env, user.uid, day)) >= DIAG_PER_DAY) throw new HttpError(429, 'too_many');
    body.round = 0;
    body.answers = [];
  }

  let audioNotes = body.audioNotes;
  let heardBy = null;
  const errs = {};
  if (body.audio) {
    const heard = await diagListen(env, body, errs);
    if (heard) {
      audioNotes = heard.notes;
      heardBy = heard.by;
    }
  }
  const forceResult = body.final || body.round >= 2;
  if (forceResult) body.final = true;
  const prompt = diagPrompt(body, audioNotes);
  let out = null;
  let by = null;
  // Gemini d'abord (offre gratuite), puis ChatGPT, puis Claude.
  for (const [name, key, fn] of [
    ['gemini', env.GEMINI_API_KEY, diagGemini],
    ['openai', env.OPENAI_API_KEY, diagOpenai],
    ['claude', env.ANTHROPIC_API_KEY, diagClaude],
  ]) {
    if (!key) continue;
    out = normalizeDiag(await fn(env, body, prompt, errs), { forceResult });
    if (!out && !errs[name]) errs[name] = 'bad_answer';
    if (out) {
      by = name;
      break;
    }
  }
  if (!out) {
    console.log('diag_failed', JSON.stringify(errs));
    throw new HttpError(502, 'diag_failed', errs);
  }
  let id = body.session;
  let left = null;
  if (session) {
    session.calls += 1;
    await env.MEDIA.put(sessKey, JSON.stringify(session));
  } else {
    // Réponse obtenue : on prend le crédit maintenant (pas de crédit perdu si l'IA échoue).
    if (!free) {
      const paid = await txn(env, async (get, root) => {
        const u = (await get(`users/${user.uid}`)) || {};
        if (welcome) {
          if (u.diagWelcomeUsed === true) return { writes: [], result: false };
          return { writes: [upsert(root, `users/${user.uid}`, { diagWelcomeUsed: true })], result: true };
        }
        if (Number(u.diagCredits || 0) < 1) return { writes: [], result: false };
        return { writes: [increment(root, `users/${user.uid}`, 'diagCredits', -1)], result: true };
      });
      if (!paid) throw new HttpError(402, 'no_diag_credits');
      left = await diagCredits(env, user.uid);
    }
    id = newDiagSession();
    await env.MEDIA.put(`diags/${user.uid}/${id}`, JSON.stringify({ at: Date.now(), calls: 1 }));
    await env.MEDIA.put(`diagu/${user.uid}/${day}/${Date.now()}-${crypto.randomUUID()}`, '');
  }
  return json({ ...out, session: id, audioNotes: audioNotes || '', heardBy, by, diagCredits: left });
}

async function route(req, env) {
  const url = new URL(req.url);
  const p = url.pathname;

  // Version visible dans un navigateur : permet de vérifier le déploiement.
  if (req.method === 'GET' && p === '/diag/check') return diagCheck(env);
  if (req.method === 'GET' && p === '/') {
    return json({ ok: true, service: 'caraudit365', version: WORKER_VERSION, garage: true });
  }

  // Page d'invitation publique (lien partagé par un utilisateur).
  const inv = /^\/i\/([A-Z0-9]{6})$/.exec(p);
  if (req.method === 'GET' && inv) {
    return new Response(invitePage(inv[1], env.DOWNLOAD_URL), {
      headers: {
        'content-type': 'text/html; charset=utf-8',
        'content-security-policy': "default-src 'none'; style-src 'unsafe-inline'",
        'cache-control': 'public, max-age=3600',
      },
    });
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

  // Serveurs ICE pour les appels (relais TURN Cloudflare si configuré).
  if (req.method === 'GET' && p === '/turn') {
    if (!env.TURN_KEY_ID || !env.TURN_KEY_API_TOKEN) return json({ iceServers: DEFAULT_STUN, turn: false });
    const r = await fetch(`https://rtc.live.cloudflare.com/v1/turn/keys/${env.TURN_KEY_ID}/credentials/generate-ice-servers`, {
      method: 'POST',
      headers: { authorization: `Bearer ${env.TURN_KEY_API_TOKEN}`, 'content-type': 'application/json' },
      body: JSON.stringify({ ttl: TURN_TTL }),
    });
    if (!r.ok) return json({ iceServers: DEFAULT_STUN, turn: false });
    const ice = normalizeIce(await r.json());
    return json({ iceServers: ice.length ? ice : DEFAULT_STUN, turn: ice.some((s) => s.username) });
  }

  if (req.method === 'GET' && p === '/me') {
    const d = await fs(env, 'GET', `${fsRoot(env)}/users/${user.uid}/unlocked?pageSize=300`);
    const vins = (d?.documents || []).map((x) => x.name.split('/').pop());
    const da = await diagAccount(env, user.uid);
    return json({
      credits: await credits(env, user.uid), unlocked: vins,
      diagCredits: da.credits, diagWelcome: da.welcome, diagFree: diagFreeMode(env),
    });
  }

  if (req.method === 'POST' && p === '/diag') return diagRoute(req, env, user);
  if (req.method === 'GET' && p.startsWith('/plate/')) return plateLookup(env, user, p);
  if (p === '/media' || p.startsWith('/media/')) return media(req, env, user, url);
  if (p === '/chat' || p.startsWith('/chat/')) return chatMedia(req, env, user, url);
  if (p === '/pro/doc' || p.startsWith('/pro/doc/')) return proDoc(req, env, user, url);
  if (p === '/mp/photo' || p.startsWith('/mp/')) return listingPhoto(req, env, user, url);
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

  if (req.method === 'POST' && p === '/push') return pushRoute(env, user, body);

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
    // Ancienne appli : { vin } ; nouvelle : { vins: [vin1, vin2] }.
    const raw = Array.isArray(body.vins) ? body.vins : [body.vin];
    if (!raw.length || raw.length > GARAGE_VEHICLES) throw new HttpError(400, 'bad_vin');
    const vins = [];
    for (const r of raw) {
      const n = normalizeVin(r);
      if (!n) throw new HttpError(400, 'bad_vin');
      if (!vins.includes(n)) vins.push(n);
    }
    const vin = vins[0];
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
      description: `CarAudit365 - carnet d'entretien, ${vins.length} véhicule(s), 1 an (${vins.join(', ')})`,
      metadata: vins[1]
        ? { uid: user.uid, kind: 'garage', vin, vin2: vins[1] }
        : { uid: user.uid, kind: 'garage', vin },
    });
    return json({
      id: c.id, checkout_url: String(c.checkout_url || '').replace(/^http:\/\//i, 'https://'),
      amount: GARAGE_PRICE,
    });
  }

  if (req.method === 'POST' && p === '/diag/checkout') {
    const n = Number(body.diags);
    const amount = DIAG_OFFERS[n];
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
      description: `CarAudit365 - ${n} diagnostic(s) IA`,
      metadata: { uid: user.uid, kind: 'diag', diags: String(n) },
    });
    return json({ id: c.id, checkout_url: String(c.checkout_url || '').replace(/^http:\/\//i, 'https://'), amount });
  }

  if (req.method === 'POST' && p === '/order/checkout') return orderCheckout(env, user, url, body);
  if (req.method === 'POST' && p === '/boost/checkout') return boostCheckout(env, user, url, body);

  if (req.method === 'POST' && p === '/pro/checkout') {
    // Documents envoyés (en vérification) ou validés : paiement immédiat.
    // Un compte refusé ne peut pas payer.
    const d = await fs(env, 'GET', `${fsRoot(env)}/market_pro/${user.uid}`);
    const pro = d ? fieldsToObj(d.fields) : null;
    if (!pro || !['pending', 'approved'].includes(pro.status)) throw new HttpError(403, 'pro_not_approved');
    const method = body.method === 'cib' ? 'cib' : 'edahabia';
    const locale = ['ar', 'en', 'fr'].includes(body.locale) ? body.locale : 'fr';
    const c = await chargily(env, 'POST', '/checkouts', {
      amount: PRO_PRICE,
      currency: 'dzd',
      payment_method: method,
      success_url: SUCCESS_URL,
      failure_url: FAILURE_URL,
      webhook_endpoint: `${url.origin}/webhook`,
      locale,
      description: 'CarAudit365 - abonnement professionnel Marketplace (30 jours)',
      metadata: { uid: user.uid, kind: 'pro' },
    });
    return json({
      id: c.id, checkout_url: String(c.checkout_url || '').replace(/^http:\/\//i, 'https://'),
      amount: PRO_PRICE,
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
    if ((c.metadata || {}).kind === 'pro') {
      const d = await fs(env, 'GET', `${fsRoot(env)}/market_pro/${user.uid}`);
      expiresAt = d ? fieldsToObj(d.fields).paidUntil || null : null;
    }
    if ((c.metadata || {}).kind === 'boost' && BOOST_TARGETS[c.metadata.target] && validDocId(c.metadata.id)) {
      const d = await fs(env, 'GET', `${fsRoot(env)}/${BOOST_TARGETS[c.metadata.target]}/${c.metadata.id}`);
      expiresAt = d ? fieldsToObj(d.fields).boostUntil || null : null;
    }
    let order = null;
    if ((c.metadata || {}).kind === 'order') {
      const d = await fs(env, 'GET', `${fsRoot(env)}/market_orders/${c.metadata.order}`);
      order = d ? fieldsToObj(d.fields).status || null : null;
    }
    return json({
      order,
      status: c.status, reports: Number((c.metadata || {}).reports || 0),
      kind: (c.metadata || {}).kind || 'reports', expiresAt,
      amount: c.amount, method: c.payment_method || null,
      credits: await credits(env, user.uid),
      diags: Number((c.metadata || {}).diags || 0),
      diagCredits: (c.metadata || {}).kind === 'diag' ? await diagCredits(env, user.uid) : undefined,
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

async function vehicleProxy(req, env) {
  const url = new URL(req.url);
  const r = vpRequest(url.searchParams.get('u') || '', req.headers, env);
  if (!r) throw new HttpError(400, 'vp_forbidden');
  if (r.missing) throw new HttpError(401, 'vp_no_key', r.missing);
  const res = await fetch(r.url, {
    headers: { 'user-agent': 'CarAudit365/1.0 (https://www.caraudit365.com)', ...r.headers },
  });
  return new Response(res.body, {
    status: res.status,
    headers: { 'content-type': res.headers.get('content-type') || 'application/json' },
  });
}

async function handle(req, env) {
  try {
    if (req.method === 'GET' && new URL(req.url).pathname === '/vp') return await vehicleProxy(req, env);
    return await route(req, env);
  } catch (e) {
    if (e instanceof HttpError) return json(e.detail ? { error: e.code, detail: e.detail } : { error: e.code }, e.status);
    return json({ error: 'server_error' }, 500);
  }
}

export default {
  async fetch(req, env) {
    const origin = corsOrigin(req.headers.get('origin'));
    if (req.method === 'OPTIONS') {
      return new Response(null, { status: 204, headers: origin ? corsHeaders(origin) : {} });
    }
    const res = await handle(req, env);
    if (!origin) return res;
    const out = new Response(res.body, res);
    for (const [k, v] of Object.entries(corsHeaders(origin))) out.headers.set(k, v);
    return out;
  },
};
