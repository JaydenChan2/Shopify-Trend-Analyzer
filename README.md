# Spike or Stay

[![CI](https://github.com/JaydenChan2/Shopify-Trend-Analyzer/actions/workflows/ci.yml/badge.svg)](https://github.com/JaydenChan2/Shopify-Trend-Analyzer/actions/workflows/ci.yml)

**Given an abrupt surge in public interest, will it last?**

A Shopify app (v0) that watches Wikipedia pageviews for a store's products and,
six weeks into a surge, labels the trend **likely sustained** or **likely spike**,
with a confidence and the reasons behind the call.

[![Watch the Spike or Stay demo on YouTube](docs/video-thumbnail.jpg)](https://www.youtube.com/watch?v=DMhymmXm3L0)

*[Watch the demo on YouTube](https://www.youtube.com/watch?v=DMhymmXm3L0), or see a [30-second silent tour](docs/demo.gif) ([MP4](docs/spike-or-stay-demo.mp4)). Replays of 2017 trends were in the training data, so they show how the app works, not how accurate it is.*

**Live demo:** https://spike-or-stay-ecsk.onrender.com (connected to a Shopify dev store)

## What it does

- **Dashboard:** one card per product, with a label, a 26-week sparkline and a
  plain-English reason. Click a card for two years of weekly views, the onset, the
  six weeks the model read, and each feature's push toward *spike* or *sustained*.
  The whole table downloads as a CSV.
- **Discover:** the **top 5 rising products** on Wikipedia, store or not. It takes
  four weeks of the most-read articles, keeps the products (via Wikidata's type
  graph), ranks them by momentum (last week vs the 8 before) and runs the same checks.
- **Replays:** add `?as_of=YYYY-MM-DD` to any page to see what the app would have
  said on that date, using only data available then (enforced by tests). A year
  on, **hindsight** shows whether the call came true.

| Replay | Call | A year later |
|---|---|---|
| [Pop Mart, Dec 8, 2024](https://spike-or-stay-ecsk.onrender.com/dashboard?as_of=2024-12-08) | Likely sustained | Lasted. **Not in the training data**, so a fair test |
| [Fidget spinner, Jun 12, 2017](https://spike-or-stay-ecsk.onrender.com/discover?as_of=2017-06-12) | Likely spike | Faded (in the training data) |
| [Air fryer, Dec 31, 2017](https://spike-or-stay-ecsk.onrender.com/dashboard?as_of=2017-12-31) | Likely sustained | Lasted (in the training data) |

## Results

Pre-registered backtest ([`PREREGISTRATION.md`](backtest/PREREGISTRATION.md)):
32 candidate trends were listed before any data was examined, and 16 had a clear
onset and a full year of follow-up. Leave-one-out cross-validation; brackets are
Wilson 95% intervals.

| Analysis | n | "Still rising" baseline | **Model** |
|---|---|---|---|
| **Primary** | **16** | 62.5% [39–82] | **75% [51–90]** |
| Excluding articles created mid-trend | 6 | 50% | 83.3% (too small to read) |
| Robustness: 2× multiplier | 25 | 52% | 88% [70–96] |
| Original 1-week rule | 23 | 56.5% | 65.2% [45–81] |

**How to read it:** the model beats both baselines in every analysis, and its
weights make sense (sharp, jumpy early weeks point to a spike). But in the primary
analysis it wins by only 2 trends (12 vs 10), McNemar p = 0.69: promising, not
conclusive. Full tables: [`backtest/results/step_d_results.md`](backtest/results/step_d_results.md).

## How it works

1. **Interest:** daily English Wikipedia pageviews (human readers, from July 2015),
   summed into weeks. Products map to articles by type or title, with a sanity
   check and one-click overrides.
2. **Onset:** weekly views above **3× the median of the previous 26 weeks** and
   **≥ 2,000**, for **two weeks in a row**.
3. **Label (backtest):** **sustained** if weeks 26–51 after onset average at least
   **25% of the peak** in weeks 0–25; otherwise **spike**.
4. **Model:** logistic regression on four features from **weeks 0–5 only** (growth,
   acceleration, peak sharpness, volatility). It's trained in Python, exported to
   `model.json`, and applied in Ruby; a parity test checks both agree to 1e-9.

The full rules, features and limitations are on the site's
[How it works](https://spike-or-stay-ecsk.onrender.com/how-it-works) page.

## Run it locally

```bash
cp .env.example .env              # WIKI_CONTACT (an email) is required by Wikipedia

cd backtest                       # Python 3.12; raw API responses are committed in cache/
python3.12 -m venv .venv && source .venv/bin/activate && pip install -r requirements.txt
pytest && python backtest.py      # rules + no-lookahead tests, then LOO-CV -> results/, model.json

cd ../web                         # Ruby 3.4, Rails 8.1
bundle install && bin/rails db:prepare
bin/rails server                  # http://localhost:3000
bin/rails test                    # incl. Python<->Ruby parity and no-lookahead
node script/check_layout.mjs      # headless Chrome (Node 22+): no overflow at 320-414px, no console/CSP errors
```

Without Shopify credentials it runs on sample products. To use a dev store, create
an app with `read_products` in the Shopify Dev Dashboard, install it, and set
`SHOPIFY_SHOP_DOMAIN`, `SHOPIFY_CLIENT_ID` and `SHOPIFY_CLIENT_SECRET` (client
credentials grant; the token is cached and refreshed before it expires).

**Deploy:** `render.yaml` + `Dockerfile` deploy to Render as a Blueprint (set
`WIKI_CONTACT`; the secret key is generated). `DEMO_MODE=true` keeps each visitor's
mapping fixes in their own session. The cache warms on boot, and a GitHub Actions
keep-alive (`.github/workflows/keep-alive.yml`) stops the free instance sleeping.

**CI:** GitHub Actions runs both test suites on every push and scans the code and
gems for known security holes.

**Stack:** Rails 8 with SQLite, server-rendered SVG charts, one small plain-JS file,
no front-end build, and a strict Content-Security-Policy. The backtest uses Python
with pandas and scikit-learn.

## Limitations

- **Small sample:** 16 labelled trends; the only clean out-of-sample hindsight
  check so far is one trend (Pop Mart).
- **Abrupt surges only:** slow, steady growth (keto, pickleball) never trips the
  3× rule. It shows as "No surge detected", with a note when the last 13 weeks are at
  least 1.5× the same weeks a year earlier. That note isn't a prediction.
- **Interest isn't demand:** readers aren't buyers, brand articles dilute product
  interest, and news causes one-off spikes.
- **Mapping and Discover are heuristics:** a product can match the wrong article,
  and Wikidata's types let some oddities through (news-driven items like the
  Pope's ring have ranked in Discover).
- **Seasonality:** half the primary onsets fall in November or December. A card says
  when a surge is about as high as the same weeks last year, but the model doesn't use it.

## Next steps

Tie labels to sales via order webhooks, test a seasonality feature in the model, collect more
labelled trends (the main thing the accuracy estimate needs), backtest the slow
growth note, and embed the app in Shopify admin.
