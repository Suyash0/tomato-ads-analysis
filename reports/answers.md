## Answer log
| Question | Value | Unit | Check and assumptions |
|---|---|---|---|
| Q1 | 439,365,161 | INR GMV | Source: delivered orders in orders_filtered; monthly GMV sums reconcile to total across 765,453 delivered orders |
| Q2 | 411 | restaurants | Distinct restaurant_id count from campaigns; independently confirmed by counting the deduplicated restaurant_id list |
| Q3 | 2.29 | % CTR | Eligible clicks / impressions; city totals independently sum to 804,508 clicks and 35,090,638 impressions |
| Q4 | 0.22 | % of eligible clicks | 1-hour last-click attribution: 1,746 converted clicks / 804,508 eligible clicks |
| Q5 | 7,774,394.02 | INR ad spend | Source: clicks_recorded; recorded minus eligible spend is ₹3,560.54, matching the flagged early-click spend check |
| Q6 | 0.13 | x | Attributed GMV: ₹10,03,473; spend: ₹77,74,394.02; last eligible click within 1 hour; recorded spend minus eligible spend check: ₹3,560.54 |
| Q7 | Ahmedabad | % | Highest CTR: 3.33%; city totals validate to overall CTR 2.29% (804508 clicks / 35090638 impressions) |
| Q8 | Healthy | % | Highest conversion: 0.25% (267 / 108343 eligible clicks); all cuisine denominators sum to 804508 eligible clicks |
| Q9 | Boost ₹573.58; Non-Boost ₹573.96 | INR/order | Post-launch delivered orders: 182,511 Boost and 224,469 Non-Boost; comparison is descriptive, not causal |
| Q10 | 2026-08-24: GMV ₹14,94,512; drop ₹3,95,812 (20.94%) | INR/week | Prior week GMV ₹18,90,324; boundary weeks are complete: 2026-04-06–12 and 2026-09-28–10-04 |
| Q11 | Cancellation 3.95%; payment failure 1.59% | % of all orders | 32,010 cancelled and 12,875 payment_failed out of 810,338 total; exact statuses verified by grouped counts |
| Q12 | Che Street Food Kitchen 93 (Chennai) — ₹40,783.67 | INR | Highest restaurant-level recorded spend from clicks_recorded |
| Q13 | 19.26 | % | Top 10% is CEIL(411 × 0.1) = 42 advertisers; total spend ₹77,74,394.02 matches Q5 |
| Q14 | Week 21: +₹1,17,015 (+0.68%) | INR and % | Week 1 is the dataset's first week (2026-04-06); week 20 GMV ₹1,72,19,193 and week 21 GMV ₹1,73,36,208 |
| Q15 | 1,727 | distinct customers | Assumes delivered order from same restaurant within 1 hour of eligible click |