-- Q1 What was total GMV over the six months?
SELECT SUM(items_value_inr) AS total_gmv
FROM orders_filtered
WHERE status = 'delivered';

-- Q2 How many restaurants ran Boost at least once?
SELECT COUNT(DISTINCT restaurant_id) AS total_restaurants
FROM campaigns;

-- Q3 What is the overall CTR of Boost?
WITH clicks AS (
    SELECT COUNT(*) AS total_clicks
    FROM clicks_eligible
),
impressions AS (
    SELECT SUM(impressions) AS total_impressions
    FROM ad_impressions
)
SELECT
    ROUND(100.0 * total_clicks / NULLIF(total_impressions, 0), 2) AS ctr
FROM clicks
CROSS JOIN impressions;

-- Q4 What share of Boost clicks led to an order?
WITH ranked_clicks AS (SELECT
    c.click_id,
    o.order_id,
    c.click_ts,
    o.order_ts,
    ROW_NUMBER() OVER (
    PARTITION BY o.order_id
    ORDER BY c.click_ts DESC, c.click_id ASC
) AS rn
FROM clicks_eligible c
JOIN orders_filtered o
    ON c.customer_id = o.customer_id
    AND c.restaurant_id = o.restaurant_id
WHERE o.status = 'delivered'
    AND o.order_ts >= c.click_ts
    AND o.order_ts <= c.click_ts + INTERVAL '1 hour'
)
SELECT
    COUNT(DISTINCT click_id) AS converted_clicks,
    ROUND(
        100.0 * COUNT(DISTINCT click_id)
        / NULLIF((SELECT COUNT(DISTINCT click_id) FROM clicks_eligible), 0), 2
    ) AS conversion_rate
FROM ranked_clicks
WHERE rn = 1;

-- Q5 What was total ad spend?
SELECT ROUND(SUM(cost_inr), 2) AS total_ad_spend_inr
FROM clicks_recorded;

-- Q6 What is the ROAS of Boost the way sales measures it?
WITH ranked_clicks AS (
    SELECT
        c.click_id,
        c.click_ts,
        o.order_id,
        o.order_ts,
        o.items_value_inr,
        ROW_NUMBER() OVER (
            PARTITION BY o.order_id
            ORDER BY c.click_ts DESC, c.click_id ASC
        ) AS rn
    FROM clicks_eligible c
    JOIN orders_filtered o
        ON c.customer_id = o.customer_id
        AND c.restaurant_id = o.restaurant_id
    WHERE o.status = 'delivered'
      AND o.order_ts >= c.click_ts
      AND o.order_ts <= c.click_ts + INTERVAL '1 hour'
),
revenue AS (
    SELECT SUM(items_value_inr) AS gmv_inr
    FROM ranked_clicks
    WHERE rn = 1
),
spend(spend_inr) AS (
    SELECT ROUND(SUM(cost_inr), 2)
    FROM clicks_recorded
)
SELECT
    gmv_inr,
    spend_inr,
    ROUND(gmv_inr / NULLIF(spend_inr, 0), 2) AS attributed_roas_x
FROM revenue
CROSS JOIN spend;

-- Q7 Which city has the highest CTR?
WITH clicks AS (
    SELECT
        r.city,
        COUNT(DISTINCT c.click_id) AS total_clicks
    FROM clicks_eligible c
    JOIN restaurants r
        ON c.restaurant_id = r.restaurant_id
    GROUP BY r.city
),
impressions AS (
    SELECT
        r.city,
        SUM(ai.impressions) AS total_impressions
    FROM ad_impressions ai
    JOIN campaigns cp
        ON ai.campaign_id = cp.campaign_id
    JOIN restaurants r
        ON cp.restaurant_id = r.restaurant_id
    GROUP BY r.city
)
SELECT
    c.city,
    c.total_clicks,
    i.total_impressions,
    ROUND(100.0 * c.total_clicks / NULLIF(i.total_impressions, 0), 2) AS ctr
FROM clicks c
JOIN impressions i
    ON c.city = i.city
ORDER BY ctr DESC;

-- Q8 Which cuisine converts clicks to orders best?
WITH eligible_clicks AS (
    SELECT r.cuisine, COUNT(DISTINCT c.click_id) AS total_clicks
    FROM clicks_eligible c
    JOIN restaurants r ON c.restaurant_id = r.restaurant_id
    GROUP BY r.cuisine
),
ranked_clicks AS (
    SELECT
        c.click_id,
        c.restaurant_id,
        o.order_id,
        ROW_NUMBER() OVER (
            PARTITION BY o.order_id
            ORDER BY c.click_ts DESC, c.click_id ASC
        ) AS rn
    FROM clicks_eligible c
    JOIN orders_filtered o
        ON c.customer_id = o.customer_id
        AND c.restaurant_id = o.restaurant_id
    WHERE o.status = 'delivered'
      AND o.order_ts >= c.click_ts
      AND o.order_ts <= c.click_ts + INTERVAL '1 hour'
),
converted_clicks AS (
    SELECT r.cuisine, COUNT(DISTINCT rc.click_id) AS converted_clicks
    FROM ranked_clicks rc
    JOIN restaurants r ON rc.restaurant_id = r.restaurant_id
    WHERE rc.rn = 1
    GROUP BY r.cuisine
)
SELECT
    e.cuisine,
    e.total_clicks,
    COALESCE(c.converted_clicks, 0) AS converted_clicks,
    ROUND(100.0 * COALESCE(c.converted_clicks, 0) / NULLIF(e.total_clicks, 0), 2) AS conversion_rate_pct
FROM eligible_clicks e
LEFT JOIN converted_clicks c ON e.cuisine = c.cuisine
ORDER BY conversion_rate_pct DESC, e.cuisine;

-- Q9 After launch, is the average order value different at restaurants that ran Boost?
WITH boost_restaurants AS (
    SELECT DISTINCT restaurant_id
    FROM campaigns
),
restaurant_groups AS (
    SELECT
        r.restaurant_id,
        r.city,
        CASE
            WHEN b.restaurant_id IS NOT NULL
            THEN 'Boost'
            ELSE 'Non-Boost'
        END AS restaurant_type,
        CASE
            WHEN r.city IN ('Bengaluru', 'Hyderabad', 'Pune', 'Chennai')
            THEN DATE '2026-06-01'
            ELSE DATE '2026-07-27'
        END AS launch_date
    FROM restaurants r
    LEFT JOIN boost_restaurants b
        ON r.restaurant_id = b.restaurant_id
)
SELECT
    g.restaurant_type,
    COUNT(*) AS total_orders,
    ROUND(AVG(o.items_value_inr), 2) AS aov
FROM orders_filtered o
JOIN restaurant_groups g
    ON o.restaurant_id = g.restaurant_id
WHERE o.status = 'delivered'
    AND CAST(o.order_ts AS DATE) >= g.launch_date
GROUP BY g.restaurant_type
ORDER BY g.restaurant_type;

-- Q10 Which week had the lowest GMV in Kolkata, and by how much did it fall?
WITH weekly_gmv AS (
    SELECT
        DATE_TRUNC('week', o.order_ts) AS week_start,
        SUM(o.items_value_inr) AS gmv
    FROM orders_filtered o
    JOIN restaurants r
        ON r.restaurant_id = o.restaurant_id
    WHERE r.city = 'Kolkata'
      AND o.status = 'delivered'
    GROUP BY 1
),
comparison AS (
    SELECT *,
        LAG(gmv) OVER (ORDER BY week_start) AS prev_gmv
    FROM weekly_gmv
)
SELECT
    week_start,
    gmv,
    prev_gmv,
    prev_gmv - gmv AS gmv_drop,
    ROUND(
        100.0 * (prev_gmv - gmv) /
        NULLIF(prev_gmv, 0), 2
    ) AS drop_pct
FROM comparison
ORDER BY gmv ASC;

-- Q11 What share of orders were cancelled, and what share failed at payment?
SELECT
    COUNT(*) AS total_orders,
    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE status = 'cancelled'
        ) / COUNT(*), 2
    ) AS cancellation_rate,
    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE status = 'payment_failed'
        ) / COUNT(*), 2
    ) AS payment_failure_rate
FROM orders_filtered;

-- Q12 Which restaurant spent the most on Boost, and how much?
SELECT
    r.restaurant_id,
    r.name,
    r.city,
    ROUND(SUM(c.cost_inr), 2) AS total_spend
FROM clicks_recorded c
JOIN restaurants r
    ON c.restaurant_id = r.restaurant_id
GROUP BY r.restaurant_id, r.name, r.city
ORDER BY total_spend DESC
LIMIT 1;

-- Q13 What share of all ad spend comes from the top 10% of advertisers?
WITH restaurant_spend AS (
    SELECT
        restaurant_id,
        SUM(cost_inr) AS spend
    FROM clicks_recorded
    GROUP BY restaurant_id
),
ranked AS (
    SELECT *,
        ROW_NUMBER() OVER (
            ORDER BY spend DESC, restaurant_id
        ) AS rn,
        COUNT(*) OVER () AS total_advertisers
    FROM restaurant_spend
)
SELECT
    ROUND(
        100.0 * SUM(
            CASE
                WHEN rn <= CEIL(total_advertisers * 0.1)
                THEN spend ELSE 0
            END
        ) / NULLIF(SUM(spend), 0), 2
    ) AS top_10_spend_pct
FROM ranked;

-- Q14 How did all-India GMV change in week 21 compared with week 20?
WITH weekly_gmv AS (
    SELECT
        DATE_TRUNC('week', order_ts) AS week_start,
        SUM(items_value_inr) AS gmv
    FROM orders_filtered
    WHERE status = 'delivered'
    GROUP BY 1
),
numbered_weeks AS (
    SELECT
        ROW_NUMBER() OVER (ORDER BY week_start) AS week_no,
        week_start,
        gmv
    FROM weekly_gmv
),
comparison AS (
    SELECT
        week_no,
        week_start,
        gmv,
        LAG(gmv) OVER (ORDER BY week_no) AS previous_gmv
    FROM numbered_weeks
)
SELECT
    week_no,
    week_start,
    gmv,
    previous_gmv,
    gmv - previous_gmv AS gmv_change,
    ROUND(
        100.0 * (gmv - previous_gmv)
        / NULLIF(previous_gmv, 0), 2
    ) AS change_pct
FROM comparison
WHERE week_no = 21;

-- Q15 How many distinct customers clicked an ad and then ordered from that restaurant?
SELECT
    COUNT(DISTINCT c.customer_id) AS converted_customers
FROM clicks_eligible c
JOIN orders_filtered o
    ON c.customer_id = o.customer_id
    AND c.restaurant_id = o.restaurant_id
WHERE o.status = 'delivered'
    AND o.order_ts >= c.click_ts
    AND o.order_ts <= c.click_ts + INTERVAL '1 hour';