#!/usr/bin/env bash
# Run Google Play Reviews Monitor and print one line per review.
# Usage: APIFY_TOKEN=... ./curl.sh
# Needs: curl. jq is optional (used only to format the output).
set -euo pipefail
: "${APIFY_TOKEN:?Set APIFY_TOKEN (Apify Console > Settings > API & Integrations)}"

ACTOR="duongtuanvu1111~google-play-reviews-monitor"

# Starts a run, waits for it to finish (up to 300 s) and returns the dataset items as JSON.
# onlyNew: true would return only reviews not returned before (direct API runs share one memory).
curl -sS --fail-with-body -X POST \
  "https://api.apify.com/v2/acts/${ACTOR}/run-sync-get-dataset-items" \
  -H "Authorization: Bearer ${APIFY_TOKEN}" \
  -H "Content-Type: application/json" \
  -d '{
        "appIds": ["https://play.google.com/store/apps/details?id=com.spotify.music", "com.whatsapp"],
        "languages": ["en", "es"],
        "maxReviewsPerApp": 10,
        "minRating": 1,
        "maxRating": 2,
        "onlyNew": false
      }' \
  | if command -v jq >/dev/null; then
      jq -r '.[] | if .status == "ok"
        then "\(.appName)\t\(.language)\t\(.rating)*\tv\(.version)\t\(.date)\t\(.text[0:80])"
        else "ERROR\t\(.appId)\t\(.language)\t\(.error)" end'
    else
      cat
    fi
