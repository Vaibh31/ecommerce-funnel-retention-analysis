-- Traffic and conversion split by acquisition channel. Trailing 365 days.
--
-- Answers two separate questions that are easy to confuse:
--   sessions                -> how big is this channel (its share of traffic)
--   overall_conversion_pct  -> how well does this channel convert (its own rate)
-- The first adds to 100% across channels. The second does not, and shouldn't.

WITH s AS (
  SELECT session_id,
         ANY_VALUE(traffic_source)              AS traffic_source,
         MAX(IF(event_type = 'cart',     1, 0)) AS added_to_cart,
         MAX(IF(event_type = 'purchase', 1, 0)) AS purchased
  FROM `bigquery-public-data.thelook_ecommerce.events`
  WHERE created_at >= TIMESTAMP_SUB(CURRENT_TIMESTAMP(), INTERVAL 365 DAY)
  GROUP BY session_id
)

SELECT traffic_source,
       COUNT(*)        AS sessions,
       SUM(purchased)  AS purchases,
       ROUND(100 * SAFE_DIVIDE(SUM(added_to_cart), COUNT(*)),           1) AS view_to_cart_pct,
       ROUND(100 * SAFE_DIVIDE(SUM(purchased),     SUM(added_to_cart)), 1) AS cart_to_purchase_pct,
       ROUND(100 * SAFE_DIVIDE(SUM(purchased),     COUNT(*)),           1) AS overall_conversion_pct
FROM s
GROUP BY traffic_source
ORDER BY overall_conversion_pct DESC;

-- Result: Email 61,128 sessions (45% of traffic), Adwords 41,046 (30%),
-- YouTube 13,693 (10%), Facebook 13,556 (10%), Organic 6,836 (5%).
--
-- But conversion lands between 53.2% and 53.9% for every one of them.
-- Channel size varies enormously; channel quality doesn't vary at all.
-- See channel_significance_test.sql for whether those gaps mean anything.
