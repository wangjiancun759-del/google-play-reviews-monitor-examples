// Run Google Play Reviews Monitor and print the reviews it returns.
//
// npm install apify-client
// APIFY_TOKEN=... node javascript_example.mjs
import { ApifyClient } from 'apify-client';

const client = new ApifyClient({ token: process.env.APIFY_TOKEN });

const input = {
    appIds: [
        'https://play.google.com/store/apps/details?id=com.spotify.music',
        'com.whatsapp', // a bare package id works too
    ],
    languages: ['en', 'es'], // Google Play groups reviews by language, not by country
    maxReviewsPerApp: 10,
    minRating: 1,
    maxRating: 2, // only 1-2 star reviews
    onlyNew: false, // true: return only reviews not returned by earlier runs (direct API runs share one memory)
};

// Starts the run and waits for it to finish.
const run = await client.actor('duongtuanvu1111/google-play-reviews-monitor').call(input);
const { items } = await client.dataset(run.defaultDatasetId).listItems();

for (const review of items) {
    if (review.status !== 'ok') {
        console.log(`ERROR ${review.appId} [${review.language}]: ${review.error}`);
        continue;
    }
    console.log(`${review.appName} [${review.language}] ${review.rating}* v${review.version} ${review.date}`);
    console.log(`    ${review.text}`);
    if (review.developerReply) console.log(`    Reply: ${review.developerReply}`);
}
