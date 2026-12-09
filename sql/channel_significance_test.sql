-- Two-proportion z-test across EVERY pair of channels.
--
-- The channels sheet shows conversion between 53.2% and 53.9%. Small gaps,
-- but gaps. Before telling anyone to move budget, test whether they're real.
--
-- Five channels gives ten pairs. The self-join condition a < b returns each
-- unordered pair exactly once and never compares a channel with itself.

WITH s AS (
  SELECT session_id,
         ANY_VALUE(traffic_source)              AS traffic_source,
         MAX(IF(event_type = 'purchase', 1, 0)) AS purchased
  FROM `bigquery-public-data.thelook_ecommerce.events`
  WHERE created_at >= TIMESTAMP_SUB(CURRENT_TIMESTAMP(), INTERVAL 365 DAY)
  GROUP BY session_id
),

g AS (                                        -- n = sessions, x = purchases, p = conversion rate
  SELECT traffic_source,
         COUNT(*)                  AS n,
         SUM(purchased)            AS x,
         SUM(purchased) / COUNT(*) AS p
  FROM s
  GROUP BY traffic_source
),

pairs AS (
  SELECT a.traffic_source AS channel_a,
         b.traffic_source AS channel_b,
         a.p AS p_a, a.n AS n_a,
         b.p AS p_b, b.n AS n_b,
         (a.x + b.x) / (a.n + b.n) AS p_pool   -- the two channels combined
  FROM g a
  JOIN g b ON a.traffic_source < b.traffic_source
),

z AS (
  SELECT *,
         (p_a - p_b) / SQRT(p_pool * (1 - p_pool) * (1/n_a + 1/n_b)) AS z_score
  FROM pairs
)

SELECT channel_a,
       channel_b,
       ROUND(100 * p_a, 2)         AS conv_a_pct,
       ROUND(100 * p_b, 2)         AS conv_b_pct,
       ROUND(100 * (p_a - p_b), 2) AS gap_pct_points,
       ROUND(z_score, 2)           AS z_score,
       IF(ABS(z_score) > 1.96, 'significant', 'not significant') AS verdict
FROM z
ORDER BY ABS(z_score) DESC;                   -- strongest evidence of a difference first

-- Reading it: |z| above 1.96 means the gap would show up by chance less than
-- 5% of the time. Below that, it's noise.
--
-- One caution. Running ten tests at 5% each means roughly a 40% chance that
-- at least one comes back "significant" purely by luck. If any pair does
-- cross 1.96, apply a Bonferroni correction before believing it: divide the
-- threshold by the number of tests (0.05 / 10 = 0.005), which raises the
-- bar from |z| > 1.96 to |z| > 2.81.
