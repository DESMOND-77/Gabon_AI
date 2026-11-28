# Gabon_AI API

Cloudflare Workers + Hono + TypeScript.

Routes:
- `GET /` : informations du service
- `GET /health` : santé de l'API
- `GET /api/ai/models` : modèle configuré (Firebase Auth requis)
- `POST /api/ai/chat` : génération IA (Firebase Auth requis)

Les routes IA exigent `Authorization: Bearer <Firebase ID token>`.
Le jeton est vérifié (RS256, issuer et audience) avec les clés publiques Firebase.

`OPENAI_API_KEY` est un secret Cloudflare Worker. Doppler est la source de référence.
Ne jamais mettre de clé dans Flutter, Git ou `wrangler.jsonc`.

Synchronisation du secret distant:
`bash scripts/sync-doppler-secrets.sh`

Développement:
- Créer `.dev.vars` localement avec `OPENAI_API_KEY=...` (fichier ignoré par Git).
- `npm run dev`

Tests:
- `npm test`
- `npm run typecheck`

Déploiement, uniquement après validation explicite:
`npm run deploy`

Le limiteur Cloudflare est approximatif et local à chaque centre Cloudflare: 20 requêtes/utilisateur/minute.
