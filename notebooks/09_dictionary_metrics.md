# M1 working notes

[Metric spec](../data/metric_spec.md) · [Data notes](../data/README.md) · [Questions](../data/questions.md)

## Decisions already made

- Orders exclude every repeated order ID and rows missing customer ID. Consider how that affects GMV coverage.

- Recorded spend includes early clicks. Attribution excludes them. Campaign dates include both endpoints in IST.

## Metric choices

For ratios, specify aggregation and zero-denominator handling.

### GMV

> the value of orders.

Which statuses count? For ₹500 items, ₹50 discount and ₹30 delivery, what amount do you count and why?

Option A — Sum items_value_inr for delivered orders before discounts. Exclude delivery fees so GMV measures gross merchandise value separately from promotions and delivery charges. The current order filters may omit genuine sales.

Example — A delivered ₹500 basket contributes ₹500 GMV with either ₹50 or zero discount and a ₹30 delivery fee.

### Ad spend

> what restaurants paid for Boost clicks.

How will you reconcile recorded cost with attribution exclusions?

Sum cost_inr once per recorded click, including flagged clicks, before joining orders. Use the full flagged file for reconciliation.

Practice example — ₹8 eligible and ₹2 flagged give ₹10 recorded spend.

### CTR

> clicks divided by impressions.

Which clicks and which impressions belong together?

Option A — CTR (%) = 100 × in-campaign clicks ÷ total served impressions for the same campaigns and period. Sum each side separately before dividing. Report NULL when impressions are zero.

Example — 20 clicks across 1,000 served impressions give 2% CTR.

Exclude 368 pre-start clicks from CTR. Use campaign dates inclusive in IST for both clicks and served impressions. Keep the ₹3,560.54 in recorded ad spend.

### Conversion rate

> orders divided by clicks.

If one click leads to two orders, how many converted clicks and orders are there? Compare Q4.

Option A — For Q4, divide distinct eligible click IDs credited with at least one delivered order by all distinct eligible click IDs and multiply by 100. Return NULL for zero eligible clicks. Count each converted click once to measure the share of clicks that converted. Use the one-hour window defined under Attributed order.

Example — If only one of 100 eligible clicks gets credit for two delivered orders, conversion is 1%.

### ROAS

> revenue from orders driven by ads divided by ad spend. Sales reports this at 3x.

Which revenue and spend will reproduce the sales definition? Which assumptions remain unknown?

Option A — Divide attributed delivered GMV by total recorded spend for the same scope. Count each order once. Recommended reporting date is the credited click date to align with spend. Return NULL for zero spend. Sales has not specified its precise rules, so label this a proxy and check sensitivity to the window.

Practice example — ₹500 attributed GMV on ₹200 spend gives 2.5×. Attribution alone cannot establish lift.

### Attributed order

> an order that came from an ad click.

Option B — Compare order placement time (order_ts) with eligible click time (click_ts) in IST. Include a delay of 0 through 60 minutes, inclusive. Delivery time does not determine the window.

Last-click attribution — For each delivered order, match customer_id and restaurant_id. Credit only the latest eligible click in the one-hour window. Leave unmatched orders unattributed. For equal timestamps, use the smallest click_id as a reproducible tie-break.

Example — With eligible clicks at 7:00 PM and 7:20 PM, a 7:30 PM order credits only the 7:20 PM click.

### Incremental ROAS

> the revenue Boost created that would not have happened without it, divided by ad spend.

How will you estimate revenue without Boost and express uncertainty?

Recommended working definition — Divide estimated extra delivered GMV relative to a no-Boost scenario by recorded spend for the same restaurants and period. Return NULL for zero spend. For M3, justify your comparison group, inspect pre-trends and report a 95% interval accounting for repeated observations. The design still needs validation.

Practice example — ₹100 extra GMV on ₹200 spend gives 0.5×.

### Active campaign

> a campaign that is running.

Does a scheduled day with no clicks count?

Recommended default — Count distinct campaign IDs scheduled on the IST date, including both endpoints and zero-click days. This separates scheduling from observed engagement. Track delivery via impressions separately.

Practice example — A June 1–3 campaign with no clicks on June 2 still counts as scheduled that day.

### Week

> a calendar week.

Which IST day starts a week? What date anchors week 1?

Recommended default — Use Monday through Sunday in IST, starting 6 April 2026. This anchors the week index to the first complete dataset week. Group GMV by order placement date.

Calendar check — Week 20 spans 17–23 August and week 21 spans 24–30 August 2026.

## Field inventory

DuckDB inferred the types. These are suggested checks and candidate keys. Treat missing values as unknown unless documented. Preserve identifiers as text. Check uniqueness before joining.

### ad_clicks.csv

one row per Boost click · Candidate key — click_id

| Field | Inferred type | Meaning and unit | Rules |
|---|---|---|---|
| click_id | VARCHAR | Click identifier | Check uniqueness before counting |
| restaurant_id | VARCHAR | Restaurant identifier | Match restaurants.restaurant_id |
| customer_id | VARCHAR | Customer identifier | Missing IDs cannot support user matching |
| click_ts | TIMESTAMP | Click time in IST | Check campaign dates |
| campaign_id | VARCHAR | Campaign identifier | Match campaigns.campaign_id |
| cost_inr | DOUBLE | Recorded cost per click in INR | Check nonnegative, retain flagged costs |
| platform | VARCHAR | Client platform | Check label consistency |

### ad_impressions.csv

campaign x day · Candidate key — campaign_id + date

| Field | Inferred type | Meaning and unit | Rules |
|---|---|---|---|
| campaign_id | VARCHAR | Campaign identifier | Match campaigns.campaign_id |
| date | DATE | Reporting day in IST | Use the full composite key |
| impressions | BIGINT | Served ad count | Nonnegative |
| viewable_impressions | BIGINT | Viewable ad count | Between zero and served count |

### calendar.csv

city x day · Candidate key — city + date

| Field | Inferred type | Meaning and unit | Rules |
|---|---|---|---|
| date | DATE | Reporting day in IST | Use the full composite key |
| city | VARCHAR | City label | Review aliases before joining |
| rain_mm | DOUBLE | Daily rainfall in mm | Check nonnegative |
| is_festival | BOOLEAN | Festival indicator | Compare with festival_name |
| festival_name | VARCHAR | Festival label | Check missing names against indicator |

### campaigns.csv

one row per Boost campaign · Candidate key — campaign_id

| Field | Inferred type | Meaning and unit | Rules |
|---|---|---|---|
| campaign_id | VARCHAR | Campaign identifier | Check unique and non-null |
| restaurant_id | VARCHAR | Restaurant identifier | Match restaurants.restaurant_id |
| start_date | DATE | Campaign first day | Inclusive |
| end_date | DATE | Campaign last day | On or after start, inclusive |
| cpc_bid_inr | DOUBLE | Bid per click in INR | Separate from actual cost |
| daily_budget_inr | BIGINT | Daily budget in INR | Check nonnegative |
| objective | VARCHAR | Campaign goal | Inspect distinct labels |

### orders.csv

one row per order attempt · Candidate key — order_id (after filtering)

| Field | Inferred type | Meaning and unit | Rules |
|---|---|---|---|
| order_id | VARCHAR | Order attempt identifier | Raw duplicates exist, check filtered uniqueness |
| restaurant_id | VARCHAR | Restaurant identifier | Match restaurants.restaurant_id |
| customer_id | VARCHAR | Customer identifier | Missing IDs cannot support user matching |
| city | VARCHAR | City label | Review aliases before joining |
| order_ts | TIMESTAMP | Placement time in IST | Use for order date |
| platform | VARCHAR | Client platform | Check label consistency |
| app_version | VARCHAR | App release label | Keep as text |
| payment_method | VARCHAR | Payment channel | Check labels separately from status |
| items_value_inr | DOUBLE | Item subtotal in INR | Check nonnegative |
| delivery_fee_inr | BIGINT | Delivery charge in INR | Separate from merchandise |
| discount_inr | DOUBLE | Discount in INR | Check nonnegative |
| status | VARCHAR | Attempt outcome | delivered, cancelled, payment_failed |

### restaurants.csv

one row per restaurant · Candidate key — restaurant_id

| Field | Inferred type | Meaning and unit | Rules |
|---|---|---|---|
| restaurant_id | VARCHAR | Restaurant identifier | Check unique and non-null |
| name | VARCHAR | Restaurant display name | Use ID for joins |
| city | VARCHAR | City label | Review aliases before joining |
| cuisine | VARCHAR | Cuisine label | Check category spelling |
| rating | DOUBLE | Restaurant score | Confirm scale |
| avg_item_price | BIGINT | Mean item price | Confirm currency and averaging basis |
| onboarded_at | DATE | Onboarding date | Check against first activity |

### sessions.csv

city x day x platform x app version · Candidate key — city + date + platform + app_version

| Field | Inferred type | Meaning and unit | Rules |
|---|---|---|---|
| city | VARCHAR | City label | Review aliases before joining |
| date | DATE | Reporting day in IST | Use the full composite key |
| platform | VARCHAR | Client platform | Check label consistency |
| app_version | VARCHAR | App release label | Keep as text |
| sessions | BIGINT | App session count | Nonnegative, aggregate at matching grain |