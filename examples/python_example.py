"""Run Google Play Reviews Monitor and print the reviews it returns.

pip install apify-client
APIFY_TOKEN=... python python_example.py
"""
import os

from apify_client import ApifyClient

client = ApifyClient(os.environ["APIFY_TOKEN"])

run_input = {
    "appIds": [
        "https://play.google.com/store/apps/details?id=com.spotify.music",
        "com.whatsapp",  # a bare package id works too
    ],
    "languages": ["en", "es"],  # Google Play groups reviews by language, not by country
    "maxReviewsPerApp": 10,
    "minRating": 1,
    "maxRating": 2,  # only 1-2 star reviews
    # True: return only reviews not returned by earlier runs. Direct API runs share one memory.
    "onlyNew": False,
}

# Starts the run and waits for it to finish.
run = client.actor("duongtuanvu1111/google-play-reviews-monitor").call(run_input=run_input)

for review in client.dataset(run["defaultDatasetId"]).iterate_items():
    if review["status"] != "ok":
        print(f"ERROR {review['appId']} [{review['language']}]: {review['error']}")
        continue
    print(f"{review['appName']} [{review['language']}] {review['rating']}* v{review['version']} {review['date']}")
    print(f"    {review['text']}")
    if review["developerReply"]:
        print(f"    Reply: {review['developerReply']}")
