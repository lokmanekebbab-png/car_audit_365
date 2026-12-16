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

import {
  validThreadId, buildChatKey, parseChatKey, CHAT_MEDIA_LIMIT, fromFs,
  MEDIA_LIMITS, MEDIA_TYPES, buildMediaKey, mediaKind, parseMediaKey, sha256Hex, validEntryId,
  buildCatalogKey, parseCatalogKey, validSlug,
  SOS_TTL_MS, SOS_PHOTO_MAX, SOS_PER_HOUR, newSosId, newSosKey, validSosId, isJpeg, sosPage,
  OFFERS, GARAGE_PRICE, GARAGE_VEHICLES, extendGarageExpiry, chargilyBase, chargilyErrorCode, fieldsToObj, normalizeVin, objToFields,
  signServiceJwt, verifyChargilySignature, verifyFirebaseIdToken,
  PRO_PRICE, PRO_DAYS, extendExpiry, PRO_DOC_KINDS, PRO_DOC_TYPES, PRO_DOC_LIMIT, proDocMatches,
  buildProDocKey, parseProDocKey, buildListingPhotoKey, parseListingPhotoKey, LISTING_PHOTO_LIMIT, LISTING_VIDEO_LIMIT, isMp4,
  invitePage, commissionOf, DELIVERY_MODES, DELIVERY_FEE_MAX, cleanShipping, newOrderId,
  DEFAULT_STUN, TURN_TTL, normalizeIce, pushText,
  BOOST_TARGETS, boostPrice, proIsActive, validDocId,
  DIAG_PER_DAY, DIAG_BODY_MAX, DIAG_OFFERS, DIAG_GIFT_ON_CARNET, DIAG_SESSION_MS, DIAG_SESSION_CALLS, newDiagSession, DIAG_SCHEMA, DIAG_SYSTEM, cleanDiagRequest, audioPrompt, diagPrompt,
  parseJsonLoose, normalizeDiag,
  corsOrigin, corsHeaders, vpRequest,
} from './lib.js';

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
