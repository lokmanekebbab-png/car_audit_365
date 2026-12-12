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
const GARAGE_PRICE = 500;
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

// Généré par tool/legal/legal_web.dart depuis lib/ui/account/legal_texts*.dart.
// Ne pas modifier à la main.
const LEGAL = {
 "privacy_fr": {
  "title": "Politique de confidentialité",
  "updated": "Dernière mise à jour : 12 décembre 2026",
  "notice": "",
  "sections": [
   [
    "Préambule",
    "CarAudit365 attache une grande importance à la protection de la vie privée de ses utilisateurs. La présente politique est établie conformément à la loi n° 18-07 du 10 juin 2018 relative à la protection des personnes physiques dans le traitement des données à caractère personnel, ainsi qu'aux autres textes algériens applicables."
   ],
   [
    "1. Définitions",
    "« Donnée à caractère personnel » : toute information concernant une personne physique identifiée ou identifiable.\n« Utilisateur » : toute personne qui télécharge, installe ou utilise l'application CarAudit365.\n« Rapport » : document d'historique d'un véhicule établi à partir de son numéro d'identification (VIN).\n« CarAudit365 », « nous » : la société éditrice de l'application, désignée ci-dessous."
   ],
   [
    "2. Objet de la présente politique",
    "Cette politique explique quelles données nous collectons, pourquoi, sur quel fondement, avec qui elles sont partagées, combien de temps elles sont conservées et comment vous pouvez exercer vos droits."
   ],
   [
    "3. Responsable du traitement",
    "SARL ELEGANCE EVENTS (startup)\nSiège social : Lot El Hayet N°311, Constantine, Algérie\nRegistre de commerce : 24B0074622-00/25\nNIF : 002425007462253\nNIS : 002425010025170\nAdresse électronique : support@caraudit365.com | dpo@caraudit365.com\nService client : +213 794 57 87 27"
   ],
   [
    "4. Délégué à la protection des données",
    "Pour toute question relative à vos données personnelles, vous pouvez contacter notre délégué à la protection des données (DPO) à l'adresse dpo@caraudit365.com."
   ],
   [
    "5. Données collectées",
    "• Données de compte : adresse électronique ou numéro de téléphone, mot de passe (stocké sous forme chiffrée).\n• Données de recherche : numéros VIN et immatriculations saisis ou scannés, rapports achetés.\n• Photos prises avec la caméra pour lire le VIN : l'analyse se fait sur le téléphone, la photo n'est pas envoyée à nos serveurs.\n• Données de paiement : montant, offre choisie, identifiant et statut de la transaction. Les données de carte CIB ou Edahabia sont saisies directement chez Chargily Pay ; CarAudit365 n'y a jamais accès.\n• Position GPS : uniquement lorsque vous ouvrez un écran de signalement (vol, accident, véhicule recherché, chute) et après votre autorisation.\n• Données de l'accéléromètre : analysées sur le téléphone pour la détection de chute, jamais enregistrées ni transmises.\n• Messages envoyés au service client.\n• Données techniques : modèle de l'appareil, version d'Android et de l'application, langue, journaux d'erreurs."
   ],
   [
    "6. Finalités",
    "Vos données servent à :\n• créer et gérer votre compte ;\n• établir et vous fournir les rapports de véhicules ;\n• traiter vos paiements et émettre vos factures ;\n• préparer les signalements que vous décidez d'envoyer aux autorités ou à vos proches ;\n• répondre à vos demandes ;\n• prévenir la fraude et sécuriser le service ;\n• respecter nos obligations légales, comptables et fiscales ;\n• améliorer l'application (statistiques anonymes)."
   ],
   [
    "7. Fondements du traitement",
    "• L'exécution du contrat qui nous lie (compte, rapports, paiements).\n• Le respect d'une obligation légale (facturation, réquisitions des autorités).\n• Notre intérêt légitime (sécurité, lutte contre la fraude, amélioration du service).\n• Votre consentement (position GPS, notifications), que vous pouvez retirer à tout moment dans les réglages du téléphone ou de l'application."
   ],
   [
    "8. Destinataires des données",
    "• Le personnel habilité de CarAudit365, dans la limite de ses fonctions.\n• Chargily Pay, pour le traitement des paiements.\n• Les fournisseurs de données sur les véhicules (bases internationales de décodage VIN, de kilométrage, de vol et de rappels) : seul le numéro VIN leur est transmis, jamais votre identité.\n• Nos prestataires techniques (hébergement, maintenance), tenus à la confidentialité.\n• Les autorités administratives et judiciaires, sur réquisition légale.\nUn signalement (SMS ou partage) n'est envoyé qu'aux destinataires que vous choisissez vous-même. CarAudit365 ne transmet aucune donnée à la Police ou à la Gendarmerie sans votre action."
   ],
   [
    "9. Transferts hors d'Algérie",
    "Certains fournisseurs de données sur les véhicules sont situés à l'étranger. Le numéro VIN, qui ne permet pas à lui seul de vous identifier, peut donc leur être transmis. Aucun transfert de vos données d'identité n'est effectué hors d'Algérie sans les garanties et autorisations prévues par la loi n° 18-07."
   ],
   [
    "10. Durées de conservation",
    "• Compte : pendant toute la durée d'utilisation, puis supprimé dans un délai de 3 ans après la dernière activité.\n• Rapports achetés : enregistrés sur votre téléphone tant que vous ne désinstallez pas l'application.\n• Factures et données comptables : 10 ans, conformément à la loi.\n• Messages au service client : 3 ans.\n• Position GPS : non conservée par CarAudit365, elle reste dans le message que vous envoyez.\n• Données de lutte contre la fraude : 5 ans maximum."
   ],
   [
    "11. Sécurité",
    "Nous mettons en œuvre des mesures techniques et organisationnelles adaptées (chiffrement des échanges, stockage sécurisé des identifiants, accès restreints) pour protéger vos données contre la perte, l'accès non autorisé ou la divulgation. En cas de violation de données susceptible de porter atteinte à vos droits, nous informerons l'autorité compétente et les personnes concernées dans les conditions prévues par la loi."
   ],
   [
    "12. Cookies et traceurs",
    "L'application et le site CarAudit365 peuvent utiliser des cookies et traceurs. Leur fonctionnement est détaillé dans notre Politique de cookies."
   ],
   [
    "13. Mineurs",
    "CarAudit365 est destiné aux personnes âgées de 18 ans et plus. Nous ne collectons pas sciemment de données concernant des mineurs."
   ],
   [
    "14. Vos droits",
    "Conformément à la loi n° 18-07, vous disposez d'un droit d'information, d'accès, de rectification, d'opposition et de suppression de vos données. Vous pouvez exercer ces droits en écrivant à dpo@caraudit365.com, en précisant votre demande et en joignant tout élément permettant de vous identifier. Nous répondons dans les délais légaux.\nVous pouvez également saisir l'Autorité nationale de protection des données à caractère personnel (ANPDP)."
   ],
   [
    "15. Modifications",
    "Nous pouvons modifier la présente politique pour tenir compte de l'évolution de l'application ou de la loi. La version en vigueur est toujours accessible dans l'application, avec sa date de mise à jour. En cas de changement important, vous en serez informé."
   ],
   [
    "16. Entrée en vigueur",
    "La présente politique entre en vigueur à la date de sa publication dans l'application."
   ]
  ]
 },
 "privacy_ar": {
  "title": "سياسة الخصوصية",
  "updated": "آخر تحديث: 12 ديسمبر 2026",
  "notice": "هذه ترجمة مقدمة للتسهيل. في حال وجود أي اختلاف، تعتمد النسخة الفرنسية.",
  "sections": [
   [
    "تمهيد",
    "تولي CarAudit365 أهمية كبيرة لحماية الحياة الخاصة لمستخدميها. أُعدّت هذه السياسة وفقًا للقانون رقم 18-07 المؤرخ في 10 يونيو 2018 المتعلق بحماية الأشخاص الطبيعيين في مجال معالجة المعطيات ذات الطابع الشخصي، وللنصوص الجزائرية الأخرى المعمول بها."
   ],
   [
    "1. التعاريف",
    "«معطيات ذات طابع شخصي»: كل معلومة تتعلق بشخص طبيعي معرَّف أو قابل للتعريف.\n«المستخدم»: كل شخص يقوم بتنزيل تطبيق CarAudit365 أو تثبيته أو استعماله.\n«التقرير»: وثيقة تاريخ مركبة تُعدّ انطلاقًا من رقم تعريفها (VIN).\n«CarAudit365»، «نحن»: الشركة الناشرة للتطبيق، المذكورة أدناه."
   ],
   [
    "2. موضوع هذه السياسة",
    "توضح هذه السياسة المعطيات التي نجمعها، ولماذا، وعلى أي أساس، ومع من نتقاسمها، ومدة الاحتفاظ بها، وكيف يمكنك ممارسة حقوقك."
   ],
   [
    "3. المسؤول عن المعالجة",
    "SARL ELEGANCE EVENTS (مؤسسة ناشئة)\nالمقر الاجتماعي: Lot El Hayet N°311، قسنطينة، الجزائر\nالسجل التجاري: 24B0074622-00/25\nرقم التعريف الجبائي: 002425007462253\nرقم التعريف الإحصائي: 002425010025170\nالبريد الإلكتروني: support@caraudit365.com | dpo@caraudit365.com\nخدمة الزبائن: ⁦+213 794 57 87 27⁩"
   ],
   [
    "4. مندوب حماية المعطيات",
    "لأي سؤال يخص معطياتك الشخصية، يمكنك التواصل مع مندوب حماية المعطيات (DPO) عبر العنوان dpo@caraudit365.com."
   ],
   [
    "5. المعطيات المجمعة",
    "• معطيات الحساب: البريد الإلكتروني أو رقم الهاتف، كلمة المرور (محفوظة بشكل مشفر).\n• معطيات البحث: أرقام VIN وأرقام التسجيل المدخلة أو الممسوحة، والتقارير المشتراة.\n• الصور الملتقطة بالكاميرا لقراءة رقم VIN: يتم التحليل على الهاتف ولا تُرسل الصورة إلى خوادمنا.\n• معطيات الدفع: المبلغ، العرض المختار، معرّف المعاملة وحالتها. تُدخل بيانات بطاقة CIB أو الذهبية مباشرة لدى Chargily Pay، ولا تطّلع عليها CarAudit365 أبدًا.\n• الموقع الجغرافي (GPS): فقط عند فتح شاشة تبليغ (سرقة، حادث، مركبة مبحوث عنها، سقوط) وبعد موافقتك.\n• معطيات مقياس التسارع: تُحلَّل على الهاتف لكشف السقوط، ولا تُسجَّل ولا تُرسل أبدًا.\n• الرسائل المرسلة إلى خدمة الزبائن.\n• المعطيات التقنية: طراز الجهاز، إصدار أندرويد والتطبيق، اللغة، سجلات الأخطاء."
   ],
   [
    "6. الأغراض",
    "تُستعمل معطياتك من أجل:\n• إنشاء حسابك وتسييره؛\n• إعداد تقارير المركبات وتقديمها لك؛\n• معالجة مدفوعاتك وإصدار فواتيرك؛\n• تحضير التبليغات التي تقرر إرسالها إلى السلطات أو إلى أقاربك؛\n• الرد على طلباتك؛\n• الوقاية من الاحتيال وتأمين الخدمة؛\n• احترام التزاماتنا القانونية والمحاسبية والجبائية؛\n• تحسين التطبيق (إحصائيات مجهولة الهوية)."
   ],
   [
    "7. أسس المعالجة",
    "• تنفيذ العقد الذي يربطنا (الحساب، التقارير، المدفوعات).\n• احترام التزام قانوني (الفوترة، طلبات السلطات).\n• مصلحتنا المشروعة (الأمن، مكافحة الاحتيال، تحسين الخدمة).\n• موافقتك (الموقع الجغرافي، الإشعارات)، والتي يمكنك سحبها في أي وقت من إعدادات الهاتف أو التطبيق."
   ],
   [
    "8. المستفيدون من المعطيات",
    "• المستخدمون المؤهلون لدى CarAudit365، في حدود مهامهم.\n• Chargily Pay، لمعالجة المدفوعات.\n• مزودو معطيات المركبات (قواعد دولية لفك رموز VIN والمسافة المقطوعة والسرقة والاستدعاءات): يُرسل إليهم رقم VIN فقط، وليس هويتك أبدًا.\n• مزودو خدماتنا التقنية (الاستضافة، الصيانة)، الملزمون بالسرية.\n• السلطات الإدارية والقضائية، بناءً على طلب قانوني.\nلا يُرسل التبليغ (رسالة قصيرة أو مشاركة) إلا إلى المستلمين الذين تختارهم بنفسك. لا ترسل CarAudit365 أي معطيات إلى الشرطة أو الدرك دون تدخل منك."
   ],
   [
    "9. النقل خارج الجزائر",
    "يقع بعض مزودي معطيات المركبات خارج الجزائر. لذلك قد يُرسل إليهم رقم VIN، الذي لا يسمح وحده بتحديد هويتك. لا يتم أي نقل لمعطيات هويتك خارج الجزائر دون الضمانات والتراخيص المنصوص عليها في القانون رقم 18-07."
   ],
   [
    "10. مدة الاحتفاظ",
    "• الحساب: طوال مدة الاستعمال، ثم يُحذف خلال 3 سنوات بعد آخر نشاط.\n• التقارير المشتراة: محفوظة على هاتفك ما لم تحذف التطبيق.\n• الفواتير والمعطيات المحاسبية: 10 سنوات وفقًا للقانون.\n• الرسائل إلى خدمة الزبائن: 3 سنوات.\n• الموقع الجغرافي: لا تحتفظ به CarAudit365، ويبقى في الرسالة التي ترسلها.\n• معطيات مكافحة الاحتيال: 5 سنوات كحد أقصى."
   ],
   [
    "11. الأمن",
    "نتخذ تدابير تقنية وتنظيمية ملائمة (تشفير المبادلات، حفظ آمن لبيانات الدخول، وصول مقيد) لحماية معطياتك من الضياع أو الوصول غير المرخص أو الإفشاء. وفي حال حدوث انتهاك للمعطيات من شأنه المساس بحقوقك، نُبلغ السلطة المختصة والأشخاص المعنيين وفق الشروط المنصوص عليها قانونًا."
   ],
   [
    "12. ملفات تعريف الارتباط وأدوات التتبع",
    "قد يستعمل تطبيق وموقع CarAudit365 ملفات تعريف الارتباط وأدوات تتبع. ويُشرح عملها في سياسة ملفات تعريف الارتباط الخاصة بنا."
   ],
   [
    "13. القاصرون",
    "CarAudit365 موجه للأشخاص البالغين 18 سنة فما فوق. لا نجمع عن قصد أي معطيات تخص القاصرين."
   ],
   [
    "14. حقوقك",
    "وفقًا للقانون رقم 18-07، لك الحق في الإعلام والولوج والتصحيح والاعتراض وحذف معطياتك. يمكنك ممارسة هذه الحقوق بالكتابة إلى dpo@caraudit365.com، مع توضيح طلبك وإرفاق ما يسمح بالتعرف عليك. نرد في الآجال القانونية.\nكما يمكنك إخطار السلطة الوطنية لحماية المعطيات ذات الطابع الشخصي (ANPDP)."
   ],
   [
    "15. التعديلات",
    "يمكننا تعديل هذه السياسة لمواكبة تطور التطبيق أو القانون. النسخة السارية متاحة دائمًا في التطبيق مع تاريخ تحديثها. وسيتم إعلامك بأي تغيير مهم."
   ],
   [
    "16. الدخول حيز التنفيذ",
    "تدخل هذه السياسة حيز التنفيذ من تاريخ نشرها في التطبيق."
   ]
  ]
 },
 "privacy_en": {
  "title": "Privacy Policy",
  "updated": "Last updated: 12 December 2026",
  "notice": "This is a translation provided for convenience. In case of any discrepancy, the French version prevails.",
  "sections": [
   [
    "Preamble",
    "CarAudit365 attaches great importance to protecting its users' privacy. This policy is established in accordance with Law No. 18-07 of 10 June 2018 on the protection of natural persons in the processing of personal data, and with the other applicable Algerian texts."
   ],
   [
    "1. Definitions",
    "“Personal data”: any information relating to an identified or identifiable natural person.\n“User”: any person who downloads, installs or uses the CarAudit365 application.\n“Report”: a vehicle history document produced from its vehicle identification number (VIN).\n“CarAudit365”, “we”: the company publishing the application, identified below."
   ],
   [
    "2. Purpose of this policy",
    "This policy explains what data we collect, why, on what legal basis, with whom it is shared, how long it is kept and how you can exercise your rights."
   ],
   [
    "3. Data controller",
    "SARL ELEGANCE EVENTS (startup)\nRegistered office: Lot El Hayet N°311, Constantine, Algeria\nTrade register: 24B0074622-00/25\nNIF: 002425007462253\nNIS: 002425010025170\nEmail: support@caraudit365.com | dpo@caraudit365.com\nCustomer service: +213 794 57 87 27"
   ],
   [
    "4. Data protection officer",
    "For any question about your personal data, you can contact our data protection officer (DPO) at dpo@caraudit365.com."
   ],
   [
    "5. Data collected",
    "• Account data: email address or phone number, password (stored in encrypted form).\n• Search data: VINs and registration numbers entered or scanned, reports purchased.\n• Photos taken with the camera to read the VIN: the analysis is done on the phone and the photo is not sent to our servers.\n• Payment data: amount, chosen offer, transaction ID and status. CIB or Edahabia card details are entered directly with Chargily Pay; CarAudit365 never has access to them.\n• GPS location: only when you open a reporting screen (theft, accident, wanted vehicle, fall) and after your permission.\n• Accelerometer data: analysed on the phone for fall detection, never recorded or transmitted.\n• Messages sent to customer service.\n• Technical data: device model, Android and app version, language, error logs."
   ],
   [
    "6. Purposes",
    "Your data is used to:\n• create and manage your account;\n• produce and provide vehicle reports;\n• process your payments and issue your invoices;\n• prepare the reports you decide to send to the authorities or to your relatives;\n• answer your requests;\n• prevent fraud and secure the service;\n• comply with our legal, accounting and tax obligations;\n• improve the application (anonymous statistics)."
   ],
   [
    "7. Legal bases",
    "• Performance of the contract between us (account, reports, payments).\n• Compliance with a legal obligation (invoicing, requests from the authorities).\n• Our legitimate interest (security, fraud prevention, service improvement).\n• Your consent (GPS location, notifications), which you can withdraw at any time in the phone or app settings."
   ],
   [
    "8. Recipients of the data",
    "• Authorised CarAudit365 staff, within the limits of their duties.\n• Chargily Pay, for payment processing.\n• Vehicle data providers (international VIN decoding, mileage, theft and recall databases): only the VIN is sent to them, never your identity.\n• Our technical service providers (hosting, maintenance), bound by confidentiality.\n• Administrative and judicial authorities, upon legal request.\nA report (SMS or share) is only sent to the recipients you choose yourself. CarAudit365 does not send any data to the Police or the Gendarmerie without your action."
   ],
   [
    "9. Transfers outside Algeria",
    "Some vehicle data providers are located abroad. The VIN, which cannot identify you on its own, may therefore be sent to them. No transfer of your identity data outside Algeria is made without the safeguards and authorisations provided for by Law No. 18-07."
   ],
   [
    "10. Retention periods",
    "• Account: for as long as you use it, then deleted within 3 years after the last activity.\n• Purchased reports: stored on your phone until you uninstall the application.\n• Invoices and accounting data: 10 years, as required by law.\n• Messages to customer service: 3 years.\n• GPS location: not kept by CarAudit365; it stays in the message you send.\n• Fraud prevention data: 5 years maximum."
   ],
   [
    "11. Security",
    "We implement appropriate technical and organisational measures (encrypted exchanges, secure storage of credentials, restricted access) to protect your data against loss, unauthorised access or disclosure. In the event of a data breach likely to affect your rights, we will inform the competent authority and the persons concerned under the conditions laid down by law."
   ],
   [
    "12. Cookies and trackers",
    "The CarAudit365 application and website may use cookies and trackers. How they work is explained in our Cookie Policy."
   ],
   [
    "13. Minors",
    "CarAudit365 is intended for people aged 18 and over. We do not knowingly collect data about minors."
   ],
   [
    "14. Your rights",
    "Under Law No. 18-07, you have the right to information, access, rectification, objection and deletion of your data. You can exercise these rights by writing to dpo@caraudit365.com, stating your request and attaching any information that allows us to identify you. We reply within the legal time limits.\nYou may also refer the matter to the National Authority for the Protection of Personal Data (ANPDP)."
   ],
   [
    "15. Changes",
    "We may change this policy to reflect changes in the application or the law. The current version is always available in the application, with its update date. You will be informed of any significant change."
   ],
   [
    "16. Entry into force",
    "This policy enters into force on the date of its publication in the application."
   ]
  ]
 },
 "privacy_zh": {
  "title": "隐私政策",
  "updated": "最后更新：2026年12月12日",
  "notice": "本译文仅为方便阅读而提供。如有任何差异，以法文版本为准。",
  "sections": [
   [
    "序言",
    "CarAudit365 高度重视保护用户的隐私。本政策依据2018年6月10日关于在个人数据处理中保护自然人的第18-07号法律及其他适用的阿尔及利亚法规制定。"
   ],
   [
    "1. 定义",
    "“个人数据”：与已识别或可识别的自然人有关的任何信息。\n“用户”：下载、安装或使用 CarAudit365 应用程序的任何人。\n“报告”：根据车辆识别号（VIN）生成的车辆历史文件。\n“CarAudit365”、“我们”：下文所列的应用程序发布公司。"
   ],
   [
    "2. 本政策的目的",
    "本政策说明我们收集哪些数据、收集原因、法律依据、与谁共享、保存多长时间，以及您如何行使您的权利。"
   ],
   [
    "3. 数据控制者",
    "SARL ELEGANCE EVENTS（初创企业）\n注册地址：Lot El Hayet N°311, Constantine, Algérie（阿尔及利亚君士坦丁）\n商业登记号：24B0074622-00/25\n税号（NIF）：002425007462253\n统计号（NIS）：002425010025170\n电子邮箱：support@caraudit365.com | dpo@caraudit365.com\n客服电话：+213 794 57 87 27"
   ],
   [
    "4. 数据保护官",
    "如对您的个人数据有任何疑问，请通过 dpo@caraudit365.com 联系我们的数据保护官（DPO）。"
   ],
   [
    "5. 收集的数据",
    "• 账户数据：电子邮箱或电话号码、密码（以加密形式存储）。\n• 搜索数据：输入或扫描的 VIN 和车牌号、已购买的报告。\n• 用相机拍摄以读取 VIN 的照片：分析在手机上完成，照片不会发送到我们的服务器。\n• 支付数据：金额、所选套餐、交易编号和状态。CIB 或 Edahabia 银行卡信息直接在 Chargily Pay 输入，CarAudit365 从不接触这些信息。\n• GPS 位置：仅在您打开报警页面（被盗、事故、通缉车辆、跌倒）并获得您的授权后。\n• 加速度计数据：在手机上分析用于跌倒检测，从不记录或传输。\n• 发送给客服的消息。\n• 技术数据：设备型号、Android 和应用版本、语言、错误日志。"
   ],
   [
    "6. 目的",
    "您的数据用于：\n• 创建和管理您的账户；\n• 生成并向您提供车辆报告；\n• 处理您的付款并开具发票；\n• 准备您决定发送给当局或亲属的报警信息；\n• 回复您的请求；\n• 防范欺诈并保障服务安全；\n• 履行我们的法律、会计和税务义务；\n• 改进应用程序（匿名统计）。"
   ],
   [
    "7. 处理依据",
    "• 履行我们之间的合同（账户、报告、付款）。\n• 遵守法律义务（开票、当局的要求）。\n• 我们的合法利益（安全、反欺诈、改进服务）。\n• 您的同意（GPS 位置、通知），您可随时在手机或应用设置中撤回。"
   ],
   [
    "8. 数据接收方",
    "• CarAudit365 的授权人员，仅限其职责范围内。\n• Chargily Pay，用于处理付款。\n• 车辆数据提供商（国际 VIN 解码、里程、被盗和召回数据库）：只向其发送 VIN，从不发送您的身份信息。\n• 负有保密义务的技术服务商（托管、维护）。\n• 依法提出要求的行政和司法机关。\n报警信息（短信或分享）只发送给您自己选择的接收人。未经您操作，CarAudit365 不会向警察或宪兵发送任何数据。"
   ],
   [
    "9. 向阿尔及利亚境外传输",
    "部分车辆数据提供商位于境外，因此 VIN（其本身无法识别您的身份）可能会被发送给它们。未经第18-07号法律规定的保障和授权，您的身份数据不会被传输到阿尔及利亚境外。"
   ],
   [
    "10. 保存期限",
    "• 账户：在使用期间保存，最后一次活动后3年内删除。\n• 已购报告：保存在您的手机上，直到您卸载应用。\n• 发票和会计数据：依法保存10年。\n• 客服消息：3年。\n• GPS 位置：CarAudit365 不保存，仅保留在您发送的消息中。\n• 反欺诈数据：最长5年。"
   ],
   [
    "11. 安全",
    "我们采取适当的技术和组织措施（加密传输、安全存储登录凭据、限制访问），保护您的数据免遭丢失、未经授权的访问或泄露。如发生可能损害您权利的数据泄露，我们将依照法律规定通知主管机关和相关人员。"
   ],
   [
    "12. Cookie 和跟踪技术",
    "CarAudit365 应用和网站可能使用 Cookie 和跟踪技术，其运作方式详见我们的 Cookie 政策。"
   ],
   [
    "13. 未成年人",
    "CarAudit365 面向18岁及以上人士。我们不会有意收集未成年人的数据。"
   ],
   [
    "14. 您的权利",
    "根据第18-07号法律，您享有知情、访问、更正、反对和删除您数据的权利。您可写信至 dpo@caraudit365.com 行使这些权利，请说明您的请求并附上可识别您身份的信息。我们将在法定期限内答复。\n您也可以向国家个人数据保护局（ANPDP）提出申诉。"
   ],
   [
    "15. 修改",
    "我们可能根据应用或法律的变化修改本政策。现行版本及其更新日期始终可在应用中查阅。如有重大变更，我们会通知您。"
   ],
   [
    "16. 生效",
    "本政策自在应用中发布之日起生效。"
   ]
  ]
 },
 "terms_fr": {
  "title": "Conditions générales d'utilisation",
  "updated": "Dernière mise à jour : 12 décembre 2026",
  "notice": "",
  "sections": [
   [
    "Éditeur",
    "SARL ELEGANCE EVENTS (startup)\nSiège social : Lot El Hayet N°311, Constantine, Algérie\nRegistre de commerce : 24B0074622-00/25\nNIF : 002425007462253\nNIS : 002425010025170\nAdresse électronique : support@caraudit365.com | dpo@caraudit365.com\nService client : +213 794 57 87 27"
   ],
   [
    "1. Objet",
    "Les présentes conditions générales d'utilisation et de vente (« CGU ») encadrent l'accès à l'application CarAudit365 et l'achat de rapports d'historique de véhicules. En créant un compte ou en utilisant l'application, vous acceptez les CGU sans réserve."
   ],
   [
    "2. Description du service",
    "CarAudit365 permet de rechercher un véhicule par son numéro VIN (saisi ou scanné) ou, pour certains pays, par son immatriculation, et d'obtenir :\n• un aperçu gratuit (marque, modèle, année, caractéristiques) ;\n• un rapport complet payant : photos, relevés kilométriques, dommages, vérification de vol, rappels constructeur, chronologie et spécifications, téléchargeable en PDF.\nL'application propose aussi des outils de sécurité : signalement d'un incident et détection de chute."
   ],
   [
    "3. Conditions d'accès et compte",
    "Le service est réservé aux personnes âgées de 18 ans et plus. Vous vous engagez à fournir des informations exactes et à garder vos identifiants confidentiels. Toute activité réalisée depuis votre compte est réputée effectuée par vous. Vous pouvez demander la fermeture de votre compte à tout moment à support@caraudit365.com."
   ],
   [
    "4. Offres, prix et paiement",
    "Les rapports sont vendus à l'unité ou par lot, aux prix affichés dans l'application en dinars algériens (DA), toutes taxes comprises. Le paiement s'effectue en ligne par carte CIB ou Edahabia via Chargily Pay. Les crédits sont ajoutés à votre compte dès la confirmation du paiement par Chargily Pay. Chaque rapport débloqué consomme un crédit ; un rapport déjà débloqué peut être consulté à nouveau sans frais. Les crédits sont valables 6 mois à compter de l'achat. CarAudit365 n'est pas responsable des paiements effectués avec une carte utilisée frauduleusement."
   ],
   [
    "5. Absence de remboursement",
    "Le rapport étant un contenu numérique fourni immédiatement après le paiement, vous reconnaissez qu'il est exécuté dès son déblocage. Les crédits achetés, utilisés ou non, ne sont ni remboursables ni échangeables contre de l'argent. En cas de double débit ou d'erreur technique imputable au service, contactez le service client : la situation sera régularisée."
   ],
   [
    "6. Nature et fiabilité des informations",
    "Les rapports rassemblent des données issues de bases de données tierces, algériennes et internationales. CarAudit365 n'en est pas l'auteur et ne peut garantir qu'elles sont exhaustives, exactes ou à jour : l'absence d'un événement dans un rapport ne prouve pas qu'il n'a pas eu lieu. Le rapport est une aide à la décision et ne remplace ni l'inspection du véhicule par un professionnel, ni le contrôle technique, ni la vérification des documents officiels. CarAudit365 est tenu à une obligation de moyens."
   ],
   [
    "7. Signalements et outils de sécurité",
    "Les fonctions « Signaler un incident », « Alerter les autorités » et « Détection de chute » préparent un appel ou un message ; elles n'envoient rien automatiquement et ne remplacent pas les services d'urgence. CarAudit365 n'est pas relié directement à la Police, à la Gendarmerie ni à la Protection civile. Vous vous engagez à ne pas effectuer de faux signalements : un signalement abusif peut engager votre responsabilité pénale. Face à un véhicule signalé volé, ne prenez aucun risque et laissez agir les autorités."
   ],
   [
    "8. Utilisations interdites",
    "Il est interdit :\n• d'utiliser le service à des fins illicites, frauduleuses ou de harcèlement ;\n• de chercher à identifier le propriétaire d'un véhicule ;\n• d'extraire, copier ou revendre les rapports ou les données de l'application de manière automatisée ou à grande échelle ;\n• de perturber le fonctionnement de l'application ou de contourner ses mesures de sécurité."
   ],
   [
    "9. Sanctions",
    "En cas de manquement aux CGU, CarAudit365 peut suspendre ou fermer le compte concerné, sans préjudice de toute action en justice."
   ],
   [
    "10. Propriété intellectuelle",
    "La marque CarAudit365, son logo, l'application, ses textes, graphismes, bases de données et rapports sont protégés. Toute reproduction ou utilisation sans autorisation écrite est interdite. Les rapports sont destinés à votre usage personnel ; vous pouvez les partager avec l'acheteur ou le vendeur du véhicule concerné. Les logos des marques automobiles appartiennent à leurs propriétaires respectifs et sont affichés à titre d'identification."
   ],
   [
    "11. Responsabilité",
    "CarAudit365 ne saurait être tenu responsable des dommages indirects, des décisions d'achat ou de vente prises sur la base d'un rapport, des interruptions du service dues à la maintenance, à un fournisseur tiers, au réseau ou à un cas de force majeure."
   ],
   [
    "12. Données personnelles",
    "Le traitement de vos données est décrit dans notre Politique de confidentialité, établie conformément à la loi n° 18-07."
   ],
   [
    "13. Liens et services tiers",
    "L'application peut renvoyer vers des services tiers (Chargily Pay, cartes, applications de messagerie). Leur utilisation est soumise à leurs propres conditions."
   ],
   [
    "14. Réclamations",
    "Toute réclamation peut être adressée à support@caraudit365.com ou au +213 794 57 87 27. Les contestations de facturation doivent être formulées dans un délai de 30 jours après le paiement."
   ],
   [
    "15. Modification des CGU",
    "CarAudit365 peut modifier les présentes CGU. La version applicable est celle en vigueur à la date de votre achat ou de votre utilisation."
   ],
   [
    "16. Droit applicable et litiges",
    "Les présentes CGU sont soumises au droit algérien. En cas de litige, une solution amiable sera recherchée en priorité ; à défaut, le litige sera porté devant la juridiction territorialement compétente de Constantine."
   ]
  ]
 },
 "terms_ar": {
  "title": "الشروط العامة للاستخدام",
  "updated": "آخر تحديث: 12 ديسمبر 2026",
  "notice": "هذه ترجمة مقدمة للتسهيل. في حال وجود أي اختلاف، تعتمد النسخة الفرنسية.",
  "sections": [
   [
    "الناشر",
    "SARL ELEGANCE EVENTS (مؤسسة ناشئة)\nالمقر الاجتماعي: Lot El Hayet N°311، قسنطينة، الجزائر\nالسجل التجاري: 24B0074622-00/25\nرقم التعريف الجبائي: 002425007462253\nرقم التعريف الإحصائي: 002425010025170\nالبريد الإلكتروني: support@caraudit365.com | dpo@caraudit365.com\nخدمة الزبائن: ⁦+213 794 57 87 27⁩"
   ],
   [
    "1. الموضوع",
    "تنظم هذه الشروط العامة للاستخدام والبيع («الشروط») الولوج إلى تطبيق CarAudit365 وشراء تقارير تاريخ المركبات. بإنشائك حسابًا أو باستعمالك التطبيق، فإنك تقبل الشروط دون تحفظ."
   ],
   [
    "2. وصف الخدمة",
    "يتيح CarAudit365 البحث عن مركبة برقم VIN (مُدخل أو ممسوح) أو برقم تسجيلها بالنسبة لبعض البلدان، والحصول على:\n• لمحة مجانية (العلامة، الطراز، السنة، المواصفات)؛\n• تقرير كامل مدفوع: صور، قراءات العداد، الأضرار، التحقق من السرقة، استدعاءات المصنع، التسلسل الزمني والمواصفات، قابل للتنزيل بصيغة PDF.\nكما يقدم التطبيق أدوات للسلامة: التبليغ عن حادث وكشف السقوط."
   ],
   [
    "3. شروط الولوج والحساب",
    "الخدمة مخصصة للأشخاص البالغين 18 سنة فما فوق. تلتزم بتقديم معلومات صحيحة وبالحفاظ على سرية بيانات دخولك. يُعتبر كل نشاط يتم من حسابك صادرًا عنك. يمكنك طلب إغلاق حسابك في أي وقت عبر support@caraudit365.com."
   ],
   [
    "4. العروض والأسعار والدفع",
    "تُباع التقارير بالوحدة أو في حزم، بالأسعار المعروضة في التطبيق بالدينار الجزائري (دج)، شاملة جميع الرسوم. يتم الدفع عبر الإنترنت ببطاقة CIB أو الذهبية عن طريق Chargily Pay. تُضاف الأرصدة إلى حسابك فور تأكيد Chargily Pay للدفع. كل تقرير يُفتح يستهلك رصيدًا واحدًا، ويمكن الاطلاع مجددًا على تقرير مفتوح دون مقابل. الأرصدة صالحة لمدة 6 أشهر من تاريخ الشراء. لا تتحمل CarAudit365 مسؤولية المدفوعات التي تتم ببطاقة مستعملة بطريقة احتيالية."
   ],
   [
    "5. عدم الاسترداد",
    "بما أن التقرير محتوى رقمي يُقدَّم فور الدفع، فإنك تقر بأنه يُنفَّذ بمجرد فتحه. الأرصدة المشتراة، سواء استُعملت أم لا، غير قابلة للاسترداد ولا للاستبدال نقدًا. في حال الخصم المزدوج أو خطأ تقني يُنسب إلى الخدمة، اتصل بخدمة الزبائن وستتم تسوية الوضعية."
   ],
   [
    "6. طبيعة المعلومات وموثوقيتها",
    "تجمع التقارير معطيات صادرة عن قواعد بيانات جزائرية ودولية تابعة لأطراف أخرى. CarAudit365 ليست مصدرها ولا يمكنها ضمان أنها شاملة أو دقيقة أو محينة: غياب حدث ما في التقرير لا يثبت أنه لم يقع. التقرير أداة مساعدة على اتخاذ القرار ولا يعوض فحص المركبة من طرف مختص، ولا المراقبة التقنية، ولا التحقق من الوثائق الرسمية. تلتزم CarAudit365 ببذل عناية."
   ],
   [
    "7. التبليغات وأدوات السلامة",
    "تقوم وظائف «التبليغ عن حادث» و«تنبيه السلطات» و«كشف السقوط» بتحضير مكالمة أو رسالة، ولا ترسل شيئًا تلقائيًا ولا تعوض مصالح الطوارئ. CarAudit365 غير مرتبطة مباشرة بالشرطة أو الدرك أو الحماية المدنية. تلتزم بعدم القيام بتبليغات كاذبة، فالتبليغ التعسفي قد يرتب مسؤوليتك الجزائية. أمام مركبة مُبلّغ عن سرقتها، لا تخاطر ودع السلطات تتصرف."
   ],
   [
    "8. الاستعمالات الممنوعة",
    "يُمنع:\n• استعمال الخدمة لأغراض غير مشروعة أو احتيالية أو للمضايقة؛\n• محاولة تحديد هوية مالك مركبة؛\n• استخراج التقارير أو معطيات التطبيق أو نسخها أو إعادة بيعها بطريقة آلية أو على نطاق واسع؛\n• عرقلة عمل التطبيق أو التحايل على تدابيره الأمنية."
   ],
   [
    "9. العقوبات",
    "في حال الإخلال بالشروط، يمكن لـ CarAudit365 تعليق الحساب المعني أو إغلاقه، دون المساس بأي متابعة قضائية."
   ],
   [
    "10. الملكية الفكرية",
    "علامة CarAudit365 وشعارها والتطبيق ونصوصه ورسوماته وقواعد بياناته وتقاريره محمية. يُمنع أي نسخ أو استعمال دون إذن كتابي. التقارير موجهة لاستعمالك الشخصي، ويمكنك مشاركتها مع مشتري أو بائع المركبة المعنية. شعارات علامات السيارات ملك لأصحابها وتُعرض لغرض التعريف."
   ],
   [
    "11. المسؤولية",
    "لا يمكن تحميل CarAudit365 مسؤولية الأضرار غير المباشرة، أو قرارات الشراء أو البيع المتخذة بناءً على تقرير، أو انقطاعات الخدمة الناتجة عن الصيانة أو عن مزود خارجي أو عن الشبكة أو عن قوة قاهرة."
   ],
   [
    "12. المعطيات الشخصية",
    "تُوصف معالجة معطياتك في سياسة الخصوصية الخاصة بنا، المعدة وفقًا للقانون رقم 18-07."
   ],
   [
    "13. الروابط والخدمات الخارجية",
    "قد يحيل التطبيق إلى خدمات خارجية (Chargily Pay، الخرائط، تطبيقات المراسلة). ويخضع استعمالها لشروطها الخاصة."
   ],
   [
    "14. الشكاوى",
    "يمكن توجيه أي شكوى إلى support@caraudit365.com أو إلى الرقم ⁦+213 794 57 87 27⁩. يجب تقديم الاعتراضات على الفوترة في أجل 30 يومًا بعد الدفع."
   ],
   [
    "15. تعديل الشروط",
    "يمكن لـ CarAudit365 تعديل هذه الشروط. النسخة المطبقة هي السارية في تاريخ شرائك أو استعمالك."
   ],
   [
    "16. القانون المطبق والنزاعات",
    "تخضع هذه الشروط للقانون الجزائري. في حال نزاع، يُبحث أولًا عن حل ودي، وإلا يُرفع النزاع أمام الجهة القضائية المختصة إقليميًا بقسنطينة."
   ]
  ]
 },
 "terms_en": {
  "title": "Terms of Use",
  "updated": "Last updated: 12 December 2026",
  "notice": "This is a translation provided for convenience. In case of any discrepancy, the French version prevails.",
  "sections": [
   [
    "Publisher",
    "SARL ELEGANCE EVENTS (startup)\nRegistered office: Lot El Hayet N°311, Constantine, Algeria\nTrade register: 24B0074622-00/25\nNIF: 002425007462253\nNIS: 002425010025170\nEmail: support@caraudit365.com | dpo@caraudit365.com\nCustomer service: +213 794 57 87 27"
   ],
   [
    "1. Purpose",
    "These general terms of use and sale (the “Terms”) govern access to the CarAudit365 application and the purchase of vehicle history reports. By creating an account or using the application, you accept the Terms without reservation."
   ],
   [
    "2. Description of the service",
    "CarAudit365 lets you search for a vehicle by its VIN (entered or scanned) or, for some countries, by its registration number, and obtain:\n• a free overview (make, model, year, specifications);\n• a full paid report: photos, mileage records, damage, theft check, manufacturer recalls, timeline and specifications, downloadable as a PDF.\nThe application also offers safety tools: incident reporting and fall detection."
   ],
   [
    "3. Access conditions and account",
    "The service is reserved for people aged 18 and over. You agree to provide accurate information and to keep your login details confidential. Any activity carried out from your account is deemed to have been carried out by you. You can ask for your account to be closed at any time at support@caraudit365.com."
   ],
   [
    "4. Offers, prices and payment",
    "Reports are sold individually or in packs, at the prices shown in the application in Algerian dinars (DA), all taxes included. Payment is made online by CIB or Edahabia card via Chargily Pay. Credits are added to your account as soon as Chargily Pay confirms the payment. Each unlocked report uses one credit; a report already unlocked can be viewed again free of charge. Credits are valid for 6 months from purchase. CarAudit365 is not responsible for payments made with a fraudulently used card."
   ],
   [
    "5. No refunds",
    "As the report is digital content supplied immediately after payment, you acknowledge that it is performed as soon as it is unlocked. Purchased credits, used or not, are neither refundable nor exchangeable for money. In the event of a double charge or a technical error attributable to the service, contact customer service and the situation will be corrected."
   ],
   [
    "6. Nature and reliability of the information",
    "Reports gather data from third-party Algerian and international databases. CarAudit365 is not their author and cannot guarantee that they are complete, accurate or up to date: the absence of an event in a report does not prove that it did not happen. The report is a decision aid and does not replace an inspection of the vehicle by a professional, the roadworthiness test or the checking of official documents. CarAudit365 is bound by an obligation of means."
   ],
   [
    "7. Reporting and safety tools",
    "The “Report an incident”, “Alert the authorities” and “Fall detection” features prepare a call or a message; they send nothing automatically and do not replace the emergency services. CarAudit365 is not directly connected to the Police, the Gendarmerie or Civil Protection. You agree not to make false reports: an abusive report may give rise to criminal liability. If you come across a vehicle reported stolen, take no risks and let the authorities act."
   ],
   [
    "8. Prohibited uses",
    "It is prohibited:\n• to use the service for unlawful, fraudulent or harassment purposes;\n• to try to identify the owner of a vehicle;\n• to extract, copy or resell the reports or the application's data in an automated way or on a large scale;\n• to disrupt the operation of the application or circumvent its security measures."
   ],
   [
    "9. Sanctions",
    "In the event of a breach of the Terms, CarAudit365 may suspend or close the account concerned, without prejudice to any legal action."
   ],
   [
    "10. Intellectual property",
    "The CarAudit365 brand, its logo, the application, its texts, graphics, databases and reports are protected. Any reproduction or use without written permission is prohibited. Reports are for your personal use; you may share them with the buyer or seller of the vehicle concerned. Car brand logos belong to their respective owners and are displayed for identification purposes."
   ],
   [
    "11. Liability",
    "CarAudit365 cannot be held liable for indirect damage, for purchase or sale decisions made on the basis of a report, or for service interruptions due to maintenance, a third-party provider, the network or force majeure."
   ],
   [
    "12. Personal data",
    "The processing of your data is described in our Privacy Policy, established in accordance with Law No. 18-07."
   ],
   [
    "13. Third-party links and services",
    "The application may link to third-party services (Chargily Pay, maps, messaging apps). Their use is subject to their own terms."
   ],
   [
    "14. Complaints",
    "Any complaint may be sent to support@caraudit365.com or to +213 794 57 87 27. Billing disputes must be raised within 30 days of payment."
   ],
   [
    "15. Changes to the Terms",
    "CarAudit365 may change these Terms. The applicable version is the one in force on the date of your purchase or use."
   ],
   [
    "16. Governing law and disputes",
    "These Terms are governed by Algerian law. In the event of a dispute, an amicable solution will be sought first; failing that, the dispute will be brought before the territorially competent court of Constantine."
   ]
  ]
 },
 "terms_zh": {
  "title": "使用条款",
  "updated": "最后更新：2026年12月12日",
  "notice": "本译文仅为方便阅读而提供。如有任何差异，以法文版本为准。",
  "sections": [
   [
    "发布者",
    "SARL ELEGANCE EVENTS（初创企业）\n注册地址：Lot El Hayet N°311, Constantine, Algérie（阿尔及利亚君士坦丁）\n商业登记号：24B0074622-00/25\n税号（NIF）：002425007462253\n统计号（NIS）：002425010025170\n电子邮箱：support@caraudit365.com | dpo@caraudit365.com\n客服电话：+213 794 57 87 27"
   ],
   [
    "1. 目的",
    "本使用和销售通用条款（“条款”）规范对 CarAudit365 应用的访问以及车辆历史报告的购买。创建账户或使用本应用即表示您无保留地接受本条款。"
   ],
   [
    "2. 服务说明",
    "CarAudit365 允许您通过 VIN（输入或扫描）或在部分国家通过车牌号查询车辆，并获得：\n• 免费概览（品牌、型号、年份、参数）；\n• 付费完整报告：照片、里程记录、损伤、被盗核查、厂家召回、时间线和规格，可下载为 PDF。\n本应用还提供安全工具：事件报警和跌倒检测。"
   ],
   [
    "3. 访问条件和账户",
    "本服务仅限18岁及以上人士使用。您承诺提供准确信息并对登录凭据保密。通过您账户进行的任何活动均视为您本人所为。您可随时发送邮件至 support@caraudit365.com 申请注销账户。"
   ],
   [
    "4. 套餐、价格和支付",
    "报告按单份或套餐出售，价格以阿尔及利亚第纳尔（DA）在应用中标示，含所有税费。通过 Chargily Pay 使用 CIB 或 Edahabia 卡在线支付。Chargily Pay 确认付款后，点数立即添加到您的账户。每解锁一份报告消耗一个点数；已解锁的报告可免费再次查看。点数自购买之日起6个月内有效。对于使用被盗用银行卡进行的付款，CarAudit365 不承担责任。"
   ],
   [
    "5. 不予退款",
    "报告属于付款后立即提供的数字内容，您确认其在解锁时即已履行。已购买的点数无论是否使用，均不可退款，也不可兑换现金。如因本服务原因发生重复扣款或技术错误，请联系客服，我们将予以纠正。"
   ],
   [
    "6. 信息的性质和可靠性",
    "报告汇集了来自阿尔及利亚和国际第三方数据库的数据。CarAudit365 并非数据的作者，无法保证其完整、准确或最新：报告中未出现某事件并不能证明该事件未曾发生。报告仅为决策辅助，不能替代专业人员对车辆的检查、车辆技术检验或官方文件核实。CarAudit365 承担的是尽力义务。"
   ],
   [
    "7. 报警和安全工具",
    "“报告事件”、“通知当局”和“跌倒检测”功能只会准备通话或消息，不会自动发送任何内容，也不能替代紧急服务。CarAudit365 与警察、宪兵或民防部门没有直接连接。您承诺不进行虚假报警：滥用报警可能导致您承担刑事责任。遇到被报失窃的车辆时，请勿冒险，交由当局处理。"
   ],
   [
    "8. 禁止的用途",
    "禁止：\n• 将本服务用于非法、欺诈或骚扰目的；\n• 试图识别车辆车主的身份；\n• 以自动化方式或大规模提取、复制或转售报告或应用数据；\n• 干扰应用运行或规避其安全措施。"
   ],
   [
    "9. 处罚",
    "如违反本条款，CarAudit365 可暂停或关闭相关账户，且不影响任何法律诉讼。"
   ],
   [
    "10. 知识产权",
    "CarAudit365 商标、标志、应用及其文本、图形、数据库和报告均受保护。未经书面许可，禁止任何复制或使用。报告仅供您个人使用；您可以与相关车辆的买方或卖方分享。汽车品牌标志归各自所有者所有，仅用于识别目的。"
   ],
   [
    "11. 责任",
    "对于间接损失、基于报告作出的买卖决定，或因维护、第三方供应商、网络或不可抗力导致的服务中断，CarAudit365 概不负责。"
   ],
   [
    "12. 个人数据",
    "您的数据处理方式载于我们依据第18-07号法律制定的隐私政策中。"
   ],
   [
    "13. 第三方链接和服务",
    "本应用可能链接到第三方服务（Chargily Pay、地图、通讯应用），其使用受各自条款约束。"
   ],
   [
    "14. 投诉",
    "任何投诉可发送至 support@caraudit365.com 或拨打 +213 794 57 87 27。账单异议须在付款后30天内提出。"
   ],
   [
    "15. 条款的修改",
    "CarAudit365 可修改本条款。适用版本为您购买或使用之日有效的版本。"
   ],
   [
    "16. 适用法律和争议",
    "本条款受阿尔及利亚法律管辖。如发生争议，将首先寻求友好解决；否则，争议将提交君士坦丁有地域管辖权的法院审理。"
   ]
  ]
 },
 "cookies_fr": {
  "title": "Politique de cookies",
  "updated": "Dernière mise à jour : 12 décembre 2026",
  "notice": "",
  "sections": [
   [
    "Introduction",
    "Cette politique explique comment CarAudit365 utilise les cookies et technologies similaires sur son site et dans son application. Elle complète notre Politique de confidentialité."
   ],
   [
    "1. Qu'est-ce qu'un cookie ?",
    "Un cookie est un petit fichier enregistré sur votre appareil lorsque vous consultez un site ou utilisez une application. Dans l'application, des équivalents (stockage local, identifiants techniques) jouent le même rôle : retenir vos choix et assurer le bon fonctionnement du service."
   ],
   [
    "2. Cookies et traceurs que nous utilisons",
    "• Strictement nécessaires : connexion à votre compte, sécurité, paiement. Ils ne peuvent pas être désactivés et ne nécessitent pas de consentement.\n• Fonctionnels : mémorisation de la langue, du thème (clair ou sombre), de vos crédits et rapports sur votre téléphone, du réglage de la détection de chute.\n• Mesure d'audience : statistiques anonymes d'utilisation pour améliorer le service, uniquement avec votre accord.\nCarAudit365 n'utilise pas de cookies publicitaires."
   ],
   [
    "3. Cookies de tiers",
    "Lors du paiement, la page sécurisée de Chargily Pay peut déposer ses propres cookies, régis par la politique de Chargily. Il en va de même pour les services tiers que vous ouvrez depuis l'application (cartes, messageries)."
   ],
   [
    "4. Durée de conservation",
    "Les cookies de session sont supprimés à la fermeture. Les autres sont conservés au maximum 13 mois. Les réglages enregistrés sur votre téléphone sont supprimés à la désinstallation de l'application."
   ],
   [
    "5. Gérer vos choix",
    "Sur le site, vous pouvez accepter, refuser ou paramétrer les cookies non essentiels à tout moment, et les supprimer dans les réglages de votre navigateur. Dans l'application, vous pouvez effacer les données locales depuis les réglages Android (Applications > CarAudit365 > Stockage). Refuser certains cookies peut limiter certaines fonctions."
   ],
   [
    "6. Mises à jour",
    "Cette politique peut évoluer. La version en vigueur est toujours disponible dans l'application et sur notre site."
   ],
   [
    "Contact",
    "Pour toute question : dpo@caraudit365.com"
   ]
  ]
 },
 "cookies_ar": {
  "title": "سياسة ملفات تعريف الارتباط",
  "updated": "آخر تحديث: 12 ديسمبر 2026",
  "notice": "هذه ترجمة مقدمة للتسهيل. في حال وجود أي اختلاف، تعتمد النسخة الفرنسية.",
  "sections": [
   [
    "مقدمة",
    "توضح هذه السياسة كيف تستعمل CarAudit365 ملفات تعريف الارتباط (الكوكيز) والتقنيات المماثلة على موقعها وفي تطبيقها. وهي مكملة لسياسة الخصوصية الخاصة بنا."
   ],
   [
    "1. ما هو ملف تعريف الارتباط؟",
    "ملف تعريف الارتباط هو ملف صغير يُحفظ على جهازك عند زيارة موقع أو استعمال تطبيق. في التطبيق، تؤدي وسائل مماثلة (التخزين المحلي، المعرّفات التقنية) الدور نفسه: تذكر اختياراتك وضمان حسن سير الخدمة."
   ],
   [
    "2. ملفات تعريف الارتباط وأدوات التتبع التي نستعملها",
    "• الضرورية: تسجيل الدخول إلى حسابك، الأمن، الدفع. لا يمكن تعطيلها ولا تتطلب موافقة.\n• الوظيفية: تذكر اللغة، والمظهر (فاتح أو داكن)، وأرصدتك وتقاريرك على هاتفك، وإعداد كشف السقوط.\n• قياس الجمهور: إحصائيات استعمال مجهولة الهوية لتحسين الخدمة، بموافقتك فقط.\nلا تستعمل CarAudit365 ملفات تعريف ارتباط إشهارية."
   ],
   [
    "3. ملفات تعريف الارتباط الخاصة بأطراف أخرى",
    "أثناء الدفع، قد تضع صفحة Chargily Pay الآمنة ملفات تعريف الارتباط الخاصة بها، وتخضع لسياسة Chargily. وينطبق الأمر نفسه على الخدمات الخارجية التي تفتحها من التطبيق (الخرائط، المراسلة)."
   ],
   [
    "4. مدة الاحتفاظ",
    "تُحذف ملفات تعريف الارتباط الخاصة بالجلسة عند إغلاقها. ويُحتفظ بالأخرى لمدة أقصاها 13 شهرًا. تُحذف الإعدادات المحفوظة على هاتفك عند إلغاء تثبيت التطبيق."
   ],
   [
    "5. إدارة اختياراتك",
    "على الموقع، يمكنك قبول ملفات تعريف الارتباط غير الضرورية أو رفضها أو ضبطها في أي وقت، وحذفها من إعدادات متصفحك. في التطبيق، يمكنك مسح المعطيات المحلية من إعدادات أندرويد (التطبيقات > CarAudit365 > التخزين). قد يحدّ رفض بعض ملفات تعريف الارتباط من بعض الوظائف."
   ],
   [
    "6. التحديثات",
    "قد تتطور هذه السياسة. النسخة السارية متاحة دائمًا في التطبيق وعلى موقعنا."
   ],
   [
    "اتصل بنا",
    "لأي سؤال: dpo@caraudit365.com"
   ]
  ]
 },
 "cookies_en": {
  "title": "Cookie Policy",
  "updated": "Last updated: 12 December 2026",
  "notice": "This is a translation provided for convenience. In case of any discrepancy, the French version prevails.",
  "sections": [
   [
    "Introduction",
    "This policy explains how CarAudit365 uses cookies and similar technologies on its website and in its application. It supplements our Privacy Policy."
   ],
   [
    "1. What is a cookie?",
    "A cookie is a small file saved on your device when you visit a website or use an application. In the application, equivalents (local storage, technical identifiers) play the same role: remembering your choices and making sure the service works properly."
   ],
   [
    "2. Cookies and trackers we use",
    "• Strictly necessary: login to your account, security, payment. They cannot be disabled and do not require consent.\n• Functional: remembering the language, the theme (light or dark), your credits and reports on your phone, and the fall detection setting.\n• Audience measurement: anonymous usage statistics to improve the service, only with your consent.\nCarAudit365 does not use advertising cookies."
   ],
   [
    "3. Third-party cookies",
    "During payment, the secure Chargily Pay page may set its own cookies, governed by Chargily's policy. The same applies to third-party services you open from the application (maps, messaging)."
   ],
   [
    "4. Retention period",
    "Session cookies are deleted when you close the session. Others are kept for a maximum of 13 months. Settings saved on your phone are deleted when you uninstall the application."
   ],
   [
    "5. Managing your choices",
    "On the website, you can accept, refuse or configure non-essential cookies at any time, and delete them in your browser settings. In the application, you can clear local data from the Android settings (Apps > CarAudit365 > Storage). Refusing some cookies may limit certain features."
   ],
   [
    "6. Updates",
    "This policy may change. The current version is always available in the application and on our website."
   ],
   [
    "Contact",
    "For any question: dpo@caraudit365.com"
   ]
  ]
 },
 "cookies_zh": {
  "title": "Cookie 政策",
  "updated": "最后更新：2026年12月12日",
  "notice": "本译文仅为方便阅读而提供。如有任何差异，以法文版本为准。",
  "sections": [
   [
    "引言",
    "本政策说明 CarAudit365 如何在其网站和应用中使用 Cookie 及类似技术，是对我们隐私政策的补充。"
   ],
   [
    "1. 什么是 Cookie？",
    "Cookie 是您访问网站或使用应用时保存在设备上的小文件。在应用中，类似技术（本地存储、技术标识符）起相同作用：记住您的选择并确保服务正常运行。"
   ],
   [
    "2. 我们使用的 Cookie 和跟踪技术",
    "• 必要类：登录账户、安全、支付。无法停用，无需同意。\n• 功能类：在手机上记住语言、主题（浅色或深色）、您的点数和报告，以及跌倒检测设置。\n• 访问统计：用于改进服务的匿名使用统计，仅在您同意时使用。\nCarAudit365 不使用广告 Cookie。"
   ],
   [
    "3. 第三方 Cookie",
    "付款时，Chargily Pay 安全页面可能设置其自身的 Cookie，受 Chargily 政策约束。您从本应用打开的第三方服务（地图、通讯）同样如此。"
   ],
   [
    "4. 保存期限",
    "会话 Cookie 在会话结束时删除，其他 Cookie 最长保存13个月。保存在手机上的设置会在卸载应用时删除。"
   ],
   [
    "5. 管理您的选择",
    "在网站上，您可随时接受、拒绝或设置非必要 Cookie，并可在浏览器设置中删除它们。在应用中，您可在 Android 设置（应用 > CarAudit365 > 存储）中清除本地数据。拒绝部分 Cookie 可能会限制某些功能。"
   ],
   [
    "6. 更新",
    "本政策可能会更新。现行版本始终可在应用和我们的网站上查阅。"
   ],
   [
    "联系我们",
    "如有任何问题：dpo@caraudit365.com"
   ]
  ]
 }
};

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
