#!/usr/bin/env bash
set -euo pipefail
command -v doppler >/dev/null 2>&1 || { echo "Doppler CLI absent." >&2; exit 1; }
npx wrangler whoami >/dev/null 2>&1 || { echo "Wrangler non authentifié." >&2; exit 1; }
echo "Transfert du secret OPENAI_API_KEY de Doppler vers Cloudflare..."
doppler secrets get OPENAI_API_KEY --plain | npx wrangler secret put OPENAI_API_KEY --name gabon-ai-api
echo "Terminé. La valeur n'a pas été affichée. Aucun déploiement de code effectué."
