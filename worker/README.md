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

## Diagnostic de panne par IA (POST /diag)

Secrets facultatifs (une IA sans clé est sautée) :
- `ANTHROPIC_API_KEY` : Claude (raisonnement, texte + photos), utilisé en premier
- `GEMINI_API_KEY` : Gemini (écoute du son du moteur ; secours pour le texte)
- `OPENAI_API_KEY` : ChatGPT (secours pour le son et le texte)

Variables facultatives : `CLAUDE_MODEL` (défaut claude-sonnet-5-5),
`GEMINI_MODEL` (gemini-2.5-flash), `OPENAI_MODEL` (gpt-6.1-terra),
`OPENAI_AUDIO_MODEL` (gpt-audio-1.5), `DIAG_FREE` = `1` pour des essais
gratuits (sinon : carnet payé + 1 crédit diagnostic par diagnostic).

Crédits diagnostic : POST /diag/checkout {diags: 1 | 5} → 150 DA / 600 DA
(Chargily), 1 crédit offert au premier achat du carnet d'un véhicule.
Le VIN sert seulement à vérifier le carnet : il n'est jamais envoyé aux IA.
