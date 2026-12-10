# Integration guide

How to get new Google Play reviews of Android apps (for example only 1-2 stars) delivered to Slack, a spreadsheet or your own system, using the [Google Play Reviews Monitor](https://apify.com/duongtuanvu1111/google-play-reviews-monitor) actor.

All options below rely on the same facts:

- Each result row is one review (`appName`, `language`, `rating`, `isLowRating`, `text`, `author`, `version`, `date`, `developerReply`, `url`, ...). An app that does not exist, or an app and language that fail, is one row with `status: "error"` and an `error` text.
- With `"onlyNew": true`, a run returns only reviews that earlier runs did not return. When nothing is new the result is an empty array. The first run returns the latest reviews (up to `maxReviewsPerApp` per app and language).
- `onlyNew` memory is kept per saved Apify task, app and language, in a key-value store named `google-play-reviews-monitor-seen` in your account. Runs started straight from the API without a task share one memory. Use one saved task per app list, or one direct-call input per app list.
- `"maxRating": 2` keeps only negative reviews. Filtered-out reviews are not charged and are not returned later.
- Google Play groups reviews by **language**, not by country, so pick `languages` (default `en`). `country` only sets the store country for the app name.
- Google shows a new review about one day after it is written (measured 2026-12-10). A daily schedule is enough; hourly runs do not alert sooner.

Useful API endpoints (send your token as `Authorization: Bearer <APIFY_TOKEN>`):

| What | Endpoint |
|---|---|
| Run and wait for the rows (max 300 s) | `POST https://api.apify.com/v2/acts/duongtuanvu1111~google-play-reviews-monitor/run-sync-get-dataset-items` |
| Start a run without waiting | `POST https://api.apify.com/v2/acts/duongtuanvu1111~google-play-reviews-monitor/runs` |
| Rows of the last successful run | `GET https://api.apify.com/v2/acts/duongtuanvu1111~google-play-reviews-monitor/runs/last/dataset/items?status=SUCCEEDED` |

Get your token in **Apify Console > Settings > API & Integrations**.

## Option 0: schedule inside Apify (recommended base for all options)

1. Open the [actor page](https://apify.com/duongtuanvu1111/google-play-reviews-monitor) and click **Try for free**.
2. Paste your apps (package ids or Google Play URLs) and languages, set **Max stars** to 2 if you want only bad reviews, and turn on **Only new reviews**.
3. Click **Start** once. This first run is the baseline and returns the latest matching reviews.
4. Click **Save as a new task**. Give it a name such as `my-apps-bad-reviews-daily`. The task now has its own `onlyNew` memory.
5. Go to **Schedules > Create new**, choose daily, and add the task.

Now Apify checks the reviews on every schedule and each run contains only new ones. The sections below send them somewhere you will see them.

## n8n

Import [`n8n/workflow.json`](n8n/workflow.json), or build it yourself:

1. In n8n, create a credential of type **Header Auth**. Set **Name** to `Authorization` and **Value** to `Bearer <your Apify token>`.
2. Add a **Schedule Trigger** node: every day.
3. Add an **HTTP Request** node:
   - Method: `POST`
   - URL: `https://api.apify.com/v2/acts/duongtuanvu1111~google-play-reviews-monitor/run-sync-get-dataset-items`
   - Authentication: Generic Credential Type, then Header Auth, then the credential from step 1
   - Send Body: on, Body Content Type: JSON, Specify Body: Using JSON
   - JSON: `{"appIds": ["com.spotify.music", "com.whatsapp"], "languages": ["en", "es"], "onlyNew": true, "maxReviewsPerApp": 50, "minRating": 1, "maxRating": 2}`
   - Options, Timeout: `310000` (the sync endpoint waits up to 300 seconds)

   n8n turns each row of the returned array into one item. If there are no new reviews, the array is empty and the workflow stops here.
4. Add an **IF** node with the condition `{{ $json.status }}` **is equal to** `ok`. This drops error rows (for example a package id that does not exist). Send the false branch to a separate channel if you want to hear about them.
5. On the true branch, add a **Slack** node (Send Message) with the text:

   ```
   {{ $json.rating }} stars for {{ $json.appName }} ({{ $json.language }}, v{{ $json.version }})
   {{ $json.text }}
   {{ $json.url }}
   ```

6. After importing the JSON file, open the HTTP Request and Slack nodes and select your own credentials. The file contains placeholders (`REPLACE_WITH_YOUR_CREDENTIAL_ID`) instead of real credentials. Change the apps, languages and Slack channel, then activate the workflow.

This workflow calls the actor directly, so it uses the shared API memory. If you prefer to keep the schedule in Apify (Option 0), replace the HTTP Request with a GET to the "rows of the last successful run" endpoint and run the n8n workflow a few minutes after the Apify schedule. That endpoint returns the last successful run of the actor in your account, whichever task started it, so it fits best when you have one monitor.

## Make

1. Create a scenario and set its schedule to **Every day**.
2. Add **HTTP > Make a request**:
   - URL: `https://api.apify.com/v2/acts/duongtuanvu1111~google-play-reviews-monitor/run-sync-get-dataset-items`
   - Method: `POST`
   - Headers: `Authorization` = `Bearer <your Apify token>`
   - Body type: Raw, Content type: JSON (application/json)
   - Request content: `{"appIds": ["com.spotify.music"], "languages": ["en"], "onlyNew": true, "maxRating": 2}`
   - Parse response: Yes
   - Timeout: 300
3. Run the module once so Make learns the response structure.
4. Add **Flow Control > Iterator** and map the response **Data** array into it. Each bundle is now one review.
5. Optional: click the link after the Iterator and add a **filter**, for example `status` **Equal to** `ok`, or `version` **Equal to** your latest build.
6. Add **Slack > Create a Message** and map `rating`, `appName`, `language`, `version`, `text` and `url` into the text.
7. Save and turn the scenario on.

Make also has an official Apify app. With it you can use **Watch Actor Runs** on the task from Option 0, then **Get Dataset Items**, instead of the HTTP module. That way the task's own `onlyNew` memory is used.

## Zapier, or any webhook receiver, via Apify integrations

This keeps the schedule in Apify (Option 0) and pushes to the other tool when a run finishes.

Zapier:

1. Create a Zap. As the trigger, choose the **Apify** app and the **Finished Task Run** event, connect your Apify account, and select the task from Option 0.
2. Add the action **Apify > Fetch Dataset Items** and map the dataset ID from the trigger.
3. If the step returns several rows at once, add **Looping by Zapier** so each review is handled separately. Optionally add **Filter by Zapier**, for example continue only if `isLowRating` is true.
4. Add **Slack > Send Channel Message**, **Gmail > Send Email**, a helpdesk ticket or any other action, using `rating`, `appName`, `language`, `text`, `developerReply` and `url`.

Plain webhook (your helpdesk, a Slack workflow webhook, your own backend):

1. Open the task from Option 0 and go to the **Integrations** tab.
2. Add an **HTTP webhook**. Set the event to **Run succeeded** and the URL to your endpoint.
3. Apify sends a JSON payload that includes `resource.defaultDatasetId`. Your endpoint then fetches `https://api.apify.com/v2/datasets/<defaultDatasetId>/items` with your token. With `onlyNew` on, every row is a review you have not received before, so you can insert them into your database keyed on `appId` + `reviewId`.

The same **Integrations** tab also lists ready-made Slack and email integrations. They send one message when the run finishes, not one per review, so use them as a "new reviews are in" notice.

## Google Sheets

Simplest way: use the Apify Google Sheets integration.

1. Open the task from Option 0, go to **Integrations**, and add **Google Sheets** (connect your Google account when asked).
2. Choose the spreadsheet and set it to append the run's rows after each successful run.

With `onlyNew` on and all stars kept (`minRating` 1, `maxRating` 5), the sheet becomes a growing log of every review, with `rating`, `version` and `date` for pivot tables such as "average stars per version per language". With `maxRating: 2` it becomes a list of complaints to triage.

Alternative without an integration: in n8n or Make, follow the steps above and replace the Slack node with **Google Sheets > Append row**, mapping the fields you want.

Do not paste a URL that contains `?token=` into a spreadsheet formula such as `IMPORTDATA`. Anyone with access to the sheet could read your token.

## Plain cron + curl

For a server you already have. No other tool needed.

1. Save the script below as `/usr/local/bin/bad-play-reviews.sh` and make it executable.

   ```bash
   #!/usr/bin/env bash
   set -euo pipefail
   rows=$(curl -sS --fail-with-body -X POST \
     "https://api.apify.com/v2/acts/duongtuanvu1111~google-play-reviews-monitor/run-sync-get-dataset-items" \
     -H "Authorization: Bearer ${APIFY_TOKEN}" \
     -H "Content-Type: application/json" \
     -d '{"appIds": ["com.spotify.music"], "languages": ["en"], "onlyNew": true, "maxRating": 2}')
   reviews=$(echo "$rows" | jq -r '.[] | select(.status == "ok") | "\(.rating)* \(.appName) [\(.language)] v\(.version)\n  \(.text)"')
   if [ -n "$reviews" ]; then
     echo "$reviews" | mail -s "New bad Google Play reviews" you@example.com
   fi
   ```

2. Put the token in a file only your user can read, for example `~/.apify_token` with `chmod 600`.
3. Add a crontab line with `crontab -e`:

   ```
   0 7 * * * APIFY_TOKEN=$(cat ~/.apify_token) /usr/local/bin/bad-play-reviews.sh
   ```

4. Make sure `jq` and a working `mail` command are installed, or replace `mail` with a `curl` POST to a Slack incoming webhook.

The run uses the shared API memory, so keep one app list per script.
