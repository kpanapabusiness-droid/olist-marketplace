# Olist Marketplace: Commercial and Delivery Performance

An end-to-end analysis of 96,000+ orders from Olist, a Brazilian e-commerce marketplace. Raw CSVs are loaded into PostgreSQL, shaped into analytical views in SQL, modelled in Power BI with a date table and DAX measures, and reported on two dashboard pages.

**The headline:** late deliveries are what hurt customer ratings. Orders that arrive early average 4.30 stars. Orders that arrive 8+ days late average 1.70. The score falls at every step in between.

![Commercial page](screenshots/page1_commercial.png)

![Operations page](screenshots/page2_operations.png)

---

## Questions this answers

1. How is revenue growing, and when does it spike?
2. How concentrated is revenue across product categories and states?
3. How reliable is delivery, and has it changed over time?
4. Does delivery timing affect what customers think of their order?

## Key findings

**Commercial**

- **13.18M in revenue across 96,211 delivered orders**, average order value 137.00 (Brazilian reais, item price excluding freight).
- **November 2017 is the biggest month: 7,289 orders vs 4,478 in October.** That is Black Friday. Revenue then settles at just under 1M a month through 2018.
- **The top 5 categories bring in 39.9% of revenue**, and the top two are accelerating: health_beauty grew 210% and watches_gifts 242% in Jan to Aug 2018 vs the same months of 2017.
- **São Paulo alone accounts for 38.4% of revenue**, almost three times the next state (Rio de Janeiro).

**Delivery and customer experience**

- **93.2% of orders arrive on or before the estimated date.** Average delivery takes 12.5 days, and the average delivered order beats its estimate by 11.8 days.
- **Review scores fall at every step of lateness:**

| Delivery timing | Orders | Avg review |
|---|---|---|
| Early | 87,902 | 4.30 |
| On the day | 1,280 | 4.04 |
| 1 to 3 days late | 1,851 | 3.29 |
| 4 to 7 days late | 1,748 | 2.11 |
| 8+ days late | 2,779 | 1.70 |

- **On-time delivery dropped to 87.6% in November 2017**, the same month as the Black Friday order spike. The two pages connect: more orders, then later deliveries, then lower ratings.
- **On-time delivery hit its low of 81% in March 2018**, with no matching jump in orders. The cause can't be identified from this dataset, so it is flagged as an open question rather than explained.

## Caveats

- **Delivery timing and review score are associated, not proven to be cause and effect.** The pattern is strong, consistent, and has an obvious mechanism, but this is observational data. Late deliveries may cluster in remote states or bulky categories that also rate differently.
- **Revenue is item price only**, excluding freight, and covers delivered orders only.
- **January 2017 is a ramp-up month** (750 orders), so February's +109.5% month-on-month growth is a small-base effect, not a real doubling.

---

## How it's built

**Stack:** PostgreSQL + pgAdmin (load and transform) → Power BI Desktop (model, DAX, report)

### 1. Load (`01_create_tables.sql`, `02_load_data.sql`)

Nine Olist CSVs are loaded into PostgreSQL tables with `COPY`, then checked against the expected row counts.

### 2. Transform (`03_views.sql`)

Five views do the heavy lifting in SQL, so Power BI only receives clean, analysis-ready tables. All views share the same scope: delivered orders purchased January 2017 to August 2018, with revenue defined as `SUM(price)`.

| View | Grain | What it provides |
|---|---|---|
| `vw_monthly_revenue` | One row per month | Revenue, order count, month-on-month change (`LAG` window function) |
| `vw_category_performance` | One row per category | Revenue split Jan to Aug 2017 vs Jan to Aug 2018 for a like-for-like growth rate |
| `vw_state_revenue` | One row per state | Revenue, orders, share of total (`SUM() OVER ()`) |
| `vw_delivery_performance` | One row per order | Delivery days, days vs estimate, on-time flag |
| `vw_reviews_vs_delivery` | One row per lateness bucket | Order count and average review score per bucket (built on the delivery view) |

Techniques used: CTEs, window functions (`LAG`, `SUM() OVER ()`), conditional aggregation, `NULLIF` to guard divide-by-zero, `COUNT(DISTINCT)` to keep order grain after joining to item-level data, and a CTE that collapses 551 duplicate reviews (99,224 review rows to 98,673 orders) before joining.

On-time is measured by calendar date, not timestamp. Comparing raw timestamps would wrongly mark 1,291 orders delivered on their estimated day as late, pushing the late rate from 6.8% to about 8.1%.

### 3. Model (Power BI)

- Views imported in Import mode. Auto date/time and relationship autodetect turned off.
- A DAX date table (Jan 2017 to Aug 2018), marked as the date table, related one-to-many (single direction) to the monthly and delivery views.
- All measures live in a dedicated `_Measures` table.

| Measure | Approach |
|---|---|
| Total Revenue, Total Orders | `SUM` |
| AOV | `DIVIDE([Total Revenue], [Total Orders])`, built from the other two measures |
| On-Time Rate | `AVERAGE` of the 1/0 on-time flag |
| Avg Delivery Days | `AVERAGE` |
| Avg Review Score | Weighted by orders with `SUMX`. A plain average of the five bucket scores would give about 3.09 instead of the correct 4.16 |
| Top 5 Category Share | `SUMX` over `TOPN(5, ...)` divided by total revenue |

### 4. Validation

Every number was reconciled before it went on a page:

- Revenue matches across the monthly, category and delivery views: **13,181,027.13**.
- Order counts reconcile: 96,211 in the monthly view vs 96,203 in the delivery view. The gap of 8 is delivered orders with no recorded delivery date. The delivery view needs that date, so it excludes them. AOV divides by 96,211 so revenue and orders cover the same set.
- Every DAX measure was checked in DAX query view against the SQL answer key.
- The delivery buckets sum to 96,203, and early plus on-the-day matches the 93.2% on-time rate.

---

## Run it yourself

1. Download the dataset from Kaggle: [Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce). The raw data isn't stored in this repo.
2. Create a PostgreSQL database called `olist`.
3. Run `01_create_tables.sql`, then `02_load_data.sql` (update the file paths to wherever you saved the CSVs), then `03_views.sql`.
4. Open `olist_dashboard.pbix` in Power BI Desktop and point the data source at your local database (Transform data → Data source settings).

## Repo contents

```
01_create_tables.sql     Table definitions for the nine source CSVs
02_load_data.sql         COPY commands and row-count checks
03_views.sql             The five analytical views
olist_dashboard.pbix     Power BI report (model, measures, two pages)
screenshots/             Dashboard images used above
```

---

Built by Keanu Panapa · [GitHub](https://github.com/kpanapabusiness-droid)
