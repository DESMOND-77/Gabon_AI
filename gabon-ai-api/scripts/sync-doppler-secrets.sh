#!/usr/bin/env bash
set -euo pipefail
command -v doppler >/dev/null 2>&1 || { echo "Doppler CLI absent." >&2; exit 1; }
npx wrangler whoami >/dev/null 2>&1 || { echo "Wrangler non authentifié." >&2; exit 1; }
echo "Transfert du secret OPENAI_API_KEY de Doppler vers Cloudflare..."
doppler secrets download --project gabonia --config prd --no-file --format json \
  | jq 'with_entries(select(.key | startswith("DOPPLER_") | not))' \
  | npx wrangler secret bulk --name gabon-ai-api
echo "Terminé. La valeur n'a pas été affichée. Aucun déploiement de code effectué."
