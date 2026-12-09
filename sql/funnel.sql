-- Funnel: how many sessions reach each stage, and where the drop-off is.
-- Trailing 365 days.
--
-- Everything is collapsed to one row per session first, so a visitor who
-- views six products counts once, not six times.

WITH s AS (                                   -- one row per browsing session
  SELECT session_id,
         MAX(IF(event_type = 'product',  1, 0)) AS viewed_product,
         MAX(IF(event_type = 'cart',     1, 0)) AS added_to_cart,
         MAX(IF(event_type = 'purchase', 1, 0)) AS purchased
  FROM `bigquery-public-data.thelook_ecommerce.events`
  WHERE created_at >= TIMESTAMP_SUB(CURRENT_TIMESTAMP(), INTERVAL 365 DAY)
  GROUP BY session_id
)

SELECT COUNT(*)            AS sessions,
       SUM(viewed_product) AS product_views,
       SUM(added_to_cart)  AS carts,
       SUM(purchased)      AS purchases,
       ROUND(100 * SAFE_DIVIDE(SUM(added_to_cart), SUM(viewed_product)), 1) AS view_to_cart_pct,
       ROUND(100 * SAFE_DIVIDE(SUM(purchased),     SUM(added_to_cart)),  1) AS cart_to_purchase_pct
FROM s;

-- Result: 136,123 product views → 104,794 carts → 73,119 purchases.
-- 77% of viewers add to cart. Only 70% of those buy.
-- The expensive leak is the second step, not the first.
