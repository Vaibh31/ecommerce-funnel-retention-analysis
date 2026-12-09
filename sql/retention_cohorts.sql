-- Cohort retention: of the customers who first ordered in month X,
-- what share came back in month X+1, X+2, X+3 and X+6?
--
-- The IF() guards exist because a month that hasn't finished yet would
-- otherwise report 0.0% and look like retention collapsing. NULL is honest;
-- zero is a false claim.

WITH o AS (
  SELECT user_id,
         DATE_TRUNC(DATE(created_at), MONTH) AS order_month,
         MIN(DATE_TRUNC(DATE(created_at), MONTH))
             OVER (PARTITION BY user_id)      AS cohort_month   -- each customer's first order month
  FROM `bigquery-public-data.thelook_ecommerce.orders`
  WHERE status NOT IN ('Cancelled', 'Returned')
),

a AS (
  SELECT DISTINCT user_id, cohort_month,                        -- DISTINCT so three orders in one
         DATE_DIFF(order_month, cohort_month, MONTH) AS month_n -- month count as one returning customer
  FROM o
)

SELECT cohort_month,
       COUNTIF(month_n = 0) AS new_customers,                   -- cohort size

       IF(DATE_ADD(cohort_month, INTERVAL 1 MONTH) < DATE_TRUNC(CURRENT_DATE(), MONTH),
          ROUND(100 * COUNTIF(month_n = 1) / COUNTIF(month_n = 0), 1), NULL) AS m1_pct,

       IF(DATE_ADD(cohort_month, INTERVAL 2 MONTH) < DATE_TRUNC(CURRENT_DATE(), MONTH),
          ROUND(100 * COUNTIF(month_n = 2) / COUNTIF(month_n = 0), 1), NULL) AS m2_pct,

       IF(DATE_ADD(cohort_month, INTERVAL 3 MONTH) < DATE_TRUNC(CURRENT_DATE(), MONTH),
          ROUND(100 * COUNTIF(month_n = 3) / COUNTIF(month_n = 0), 1), NULL) AS m3_pct,

       IF(DATE_ADD(cohort_month, INTERVAL 6 MONTH) < DATE_TRUNC(CURRENT_DATE(), MONTH),
          ROUND(100 * COUNTIF(month_n = 6) / COUNTIF(month_n = 0), 1), NULL) AS m6_pct

FROM a
WHERE cohort_month >= DATE_SUB(DATE_TRUNC(CURRENT_DATE(), MONTH), INTERVAL 12 MONTH)
GROUP BY cohort_month
ORDER BY cohort_month;
