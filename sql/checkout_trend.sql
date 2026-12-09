-- Cart-to-purchase rate by month, over 24 months.
--
-- The funnel gives one number for the whole period. This asks whether that
-- number is getting better or worse, which changes what you'd recommend:
-- a flat 30% abandonment is a broken checkout, a falling one is a fix in progress.

WITH s AS (
  SELECT session_id,
         DATE_TRUNC(DATE(MIN(created_at)), MONTH) AS month,   -- month the session started
         MAX(IF(event_type = 'cart',     1, 0))   AS added_to_cart,
         MAX(IF(event_type = 'purchase', 1, 0))   AS purchased
  FROM `bigquery-public-data.thelook_ecommerce.events`
  GROUP BY session_id
)

SELECT month,
       COUNT(*)            AS sessions,
       SUM(added_to_cart)  AS carts,
       SUM(purchased)      AS purchases,
       ROUND(100 * SAFE_DIVIDE(SUM(purchased), SUM(added_to_cart)), 1) AS cart_to_purchase_pct
FROM s
WHERE month >= DATE_SUB(DATE_TRUNC(CURRENT_DATE(), MONTH), INTERVAL 24 MONTH)
GROUP BY month
ORDER BY month;

-- Result: 50.5% rising to 75.5% across two years.
--
-- Note this is why the funnel's 70% and this chart's 75.5% don't contradict
-- each other: 70% is the twelve-month average, 75.5% is the current rate.
-- A rising series always has an average below its latest value.
