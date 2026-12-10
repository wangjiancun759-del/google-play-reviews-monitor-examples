# google-play-reviews-monitor-examples

Examples for calling the [Google Play Reviews Monitor](https://apify.com/duongtuanvu1111/google-play-reviews-monitor) Apify actor (Android, Only New) from your own code and automation tools.

The actor takes a list of Android apps and review languages and returns one row per review:

- it reads the same public data the Play Store website shows (no browser, no login, no API key, no Google Play Console access),
- many apps x many languages in one run, with package ids or Google Play URLs,
- every review has the same 21 fields: `appId`, `appName`, `country`, `language`, `reviewId`, `rating`, `isLowRating`, `title`, `text`, `author`, `version`, `date`, `voteCount`, `voteSum`, `developerReply`, `developerReplyDate`, `url`, `platform`, `status`, `error`, `fetchedAt`,
- the columns match the [App Store Reviews Monitor](https://apify.com/duongtuanvu1111/app-store-reviews-monitor), so iOS and Android reviews fit in one sheet (`platform` is `google_play`),
- `minRating` / `maxRating` keep only the stars you want (for example 1-2 stars for alerts),
- with `onlyNew: true` it returns only reviews that earlier runs did not return, so a daily schedule becomes a feed of new reviews.

This repo contains only examples. The actor itself runs on Apify.

## Quick start

1. Create a free Apify account and copy your API token from **Console > Settings > API & Integrations**.
2. Export it. Never commit it.

   ```bash
   export APIFY_TOKEN=your_token_here
   ```

3. Run one of the examples:

   ```bash
   ./examples/curl.sh                                   # curl (+ jq if installed)

   pip install apify-client
   python examples/python_example.py                    # Python

   npm install apify-client
   node examples/javascript_example.mjs                 # Node.js 18+
   ```

Example input:

```json
{
    "appIds": ["https://play.google.com/store/apps/details?id=com.spotify.music", "com.whatsapp"],
    "languages": ["en", "es"],
    "country": "us",
    "onlyNew": true,
    "maxReviewsPerApp": 20,
    "minRating": 1,
    "maxRating": 2
}
```

All fields are optional. `appIds` defaults to `["com.spotify.music"]`, `languages` to `["en"]` and `country` to `us`. `maxReviewsPerApp` is 1-5000, default 50, counted per app and language after the star filter.

## What is in here

| Path | What it does |
|---|---|
| [`examples/curl.sh`](examples/curl.sh) | Runs the actor synchronously and prints one line per review |
| [`examples/python_example.py`](examples/python_example.py) | Same with the `apify-client` Python package |
| [`examples/javascript_example.mjs`](examples/javascript_example.mjs) | Same with the `apify-client` npm package |
| [`n8n/workflow.json`](n8n/workflow.json) | n8n workflow: daily schedule, run the actor for new 1-2 star reviews, drop error rows, post each review to Slack |
| [`INTEGRATION.md`](INTEGRATION.md) | Step-by-step setup for n8n, Make, Zapier/webhooks, Google Sheets and plain cron |

## Good to know

- Google Play groups reviews by **language**, not by country. Pick `languages`; `country` only sets the store country for the app name. Regional codes are read as their base language (`en-US` = `en`, `pt-BR` = `pt`); Traditional Chinese (`zh-TW`) is the one exception. Unknown codes are skipped with a warning.
- Google shows a new review about **one day** after it is written (measured 2026-12-10). Hourly schedules work, but alerts arrive a day after the review.
- `onlyNew` memory is kept in a key-value store named `google-play-reviews-monitor-seen` in your account, per saved Apify task, app and language. Runs started directly through the API without a task (including these examples) share one memory.
- The first `onlyNew` run returns the latest reviews. Later runs return only newer ones.
- Reviews skipped by the star filter or by `maxReviewsPerApp` count as handled and do not come back later. Reviews cut off by your max charge per run stay new and come in the next run.
- One run reads at most 10,000 reviews per app and language.
- `title` and `voteCount` are always `null` on Google Play. They exist so the columns match App Store rows.
- An app that does not exist becomes one row with `status: "error"`; the rest of the run carries on. An app with no reviews in a language returns no rows for it.
- Price: $0.30 per 1,000 reviews returned (less on Bronze, Silver and Gold), plus a tiny start fee per run. Reviews removed by the star filter are not charged.

## Links

- Actor page: https://apify.com/duongtuanvu1111/google-play-reviews-monitor
- Actor ID for the API: `duongtuanvu1111~google-play-reviews-monitor`
- Same monitor for iOS: https://apify.com/duongtuanvu1111/app-store-reviews-monitor
- Apify API docs: https://docs.apify.com/api/v2
- apify-client for Python: https://docs.apify.com/api/client/python
- apify-client for JavaScript: https://docs.apify.com/api/client/js
