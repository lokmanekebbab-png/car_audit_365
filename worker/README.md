# Serveur CarAudit365 (Cloudflare Worker)

Gère les crédits de rapports côté serveur : prix, paiement Chargily (webhook
signé), solde par compte Google (Firestore) et déblocage des VIN.

- `src/` : code source, `test/` : tests (`npm test`, Node 18+)
- `dist/caraudit365-worker.js` : fichier unique à coller dans l'éditeur
  Cloudflare (régénéré par `python3 bundle.py`)

Secrets Cloudflare : `CHARGILY_SECRET_KEY`, `FIREBASE_SERVICE_ACCOUNT`.
Variable : `FIREBASE_PROJECT_ID = caraudit365`.

L'application l'utilise si elle est compilée avec
`--dart-define=CARAUDIT_API_URL=https://…workers.dev`.
