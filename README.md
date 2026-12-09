# E-commerce Funnel & Retention Analysis

Where an online store loses customers, what it costs, and whether the obvious fix is the right one.

**[Live dashboard →](https://public.tableau.com/app/profile/vaibhavi.tikke1042/viz/E-commerceFunnelRetentionAnalysis/Dashboard)**

Built with BigQuery SQL and Tableau.

---

## The question

An online store converts a fraction of its visitors. The usual instinct is to blame the traffic: wrong channels, wrong audience, buy better ads. I wanted to find out whether that was true here, and if it wasn't, where the money was actually leaking.

## Data

`bigquery-public-data.thelook_ecommerce` — a public synthetic dataset of an online clothing retailer. Orders, order items, users and web events.

It's generated data, not a real business. I used it because it has genuine funnel and cohort structure to work with. Every conclusion below should be read as "this is what the method found", not "this is how retail works".

## What I found

**Checkout is the leak, not acquisition.**

| Stage | Sessions |
|---|---|
| Product views | 136,123 |
| Carts | 104,794 |
| Purchases | 73,119 |

77% of people who view a product add it to a cart. Only 70% of those buy. That second step loses 31,675 people who had already chosen something.

**It's worth real money.**

Average order value is $86.94. Across twelve months, 31,659 carts were abandoned. Recovering 5% of them — one in twenty — is **$137,619 a year**.

5% is a deliberately conservative assumption rather than a measured rate. It scales linearly if the real figure is higher.

**It's already improving.**

Cart-to-purchase conversion rose from 50% to 75% over two years. The 30% abandonment figure is the twelve-month average; the current rate is closer to 25%. Whatever has been done to checkout is working, and there's still headroom.

**Channel mix is not the problem.**

Email brings 45% of traffic, Adwords 30%, the rest smaller. But every channel converts within one point of the others, between 52.9% and 53.6%.

The gaps looked like something, so I tested rather than assumed. A two-proportion z-test across **all ten pairs** of channels: the largest came back at **z = 1.28**, against a 1.96 threshold. None of them hold, so I left the differences out of the report.

Testing every pair rather than one matters here. Ten tests at 5% each would produce a false positive roughly 40% of the time, so if any pair had crossed 1.96 it would have needed a Bonferroni correction before being believed. Nothing did.

Worth flagging: five channels converting that closely is itself suspicious. Real channels differ — warm email lists don't behave like cold display traffic. This is most likely the synthetic generator not modelling channel differences at all. The method stands; the conclusion is about the dataset.

**Repeat purchase is low but climbing fast.**

Grouping customers by the month of their first order and following each group forward:

| Cohort | M1 | M2 | M3 | M6 |
|---|---|---|---|---|
| Dec 2025 | 3.7% | 2.7% | 2.0% | 2.3% |
| Mar 2026 | 3.5% | 3.8% | 3.3% | 3.9% |
| Jun 2026 | 4.4% | 5.8% | 4.8% | — |
| Aug 2026 | 6.4% | 7.1% | 6.9% | — |
| Oct 2026 | 9.9% | — | — | — |

First-month repeat purchase went from 3.7% to 9.9% across the year, close to a tripling.

A single blended repeat rate would have hidden this completely. That's the argument for cohorts over one headline number.

Reading across a row rather than down a column: the rates stay flat from month 1 to month 6 instead of decaying. Real retention curves almost always decay, so this is probably the generator again — but it does change the recommendation. With no window where repeat buying concentrates, there's no moment to target. You have to lift the whole level.

## Recommendation

Simplify checkout, and launch a standing post-purchase email flow rather than a timed campaign. Email is already the largest channel, so the list is there.

Channel rebalancing would be wasted effort.

## A bug I found and fixed

The first version of the retention query reported **0.0%** for months that hadn't finished yet.

It looked like retention collapsing to nothing in recent cohorts. It wasn't — the data simply didn't exist. The November 2026 cohort's "month 1" is December 2026, and December was nine days old when the query ran.

Zero says *nobody came back*. Blank says *we can't know yet*. Only one of those was true.

The fix wraps each column in a check that the month being measured has actually finished, returning `NULL` otherwise:

```sql
IF(DATE_ADD(cohort_month, INTERVAL 1 MONTH) < DATE_TRUNC(CURRENT_DATE(), MONTH),
   ROUND(100 * COUNTIF(month_n = 1) / COUNTIF(month_n = 0), 1), NULL) AS m1_pct
```

The corrected finding came out stronger than the wrong one.

## Limitations

- Synthetic data. Channel parity and flat retention curves are both likely artifacts of the generator rather than findings about retail.
- No cost data, so channels can't be ranked on efficiency. Cost per acquisition would be the first thing to add against real data.
- The 5% cart recovery rate is an assumption, not a measurement.
- The analysis shows checkout conversion improved but not *why*. That needs release dates or site change logs lined up against the curve.

## Repo contents

```
sql/
  funnel.sql                       product views → carts → purchases
  channels.sql                     traffic share and conversion by source
  channel_significance_test.sql    two-proportion z-test across all ten channel pairs
  checkout_trend.sql               monthly cart-to-purchase rate
  kpis.sql                         AOV, abandoned carts, recovery value
  retention_cohorts.sql            cohort retention, with the incomplete-month guard
README.md
```

## A note on dates

Every query uses a rolling window — "the last 365 days from today", "the last 12 months". Run them on a different day and the numbers shift slightly as days enter and leave the window.

The figures above and in the dashboard are a snapshot taken on **9 December 2026**. Re-running the SQL will give close but not identical results, which is expected rather than a discrepancy.

## Tools

BigQuery (SQL) · Tableau Public · two-proportion z-test
