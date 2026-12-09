-- The headline numbers: average order value, abandoned carts, and what
-- recovering a small share of them would be worth. Trailing 365 days.
--
-- The point of this query is to turn a percentage into money. "30% of carts
-- are abandoned" is a statistic. "$137,619 a year" is a reason to act.

WITH s AS (
  SELECT session_id,
         MAX(IF(event_type = 'cart',     1, 0)) AS added_to_cart,
         MAX(IF(event_type = 'purchase', 1, 0)) AS purchased
  FROM `bigquery-public-data.thelook_ecommerce.events`
  WHERE created_at >= TIMESTAMP_SUB(CURRENT_TIMESTAMP(), INTERVAL 365 DAY)
  GROUP BY session_id
),

f AS (
  SELECT SUM(added_to_cart) AS carts, SUM(purchased) AS purchases
  FROM s
),

avg_order AS (                                -- basket size, not line-item price
  SELECT AVG(order_total) AS aov
  FROM (
    SELECT order_id, SUM(sale_price) AS order_total
    FROM `bigquery-public-data.thelook_ecommerce.order_items`
    WHERE status NOT IN ('Cancelled', 'Returned')
      AND created_at >= TIMESTAMP_SUB(CURRENT_TIMESTAMP(), INTERVAL 365 DAY)
    GROUP BY order_id                         -- roll items up to orders first
  )
)

SELECT f.carts,
       f.purchases,
       f.carts - f.purchases                                 AS abandoned_carts,
       ROUND(avg_order.aov, 2)                               AS avg_order_value_usd,
       ROUND((f.carts - f.purchases) * 0.05 * avg_order.aov) AS revenue_if_5pct_recovered_usd
FROM f CROSS JOIN avg_order;

-- Result: AOV $86.94, 31,659 carts abandoned, $137,619 if 5% are recovered.
--
--   31,659 × 0.05 = 1,583 carts
--   1,583 × $86.94 = $137,619
--
-- The 5% is a deliberately conservative assumption, not a measured rate.
-- A low, defensible figure is more persuasive than an optimistic one.
-- It scales linearly: 10% recovery would be roughly $275,000.
