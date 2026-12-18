// Site web www.caraudit365.com (Cloudflare Worker « caraudit365-web »).
// Sert la version web de l'application, compilée par GitHub Actions
// (workflow « Build Site Web ») sur la branche « site-web » du dépôt public.
// Chaque nouvelle compilation est en ligne en moins de 5 minutes (cache).
const ORIGIN = 'https://raw.githubusercontent.com/lokmanekebbab-png/car_audit_365/site-web';
const TYPES = {
  html: 'text/html; charset=utf-8', js: 'text/javascript; charset=utf-8', mjs: 'text/javascript; charset=utf-8',
  json: 'application/json; charset=utf-8', wasm: 'application/wasm', css: 'text/css; charset=utf-8',
  png: 'image/png', jpg: 'image/jpeg', jpeg: 'image/jpeg', webp: 'image/webp', gif: 'image/gif',
  svg: 'image/svg+xml', ico: 'image/x-icon', ttf: 'font/ttf', otf: 'font/otf', woff: 'font/woff',
  woff2: 'font/woff2', txt: 'text/plain; charset=utf-8', traineddata: 'application/octet-stream',
  symbols: 'text/plain; charset=utf-8', bin: 'application/octet-stream', mp3: 'audio/mpeg', ogg: 'audio/ogg',
  mp4: 'video/mp4', webm: 'video/webm',
};
const TTL = 300;

async function get(path, range) {
  // Vidéos : la demande partielle (Range) permet la lecture et l'avance rapide.
  const headers = range ? { range } : {};
  return fetch(ORIGIN + path, { headers, cf: { cacheTtl: TTL, cacheEverything: true } });
}

export default {
  async fetch(req) {
    const url = new URL(req.url);
    if (url.hostname === 'caraudit365.com') {
      url.hostname = 'www.caraudit365.com';
      return Response.redirect(url.toString(), 301);
    }
    if (req.method !== 'GET' && req.method !== 'HEAD') return new Response('Method not allowed', { status: 405 });
    let path = decodeURIComponent(url.pathname);
    if (path.includes('..')) return new Response('Not found', { status: 404 });
    if (path.endsWith('/')) path += 'index.html';
    const last = path.split('/').pop();
    let ext = last.includes('.') ? last.split('.').pop().toLowerCase() : '';
    const range = ext === 'mp4' || ext === 'webm' ? req.headers.get('range') : null;
    let res = await get(encodeURI(path), range);
    // Application à page unique : toute autre adresse affiche l'application.
    if (res.status === 404 && (!ext || ext === 'html')) {
      res = await get('/index.html');
      ext = 'html';
    }
    if (!res.ok) return new Response('Not found', { status: res.status === 404 ? 404 : 502 });
    const h = new Headers();
    h.set('content-type', TYPES[ext] || 'application/octet-stream');
    h.set('cache-control', ext === 'html' || last === 'flutter_bootstrap.js' || last === 'version.json'
      ? 'no-cache' : `public, max-age=${TTL}`);
    h.set('x-content-type-options', 'nosniff');
    h.set('referrer-policy', 'strict-origin-when-cross-origin');
    // Vidéos et affiches lues aussi par l'application Android.
    if (ext === 'mp4' || ext === 'webm' || ext === 'jpg') h.set('access-control-allow-origin', '*');
    let status = 200;
    if (ext === 'mp4' || ext === 'webm') {
      h.set('accept-ranges', 'bytes');
      const len = res.headers.get('content-length');
      if (len) h.set('content-length', len);
      if (res.status === 206) {
        status = 206;
        h.set('content-range', res.headers.get('content-range'));
      }
    }
    return new Response(req.method === 'HEAD' ? null : res.body, { status, headers: h });
  },
};
