-- Databricks notebook source
SELECT*
FROM data_analytics_catalog.data_analytics_schema.dim_customer;

-- COMMAND ----------

 SELECT
  COUNT(*) AS total_rows,
  SUM(CASE WHEN customer_key IS NULL THEN 1 ELSE 0 END) AS null_customer_key,
  SUM(CASE WHEN email_hash IS NULL THEN 1 ELSE 0 END) AS null_email,
  SUM(CASE WHEN province IS NULL THEN 1 ELSE 0 END) AS null_province,
  SUM(CASE WHEN age_band IS NULL THEN 1 ELSE 0 END) AS null_age_band,
  SUM(CASE WHEN tier IS NULL THEN 1 ELSE 0 END) AS null_tier,
  SUM(CASE WHEN tier_valid_from IS NULL THEN 1 ELSE 0 END) AS null_valid_from,
  SUM(CASE WHEN tier_valid_to IS NULL THEN 1 ELSE 0 END) AS null_valid_to,
  SUM(CASE WHEN is_current_tier IS NULL THEN 1 ELSE 0 END) AS null_is_current,
  SUM(CASE WHEN join_date IS NULL THEN 1 ELSE 0 END) AS null_join_date,
  SUM(CASE WHEN is_active IS NULL THEN 1 ELSE 0 END) AS null_is_active
FROM data_analytics_catalog.data_analytics_schema.dim_customer;

-- COMMAND ----------

SELECT customer_key, tier, tier_valid_from, tier_valid_to, is_current_tier, COUNT(*) AS dup_count
FROM data_analytics_catalog.data_analytics_schema.dim_customer
GROUP BY customer_key, tier, tier_valid_from, tier_valid_to, is_current_tier
HAVING COUNT(*) > 1;

-- COMMAND ----------

 -- a) More than 1 current tier per customer? Should be 0 rows
SELECT customer_key, COUNT(*) AS num_current
FROM data_analytics_catalog.data_analytics_schema.dim_customer
WHERE is_current_tier = true
GROUP BY customer_key
HAVING COUNT(*) > 1;

-- b) Same customer starting same tier twice on same date? Should be 0 rows
SELECT customer_key, tier_valid_from, COUNT(*) AS dup_start
FROM data_analytics_catalog.data_analytics_schema.dim_customer
GROUP BY customer_key, tier_valid_from
HAVING COUNT(*) > 1;

-- COMMAND ----------

SELECT*
FROM data_analytics_catalog.data_analytics_schema.dim_date;

-- COMMAND ----------

SELECT*
FROM data_analytics_catalog.data_analytics_schema.dim_product;

-- COMMAND ----------

SELECT*
FROM data_analytics_catalog.data_analytics_schema.dim_store;

-- COMMAND ----------

SELECT*
FROM data_analytics_catalog.data_analytics_schema.fact_campaign_audience;

-- COMMAND ----------

 SELECT
  audience_group,
  COUNT(*) AS total,
  SUM(CASE WHEN sent_date IS NULL THEN 1 ELSE 0 END) AS null_sent_date,
  SUM(CASE WHEN sent_date IS NOT NULL THEN 1 ELSE 0 END) AS has_sent_date
FROM data_analytics_catalog.data_analytics_schema.fact_campaign_audience
GROUP BY audience_group;


-- COMMAND ----------

SELECT*
FROM data_analytics_catalog.data_analytics_schema.fact_sales_line;

-- COMMAND ----------

 -----Checking for missing values
 SELECT
    COUNT(*) AS total_records,

    SUM(CASE
        WHEN net_amount IS NULL THEN 1
        ELSE 0
    END) AS missing_net_amount,

    SUM(CASE
        WHEN transaction_id IS NULL THEN 1
        ELSE 0
    END) AS missing_transaction_id

FROM data_analytics_catalog.data_analytics_schema.fact_sales_line;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Total records for fact sales line table =315182

-- COMMAND ----------

--Checking for duplicates 

SELECT
    transaction_id,
    product_key,
    COUNT(*) AS duplicate_count

FROM data_analytics_catalog.data_analytics_schema.fact_sales_line

GROUP BY
    transaction_id,
    product_key

HAVING COUNT(*) > 1;

-- COMMAND ----------

SELECT*
FROM data_analytics_catalog.data_analytics_schema.fact_sales_line
WHERE transaction_id IN ('T00067609', 'T00012938', 'T00054928')
ORDER BY transaction_id, product_key;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ##T00067609 + P00295= Duplicate; drop one line

-- COMMAND ----------

--deleting
SELECT *
FROM (
  SELECT *,
    ROW_NUMBER() OVER (
      PARTITION BY transaction_id, product_key, quantity, gross_amount, discount_amount, dispensing_fee, net_amount
      ORDER BY sales_line_key
    ) AS rn
  FROM data_analytics_catalog.data_analytics_schema.fact_sales_line
  WHERE transaction_id = 'T00067609'
    AND product_key = 'P00295'
)
WHERE rn > 1;




-- COMMAND ----------

 DELETE FROM data_analytics_catalog.data_analytics_schema.fact_sales_line
WHERE sales_line_key IN (
  SELECT sales_line_key
  FROM (
    SELECT sales_line_key,
      ROW_NUMBER() OVER (
        PARTITION BY transaction_id, product_key, quantity, gross_amount, discount_amount, dispensing_fee, net_amount
        ORDER BY sales_line_key
      ) AS rn
    FROM data_analytics_catalog.data_analytics_schema.fact_sales_line
    WHERE transaction_id = 'T00067609'
      AND product_key = 'P00295'
  )
  WHERE rn > 1
);

-- COMMAND ----------

 --Confirming the deletion
 SELECT * FROM data_analytics_catalog.data_analytics_schema.fact_sales_line
WHERE transaction_id = 'T00067609' AND product_key = 'P00295';

-- COMMAND ----------

-- DBTITLE 1,Restore Deleted Row Note
-- MAGIC %md
-- MAGIC ### Restoring the deleted row
-- MAGIC On 2026-12-01 the deleted duplicate row (`L00005520`) was restored. Time travel (`VERSION AS OF 0`) was blocked by the 168-hour deleted-file retention, so the row was re-inserted with its original key and values — identical to the kept row `L00005091` on all business columns. Idempotent: safe to re-run.

-- COMMAND ----------

-- DBTITLE 1,Restore Deleted Row SQL
-- Restore deleted duplicate row L00005520 (deleted in the cell above) via idempotent MERGE
MERGE INTO data_analytics_catalog.data_analytics_schema.fact_sales_line AS t
USING (SELECT 'L00005520' AS sales_line_key) AS s
ON t.sales_line_key = s.sales_line_key
WHEN NOT MATCHED THEN
INSERT (sales_line_key, transaction_id, date_key, store_key, customer_key, product_key,
        quantity, gross_amount, discount_amount, discount_funder, dispensing_fee, net_amount)
VALUES ('L00005520', 'T00067609', DATE'2025-01-10', 'S009', 'C003079', 'P00295',
        1, 464.18, 0, NULL, 182.22, 646.4)

-- COMMAND ----------

SELECT*
FROM data_analytics_catalog.data_analytics_schema.mkt_category_month;

-- COMMAND ----------

SELECT*
FROM data_analytics_catalog.data_analytics_schema.product_cost_greg_3;

-- COMMAND ----------

SELECT*
FROM data_analytics_catalog.data_analytics_schema.legacy_report_figures;

-- COMMAND ----------

SELECT*
FROM data_analytics_catalog.data_analytics_schema.legacy_reports;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Answer Questions by Joining Tables

-- COMMAND ----------

-- DBTITLE 1,Set default catalog and schema
-- Set defaults so tables can be referenced by short name (e.g. dim_product)
USE data_analytics_catalog.data_analytics_schema

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ##Question 1:Net sales by category and fiscal period 

-- COMMAND ----------

SELECT
  p.category,
  d.fiscal_period,
  SUM(f.net_amount) AS net_amount
FROM fact_sales_line f
JOIN dim_product p ON f.product_key = p.product_key
JOIN dim_date d ON f.date_key = d.date_key
GROUP BY p.category, d.fiscal_period

-- COMMAND ----------

 CREATE OR REPLACE VIEW q1_net_sales AS

SELECT
    p.category,
    d.fiscal_year,
    d.fiscal_period,

    ROUND(SUM(f.net_amount), 2) AS net_sales

FROM data_analytics_catalog.data_analytics_schema.fact_sales_line f

JOIN data_analytics_catalog.data_analytics_schema.dim_product p
    ON f.product_key = p.product_key

JOIN data_analytics_catalog.data_analytics_schema.dim_date d
    ON f.date_key = d.date_key

WHERE d.fiscal_year IN (2026, 2027)

GROUP BY
    p.category,
    d.fiscal_year,
    d.fiscal_period;

-- COMMAND ----------

 SELECT *
FROM q1_net_sales
ORDER BY fiscal_year, fiscal_period, category;

-- COMMAND ----------

-- DBTITLE 1,Category totals per fiscal year
-- Total net sales for each category per fiscal year (sum across fiscal periods)
SELECT
    category,
    fiscal_year,
    ROUND(SUM(net_sales), 2) AS total_net_sales
FROM q1_net_sales
GROUP BY category, fiscal_year
ORDER BY fiscal_year, total_net_sales DESC;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Question 2: Wellness Club members and annual spend 

-- COMMAND ----------

 FROM fact_sales_line f
JOIN dim_customer c 
  ON f.customer_key = c.customer_key
  AND f.date_key BETWEEN c.tier_valid_from AND c.tier_valid_to
JOIN dim_date d ON f.date_key = d.date_key
-- WHERE c.tier = 'Wellness Club' -- check exact tier value
-- GROUP BY c.customer_key, YEAR

-- COMMAND ----------

SELECT tier, COUNT(*) AS rows
FROM dim_customer
GROUP BY tier;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Part A: Calculate total active members

-- COMMAND ----------

 CREATE OR REPLACE VIEW q2_member_count AS

SELECT
    COUNT(DISTINCT customer_key) AS total_members

FROM data_analytics_catalog.data_analytics_schema.dim_customer

WHERE is_current_tier = TRUE
AND customer_key IS NOT NULL;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC To see the breakdown by tier:

-- COMMAND ----------

-- DBTITLE 1,Members by tier with total
--How many members per tier, including the combined total?

SELECT
    COALESCE(tier, 'Total') AS tier,
    COUNT(DISTINCT customer_key) AS num_members
FROM data_analytics_catalog.data_analytics_schema.dim_customer
WHERE is_current_tier = true
GROUP BY GROUPING SETS ((tier), ())
ORDER BY CASE WHEN tier = 'Total' THEN 1 ELSE 0 END, num_members DESC;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Part B: Calculate annual member spending

-- COMMAND ----------

 CREATE OR REPLACE VIEW q2_annual_member_spend AS

SELECT
    d.fiscal_year,

    COUNT(DISTINCT f.customer_key) AS purchasing_members,

    ROUND(SUM(f.net_amount), 2) AS total_member_spend,

    ROUND(
        SUM(f.net_amount) /
        NULLIF(COUNT(DISTINCT f.customer_key), 0),
        2
    ) AS avg_spend_per_purchasing_member

FROM data_analytics_catalog.data_analytics_schema.fact_sales_line f

JOIN data_analytics_catalog.data_analytics_schema.dim_date d
    ON f.date_key = d.date_key

WHERE f.customer_key IS NOT NULL

GROUP BY d.fiscal_year;

-- COMMAND ----------

 SELECT *
FROM q2_annual_member_spend
ORDER BY fiscal_year;

-- COMMAND ----------

-- DBTITLE 1,Average spend across all current members
-- Average annual spend across ALL current members (6,240), including non-purchasers.
WITH current_members AS (
    SELECT COUNT(DISTINCT customer_key) AS all_current_members
    FROM data_analytics_catalog.data_analytics_schema.dim_customer
    WHERE is_current_tier = true
)
SELECT
    s.fiscal_year,
    s.purchasing_members,
    c.all_current_members,
    s.total_member_spend,
    ROUND(s.total_member_spend / c.all_current_members, 2) AS avg_spend_per_all_current_members,
    ROUND(s.purchasing_members * 100.0 / c.all_current_members, 1) AS pct_of_members_purchasing
FROM q2_annual_member_spend s
CROSS JOIN current_members c
ORDER BY s.fiscal_year;

-- COMMAND ----------

 SELECT
  f.customer_key,
  SUM(f.net_amount) AS total_spend_2026
FROM fact_sales_line f
JOIN dim_customer c
  ON f.customer_key = c.customer_key
  AND f.date_key BETWEEN c.tier_valid_from AND c.tier_valid_to
JOIN dim_date d ON f.date_key = d.date_key
WHERE c.tier = 'Platinum'
  AND d.fiscal_year = 2026
GROUP BY f.customer_key
ORDER BY total_spend_2026 DESC
LIMIT 10;

-- COMMAND ----------

 --checking median compared to average
 SELECT
  d.fiscal_year,
  COUNT(DISTINCT f.customer_key) AS members,
  ROUND(SUM(f.net_amount), 2) AS total_spend,
  ROUND(SUM(f.net_amount) / COUNT(DISTINCT f.customer_key), 2) AS avg_spend,
  ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY f.net_amount), 2) AS median_line_value
FROM fact_sales_line f
JOIN dim_customer c
  ON f.customer_key = c.customer_key
  AND f.date_key BETWEEN c.tier_valid_from AND c.tier_valid_to
JOIN dim_date d ON f.date_key = d.date_key
WHERE c.tier = 'Platinum'
GROUP BY d.fiscal_year
ORDER BY d.fiscal_year;

-- COMMAND ----------

 SELECT
  d.fiscal_year,
  COUNT(DISTINCT f.customer_key) AS members,
  COUNT(*) AS num_lines,
  ROUND(COUNT(*) * 1.0 / COUNT(DISTINCT f.customer_key), 1) AS lines_per_member,
  ROUND(SUM(f.net_amount), 2) AS total_spend
FROM fact_sales_line f
JOIN dim_customer c
  ON f.customer_key = c.customer_key
  AND f.date_key BETWEEN c.tier_valid_from AND c.tier_valid_to
JOIN dim_date d ON f.date_key = d.date_key
WHERE c.tier = 'Platinum'
GROUP BY d.fiscal_year
ORDER BY d.fiscal_year;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ###Platinum FY2026 spike was *frequency-driven, not price-driven*. Platinum members didn't buy more expensive items - median transaction stayed ~R900. They just bought far more often: 65.9 lines per member in FY2026 vs 14.3 in FY2025. In FY2027 frequency fell back to 32.7, and total spend fell with it.
-- MAGIC

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ##Question 3:Sales growth: price versus volume

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Part A: Calculate monthly sales, quantity and average selling price

-- COMMAND ----------

 CREATE OR REPLACE VIEW q3_monthly_sales AS

SELECT
    p.category,
    s.store_name,

    DATE_TRUNC('MONTH', d.date_key) AS sales_month,

    SUM(f.quantity) AS total_quantity,

    SUM(f.net_amount) AS net_sales,

    SUM(f.net_amount) /
        NULLIF(SUM(f.quantity), 0) AS average_net_price

FROM data_analytics_catalog.data_analytics_schema.fact_sales_line f

JOIN data_analytics_catalog.data_analytics_schema.dim_product p
    ON f.product_key = p.product_key

JOIN data_analytics_catalog.data_analytics_schema.dim_store s
    ON f.store_key = s.store_key

JOIN data_analytics_catalog.data_analytics_schema.dim_date d
    ON f.date_key = d.date_key

WHERE d.date_key >= ADD_MONTHS(
    (SELECT MAX(date_key)
     FROM data_analytics_catalog.data_analytics_schema.dim_date),
    -17
)

GROUP BY
    p.category,
    s.store_name,
    DATE_TRUNC('MONTH', d.date_key);

-- COMMAND ----------

SELECT *
FROM q3_monthly_sales;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Part B: Calculate price and volume growth
-- MAGIC
-- MAGIC We use LAG() to retrieve the previous month's figures

-- COMMAND ----------

 CREATE OR REPLACE VIEW q3_price_volume_growth AS

WITH monthly AS (

    SELECT *
    FROM q3_monthly_sales

),

previous_month AS (

    SELECT
        *,

        LAG(total_quantity) OVER (
            PARTITION BY category, store_name
            ORDER BY sales_month
        ) AS previous_quantity,

        LAG(net_sales) OVER (
            PARTITION BY category, store_name
            ORDER BY sales_month
        ) AS previous_sales,

        LAG(average_net_price) OVER (
            PARTITION BY category, store_name
            ORDER BY sales_month
        ) AS previous_price

    FROM monthly

)

SELECT
    category,
    store_name,
    sales_month,

    total_quantity,
    previous_quantity,

    net_sales,
    previous_sales,

    ROUND(average_net_price, 2) AS average_net_price,

    ROUND(previous_price, 2) AS previous_price,

    ROUND(
        (total_quantity - previous_quantity) * 100.0 /
        NULLIF(previous_quantity, 0),
        2
    ) AS volume_growth_pct,

    ROUND(
        (average_net_price - previous_price) * 100.0 /
        NULLIF(previous_price, 0),
        2
    ) AS price_growth_pct,

    ROUND(
        (average_net_price - previous_price) * previous_quantity,
        2
    ) AS price_effect,

    ROUND(
        (total_quantity - previous_quantity) * previous_price,
        2
    ) AS volume_effect,

    ROUND(
        (average_net_price - previous_price) *
        (total_quantity - previous_quantity),
        2
    ) AS interaction_effect

FROM previous_month;

-- COMMAND ----------

 SELECT *
FROM q3_price_volume_growth
ORDER BY sales_month, category, store_name;

--Revenue = Quantity \times Average\ Price

-- COMMAND ----------

-- DBTITLE 1,18-month net sales growth by category and store
-- Compare the first and last of the 18 historical months (Feb 2025 vs Jul 2026).
-- Change = price effect + volume effect + interaction effect.
WITH endpoints AS (
    SELECT *
    FROM q3_monthly_sales
    WHERE sales_month IN (
        (SELECT MIN(sales_month) FROM q3_monthly_sales),
        (SELECT MAX(sales_month) FROM q3_monthly_sales)
    )
),
pivoted AS (
    SELECT
        category,
        store_name,
        MAX(CASE WHEN sales_month = (SELECT MIN(sales_month) FROM q3_monthly_sales)
                 THEN total_quantity END) AS start_quantity,
        MAX(CASE WHEN sales_month = (SELECT MAX(sales_month) FROM q3_monthly_sales)
                 THEN total_quantity END) AS end_quantity,
        MAX(CASE WHEN sales_month = (SELECT MIN(sales_month) FROM q3_monthly_sales)
                 THEN net_sales END) AS start_sales,
        MAX(CASE WHEN sales_month = (SELECT MAX(sales_month) FROM q3_monthly_sales)
                 THEN net_sales END) AS end_sales,
        MAX(CASE WHEN sales_month = (SELECT MIN(sales_month) FROM q3_monthly_sales)
                 THEN average_net_price END) AS start_price,
        MAX(CASE WHEN sales_month = (SELECT MAX(sales_month) FROM q3_monthly_sales)
                 THEN average_net_price END) AS end_price
    FROM endpoints
    GROUP BY category, store_name
),
decomposed AS (
    SELECT
        *,
        end_quantity - start_quantity AS quantity_change,
        end_sales - start_sales AS sales_change,
        (end_price - start_price) * start_quantity AS price_effect,
        (end_quantity - start_quantity) * start_price AS volume_effect,
        (end_price - start_price) * (end_quantity - start_quantity) AS interaction_effect
    FROM pivoted
)
SELECT
    category,
    store_name,
    ROUND(start_sales, 2) AS feb_2025_net_sales,
    ROUND(end_sales, 2) AS jul_2026_net_sales,
    ROUND(sales_change, 2) AS net_sales_change,
    ROUND(sales_change * 100.0 / NULLIF(start_sales, 0), 2) AS net_sales_growth_pct,
    ROUND(quantity_change, 2) AS quantity_change,
    ROUND(start_quantity * 100.0 * (end_price - start_price) / NULLIF(start_sales, 0), 2) AS price_growth_pct,
    ROUND(end_quantity * 100.0 / NULLIF(start_quantity, 0) - 100.0, 2) AS volume_growth_pct,
    ROUND(price_effect, 2) AS price_effect,
    ROUND(volume_effect, 2) AS volume_effect,
    ROUND(interaction_effect, 2) AS interaction_effect,
    CASE
        WHEN ABS(price_effect) > ABS(volume_effect)
         AND ABS(price_effect) > ABS(interaction_effect) THEN 'Price'
        WHEN ABS(volume_effect) > ABS(price_effect)
         AND ABS(volume_effect) > ABS(interaction_effect) THEN 'Volume'
        WHEN ABS(interaction_effect) > ABS(price_effect)
         AND ABS(interaction_effect) > ABS(volume_effect) THEN 'Interaction'
        ELSE 'No dominant effect'
    END AS largest_absolute_effect
FROM decomposed
ORDER BY net_sales_change DESC;

-- COMMAND ----------

-- DBTITLE 1,Cell 52 findings and caveat
-- MAGIC %md
-- MAGIC ### Cell 52 — findings
-- MAGIC
-- MAGIC The cell compares **February 2025 with July 2026** across 240 category–store combinations. Net sales fall from **R10,916,662 to R412,343**, a decline of **R9,616,900 (−88%)**. Of 240 combinations, **204 decline and none grow**; the remainder are flat/no sales at both endpoints.
-- MAGIC
-- MAGIC The decomposition attributes **−R9,632,059 to volume**, **+R377,517 to price**, and **−R360,588 to interaction**, reconciling exactly to the total change. Volume is therefore the largest contributor in the output. Beauty has the largest category decline (**−R2.67M**), followed by Dispensary (**−R2.43M**) and Front shop (**−R2.17M**).
-- MAGIC
-- MAGIC **Critical caveat:** this decline is an artifact of a truncated extract month. Sales data ends on **1 July 2026**, so July has only **one sale day** versus 28 in February. Monthly totals before July were stable-to-growing—from **R11.66M in January 2025 to R12.40M in June 2026**, peaking at **R14.81M in April 2026**. The apparent volume collapse therefore reflects missing days, not actual lost demand, and one-day average prices are not comparable with full-month averages. 

-- COMMAND ----------

 --Question 3 - Sales growth by category and store

SELECT
  p.category,
  s.store_name, -- check exact column, might be store_name / store
  d.fiscal_year,
  d.fiscal_period,
  ROUND(SUM(f.net_amount), 2) AS net_sales
FROM fact_sales_line f
JOIN dim_product p ON f.product_key = p.product_key
JOIN dim_store s ON f.store_key = s.store_key
JOIN dim_date d ON f.date_key = d.date_key
GROUP BY p.category, s.store_name, d.fiscal_year, d.fiscal_period
ORDER BY p.category, s.store_name, d.fiscal_year, d.fiscal_period;



-- COMMAND ----------

 WITH base AS (
  SELECT
    p.category,
    s.store_name,
    d.fiscal_year,
    d.fiscal_period,
    ROUND(SUM(f.net_amount), 2) AS net_sales
  FROM fact_sales_line f
  JOIN dim_product p ON f.product_key = p.product_key
  JOIN dim_store s ON f.store_key = s.store_key
  JOIN dim_date d ON f.date_key = d.date_key
  GROUP BY p.category, s.store_name, d.fiscal_year, d.fiscal_period
)
SELECT
  category,
  store_name,
  fiscal_year,
  fiscal_period,
  net_sales,
  LAG(net_sales) OVER (
    PARTITION BY category, store_name
    ORDER BY fiscal_year, fiscal_period
  ) AS prev_period_sales,
  ROUND(
    (net_sales - LAG(net_sales) OVER (
      PARTITION BY category, store_name
      ORDER BY fiscal_year, fiscal_period
    )) * 100.0 / NULLIF(LAG(net_sales) OVER (
      PARTITION BY category, store_name
      ORDER BY fiscal_year, fiscal_period
    ), 0)
  , 2) AS growth_pct
FROM base
ORDER BY category, store_name, fiscal_year, fiscal_period;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ### At store-category level, period-on-period growth is highly volatile. For example, Baby at Eastern Junction 038 ranged from -46.43% to +66.95% month-to-month, with no sustained trend. Yearly comparisons are not like-for-like because FY2025 is partial (P11-P12 only).

-- COMMAND ----------

-- DBTITLE 1,Cell 38
SELECT table_name
FROM information_schema.tables
WHERE table_schema = 'data_analytics_schema'
ORDER BY table_name;

-- COMMAND ----------

SELECT column_name, data_type
FROM information_schema.columns
WHERE table_name IN ('product_cost_greg_3', 'mkt_category_month', 'fact_sales_line', 'dim_product')
ORDER BY table_name, ordinal_position;

-- COMMAND ----------

 SELECT column_name, data_type
FROM information_schema.columns
WHERE table_name = 'product_cost_greg_3'
ORDER BY ordinal_position;



-- COMMAND ----------


SELECT column_name, data_type
FROM information_schema.columns
WHERE table_name = 'mkt_category_month'
ORDER BY ordinal_position;

-- COMMAND ----------

 -- 1. Does one product have multiple costs?
SELECT product_key, 
COUNT(*) AS num_rows, COUNT(DISTINCT cost_price) AS num_diff_costs
FROM product_cost_greg_3
GROUP BY product_key
HAVING COUNT(*) > 1
ORDER BY num_diff_costs DESC
LIMIT 10;



-- COMMAND ----------

 -- 2. Sample cost
SELECT *
FROM product_cost_greg_3 LIMIT 10;

-- COMMAND ----------

 -- 3. Sample marketing
SELECT * 
FROM mkt_category_month ORDER BY month, category LIMIT 20;

-- COMMAND ----------

--Need to see what the 2 rows are:
SELECT * FROM product_cost_greg_3
WHERE product_key IN ('P000113', 'P00086', 'P00097')
ORDER BY product_key, as_of;

-- COMMAND ----------

 SELECT 
  DATE_TRUNC('month', month) AS mkt_month,
  category,
  SUM(sales_value) AS mkt_sales
FROM mkt_category_month
GROUP BY 1, 2
ORDER BY 1, 2;

-- COMMAND ----------

 -- Your sales total per category (all stores, all time)
SELECT 
  p.category,
  ROUND(SUM(f.net_amount), 2) AS our_sales,
  COUNT(*) AS lines
FROM fact_sales_line f
JOIN dim_product p ON f.product_key = p.product_key
GROUP BY p.category
ORDER BY our_sales DESC;


-- COMMAND ----------

 --Question 4 Part 1: Most Profitable Categories
WITH latest_cost AS (
  SELECT product_key, cost_price
  FROM (
    SELECT 
      product_key,
      cost_price,
      ROW_NUMBER() OVER (PARTITION BY product_key ORDER BY as_of DESC) AS rn
    FROM product_cost_greg_3
  )
  WHERE rn = 1
)

SELECT
  p.category,
  COUNT(*) AS lines,
  ROUND(SUM(f.net_amount), 2) AS total_sales,
  ROUND(SUM(f.quantity * c.cost_price), 2) AS total_cost,
  ROUND(SUM(f.net_amount) - SUM(f.quantity * c.cost_price), 2) AS total_profit,
  ROUND((SUM(f.net_amount) - SUM(f.quantity * c.cost_price)) / NULLIF(SUM(f.net_amount), 0) * 100, 2) AS profit_margin_pct,
  COUNT(CASE WHEN c.cost_price IS NULL THEN 1 END) AS lines_with_no_cost
FROM fact_sales_line f
JOIN dim_product p ON f.product_key = p.product_key
LEFT JOIN latest_cost c ON f.product_key = c.product_key
GROUP BY p.category
ORDER BY total_profit DESC

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ##Question 4 Part 2: Marketing Comparison and profitability

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Part A: Calculate profit using historical cost prices

-- COMMAND ----------

 CREATE OR REPLACE VIEW q4_sales_with_cost AS

WITH cost_matches AS (

    SELECT
        f.sales_line_key,
        f.product_key,
        f.date_key,
        f.quantity,
        f.net_amount,

        c.cost_price,
        c.as_of,

        ROW_NUMBER() OVER (
            PARTITION BY f.sales_line_key
            ORDER BY c.as_of DESC
        ) AS rn

    FROM data_analytics_catalog.data_analytics_schema.fact_sales_line f

    LEFT JOIN data_analytics_catalog.data_analytics_schema.product_cost_greg_3 c
        ON f.product_key = c.product_key
        AND c.as_of <= f.date_key

)

SELECT
    *,
    quantity * cost_price AS cost_of_sales,

    net_amount - (quantity * cost_price) AS gross_profit

FROM cost_matches

WHERE rn = 1;

-- COMMAND ----------

 SELECT
    COUNT(*) AS total_sales_lines,

    SUM(
        CASE WHEN cost_price IS NULL THEN 1 ELSE 0 END
    ) AS missing_cost_lines,

    ROUND(
        SUM(CASE WHEN cost_price IS NULL THEN 1.0 ELSE 0 END)
        * 100.0 / COUNT(*),
        2
    ) AS missing_cost_pct

FROM q4_sales_with_cost;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Part B: Calculate profitability by category

-- COMMAND ----------

 CREATE OR REPLACE VIEW q4_category_profit AS

SELECT
    p.category,

    ROUND(SUM(f.net_amount), 2) AS net_sales,

    ROUND(SUM(f.cost_of_sales), 2) AS cost_of_sales,

    ROUND(SUM(f.gross_profit), 2) AS gross_profit,

    ROUND(
        SUM(f.gross_profit) * 100.0 /
        NULLIF(SUM(f.net_amount), 0),
        2
    ) AS gross_profit_margin_pct,

    COUNT(
        CASE WHEN f.cost_price IS NULL THEN 1 END
    ) AS missing_cost_lines

FROM q4_sales_with_cost f

JOIN data_analytics_catalog.data_analytics_schema.dim_product p
    ON f.product_key = p.product_key

GROUP BY p.category;

-- COMMAND ----------

 SELECT *
FROM q4_category_profit
ORDER BY gross_profit DESC;

-- COMMAND ----------

 
SELECT
  category,
  ROUND(SUM(sales_value), 2) AS mkt_total_sales,
  MIN(month) AS mkt_start,
  MAX(month) AS mkt_end,
  COUNT(*) AS num_months
FROM mkt_category_month
GROUP BY category
ORDER BY mkt_total_sales DESC;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Part C: Reconcile Marketing versus gold-layer sales
-- MAGIC
-- MAGIC We need to compare the two sources for the same month and category

-- COMMAND ----------

 CREATE OR REPLACE VIEW q4_marketing_reconciliation AS

WITH gold_sales AS (

    SELECT
        DATE_TRUNC('MONTH', d.date_key) AS sales_month,
        p.category,

        SUM(f.gross_amount) AS gold_gross,

        SUM(f.discount_amount) AS gold_discount,

        SUM(f.dispensing_fee) AS gold_dispensing_fee,

        SUM(f.net_amount) AS gold_net

    FROM data_analytics_catalog.data_analytics_schema.fact_sales_line f

    JOIN data_analytics_catalog.data_analytics_schema.dim_product p
        ON f.product_key = p.product_key

    JOIN data_analytics_catalog.data_analytics_schema.dim_date d
        ON f.date_key = d.date_key

    GROUP BY
        DATE_TRUNC('MONTH', d.date_key),
        p.category

),

marketing AS (

    SELECT
        DATE_TRUNC('MONTH', month) AS sales_month,
        category,

        SUM(sales_value) AS marketing_sales

    FROM data_analytics_catalog.data_analytics_schema.mkt_category_month

    GROUP BY
        DATE_TRUNC('MONTH', month),
        category

)

SELECT
    COALESCE(g.sales_month, m.sales_month) AS sales_month,

    COALESCE(g.category, m.category) AS category,

    COALESCE(g.gold_gross, 0) AS gold_gross,

    COALESCE(g.gold_discount, 0) AS gold_discount,

    COALESCE(g.gold_dispensing_fee, 0) AS gold_dispensing_fee,

    COALESCE(g.gold_net, 0) AS gold_net,

    COALESCE(m.marketing_sales, 0) AS marketing_sales,

    COALESCE(m.marketing_sales, 0) -
    COALESCE(g.gold_net, 0) AS difference

FROM gold_sales g

FULL OUTER JOIN marketing m

    ON g.sales_month = m.sales_month
    AND g.category = m.category;

-- COMMAND ----------

 SELECT *
FROM q4_marketing_reconciliation
ORDER BY sales_month, category;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Your business conclusion: Which categories genuinely generate the most profit, and can management rely on Marketing's existing report?

-- COMMAND ----------

 SELECT
  p.category,
  ROUND(SUM(f.net_amount), 2) AS our_sales_Jan25_Jun26
FROM fact_sales_line f
JOIN dim_product p ON f.product_key = p.product_key
JOIN dim_date d ON f.date_key = d.date_key
WHERE d.date_key >= DATE '2025-01-01'
  AND d.date_key < DATE '2026-07-01'
GROUP BY p.category
ORDER BY our_sales_Jan25_Jun26 DESC;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Q4 in simple terms:
-- MAGIC
-- MAGIC *What we did:*
-- MAGIC We worked out profit for each category. Profit = what we sold it for, minus what it cost us to buy it.
-- MAGIC
-- MAGIC We had to be careful with the cost file, because Greg had saved 2 different prices for the same product. We used only the newest price.
-- MAGIC
-- MAGIC *What we found:*
-- MAGIC
-- MAGIC *1. Beauty makes the most money*
-- MAGIC It made R41 million profit. It's our best category.
-- MAGIC
-- MAGIC *2. Baby is the most efficient*
-- MAGIC It didn't sell the most, but for every R100 it sold, it kept R72 as profit. That's the highest margin.
-- MAGIC
-- MAGIC *3. Dispensary looks big but is weak*
-- MAGIC It sold R56 million - the 2nd highest sales - but only kept R28 million profit. For every R100 sold, it only kept R50. It sells a lot, but it costs a lot to buy too.
-- MAGIC
-- MAGIC *4. Marketing's numbers are close, but always a bit low*
-- MAGIC Marketing said we sold less than we actually did. For every category, their number was about 9% lower than ours. The order was the same - they also said Beauty was #1 and Wellness was last - just the amounts were lower.
-- MAGIC
-- MAGIC *5. One problem with our profit numbers*
-- MAGIC For about 1 in 4 sales, we had no cost price at all. So we counted those as if they cost R0. That means our profit numbers are a bit too high. The real profit is a little bit lower.
-- MAGIC
-- MAGIC  *Beauty wins on money, Baby wins on margin, Dispensary sells a lot but earns less, and Marketing under-counts sales by about 9%.*
-- MAGIC

-- COMMAND ----------

-- DBTITLE 1,Q4 Part D: Marketing gap - measure test
-- Q4 Part D: Why is Marketing's extract lower than the gold layer?
-- Test every candidate measure definition against Marketing's numbers.
-- If none matches, the gap is not a formula difference - it is missing data.

WITH gold AS (
  SELECT DATE_TRUNC('MONTH', d.date_key) AS m, p.category,
         SUM(f.gross_amount)                    AS g_gross,
         SUM(ABS(f.gross_amount))              AS g_abs_gross,
         SUM(f.discount_amount)               AS g_discount,
         SUM(f.dispensing_fee)                 AS g_fee,
         SUM(f.net_amount)                    AS g_net,
         SUM(f.gross_amount - f.discount_amount) AS g_gross_minus_disc
  FROM fact_sales_line f
  JOIN dim_product p ON f.product_key = p.product_key
  JOIN dim_date d ON f.date_key = d.date_key
  GROUP BY 1, 2
), mkt AS (
  SELECT DATE_TRUNC('MONTH', month) AS m, category, SUM(sales_value) AS mkt_sales
  FROM mkt_category_month
  GROUP BY 1, 2
)
SELECT
  g.category,
  ROUND(SUM(m.mkt_sales), 2) AS mkt_total,
  ROUND(SUM(g.g_net), 2) AS gold_net,
  ROUND((SUM(m.mkt_sales) - SUM(g.g_net)) / SUM(g.g_net) * 100, 2) AS pct_vs_net,
  ROUND((SUM(m.mkt_sales) - SUM(g.g_abs_gross)) / SUM(g.g_abs_gross) * 100, 2) AS pct_vs_till_value,
  ROUND((SUM(m.mkt_sales) - SUM(g.g_gross)) / SUM(g.g_gross) * 100, 2) AS pct_vs_gross,
  ROUND((SUM(m.mkt_sales) - SUM(g.g_gross_minus_disc)) / SUM(g.g_gross_minus_disc) * 100, 2) AS pct_vs_gross_minus_disc
FROM gold g
JOIN mkt m ON g.m = m.m AND g.category = m.category
GROUP BY g.category
ORDER BY g.category;

-- COMMAND ----------

-- DBTITLE 1,Q4 Part D: Rand-for-rand accounting and what to report
-- MAGIC %md
-- MAGIC ### Q4 Part D: Account for every rand between Marketing's summary and the gold layer
-- MAGIC
-- MAGIC **Total gap, Jan 2025 – Jun 2026:** gold net sales R219,836,233 vs Marketing R201,775,347 — Marketing is **R18,060,887 (−8.2%) lower**.
-- MAGIC
-- MAGIC **What we ruled out (see the query above):**
-- MAGIC
-- MAGIC * **A different measure.** None of the four candidate definitions comes close to matching. Against gold net the gap is −7.9% to −8.8% per category; against till value (R01's definition) Marketing is 15–22% *lower* for five categories but 14.7% *higher* for Dispensary; against gross and gross-minus-discounts the pattern is equally inconsistent. No formula explains the gap.
-- MAGIC * **An excluded store or store format.** The largest single store (Western Park 026, R19.1M net over 18 months) is close to the gap in rands, but the monthly pattern contradicts a fixed exclusion: November 2025 almost ties (−1.1%) while April 2026 is −14.3% and June 2026 is −37.0%.
-- MAGIC * **What the pattern does look like:** a proportional undercount of roughly 5.5–7% every month, across every category, with bigger holes in April 2026 (−14.3%) and June 2026 (−37.0%, consistent with an extract cut mid-month before the feed completed).
-- MAGIC
-- MAGIC **Conclusion — every rand located, none explained by definition.** The R18.1M gap is not a definitional difference we can reconcile; it is missing transactions in Marketing's extract. Every rand of the gap is located by month and by category, but only Marketing can explain the reason.
-- MAGIC
-- MAGIC **Which numbers I would report:** the gold layer. I would fully defend the *ranking* — Beauty earns the most profit (R41.2M), Baby the best margin (72%), Dispensary is volume-rich but margin-poor (50%) — and report profit levels with the stated caveat that 83.5% of lines have no historical cost match, so the latest-cost method (covering 100% of lines) is used and assumes today's cost applied historically. Marketing's summary should not be reported until the undercount is explained.
-- MAGIC
-- MAGIC **Assumptions and who to ask:**
-- MAGIC
-- MAGIC * *Assumption:* `fact_sales_line` is complete and correct — supported by its reconciling R01, R03 and R12 to the cent.
-- MAGIC * *Ask Marketing (extract owner):* the extract's scope, source system and refresh logic — especially April 2026 and June 2026, and whether June was cut mid-month.
-- MAGIC * *Ask Greg:* cost prices for the 83.5% of lines with no historical cost match, and his revision policy for products with two saved prices.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Question 5: March 2026 campaign effectiveness.
-- MAGIC
-- MAGIC Tables to investigate: Campaign audience, customer, sales.
-- MAGIC
-- MAGIC Did the people who got the campaign actually buy more in March 2026 than people who didn't?
-- MAGIC

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Part A: First inspect the campaign groups

-- COMMAND ----------

 SELECT
    campaign_id,
    campaign_name,
    audience_group,
    COUNT(*) AS records,
    COUNT(DISTINCT customer_key) AS unique_members

FROM data_analytics_catalog.data_analytics_schema.fact_campaign_audience

WHERE campaign_id = 'WC-2026-03'

GROUP BY
    campaign_id,
    campaign_name,
    audience_group;

--This tells you the actual group names

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Part B: Calculate spending per campaign member

-- COMMAND ----------

 CREATE OR REPLACE VIEW q5_campaign_member_spend AS

WITH audience AS (

    SELECT DISTINCT
        customer_key,
        audience_group

    FROM data_analytics_catalog.data_analytics_schema.fact_campaign_audience

    WHERE campaign_id = 'WC-2026-03'

),

march_sales AS (

    SELECT
        f.customer_key,

        SUM(f.net_amount) AS march_spend,

        COUNT(DISTINCT f.transaction_id) AS transactions

    FROM data_analytics_catalog.data_analytics_schema.fact_sales_line f

    JOIN data_analytics_catalog.data_analytics_schema.dim_date d
        ON f.date_key = d.date_key

    WHERE d.date_key >= DATE '2026-03-01'
      AND d.date_key < DATE '2026-04-01'
      AND f.customer_key IS NOT NULL

    GROUP BY f.customer_key

)

SELECT
    a.customer_key,
    a.audience_group,

    COALESCE(m.march_spend, 0) AS march_spend,

    COALESCE(m.transactions, 0) AS transactions

FROM audience a

LEFT JOIN march_sales m
    ON a.customer_key = m.customer_key;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Part C: Calculate campaign performance

-- COMMAND ----------

 SELECT
    audience_group,

    COUNT(*) AS total_members,

    SUM(
        CASE WHEN march_spend > 0 THEN 1 ELSE 0 END
    ) AS purchasing_members,

    ROUND(AVG(march_spend), 2) AS avg_spend_per_member,

    ROUND(SUM(march_spend), 2) AS total_spend,

    ROUND(AVG(transactions), 2) AS avg_transactions

FROM q5_campaign_member_spend

GROUP BY audience_group;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Part D: Calculate the next campaign's holdout sample size

-- COMMAND ----------

-- MAGIC %md
-- MAGIC

-- COMMAND ----------



-- COMMAND ----------

-- MAGIC %md
-- MAGIC

-- COMMAND ----------

 SELECT table_name
FROM information_schema.tables
WHERE table_schema NOT IN ('information_schema', 'pg_catalog')
  AND (
    LOWER(table_name) LIKE '%campaign%'
    OR LOWER(table_name) LIKE '%audience%'
    OR LOWER(table_name) LIKE '%promo%'
    OR LOWER(table_name) LIKE '%march%'
  )
ORDER BY table_name;


-- COMMAND ----------

 SELECT column_name, data_type
FROM information_schema.columns
WHERE table_name = 'fact_campaign_audience'
ORDER BY ordinal_position;

-- COMMAND ----------

 SELECT 
  campaign_id,
  campaign_name,
  audience_group,
  MIN(sent_date) AS first_sent,
  MAX(sent_date) AS last_sent,
  COUNT(*) AS rows,
  COUNT(DISTINCT customer_key) AS customers
FROM fact_campaign_audience
GROUP BY 1, 2, 3
ORDER BY campaign_id, audience_group;

-- COMMAND ----------

 SELECT * FROM fact_campaign_audience LIMIT 10;

-- COMMAND ----------

 WITH audience AS (
  SELECT customer_key, audience_group
  FROM fact_campaign_audience
  WHERE campaign_id = 'WC-2026-03'
),
march_sales AS (
  SELECT 
    f.customer_key,
    COUNT(*) AS transactions,
    SUM(f.net_amount) AS march_spend
  FROM fact_sales_line f
  JOIN dim_date d ON f.date_key = d.date_key
  WHERE d.date_key >= DATE '2026-03-01'
    AND d.date_key < DATE '2026-04-01'
  GROUP BY f.customer_key
)

SELECT
  a.audience_group,
  COUNT(*) AS customers_in_group,
  COUNT(m.customer_key) AS customers_who_bought,
  ROUND(COUNT(m.customer_key) * 100.0 / COUNT(*), 2) AS conversion_rate_pct,
  ROUND(COALESCE(SUM(m.march_spend), 0), 2) AS total_march_sales,
  ROUND(COALESCE(SUM(m.march_spend), 0) / COUNT(*), 2) AS avg_spend_per_customer_in_group,
  ROUND(COALESCE(AVG(m.march_spend), 0), 2) AS avg_spend_per_buyer,
  ROUND(COALESCE(AVG(m.transactions), 0), 2) AS avg_transactions_per_buyer
FROM audience a
LEFT JOIN march_sales m ON a.customer_key = m.customer_key
GROUP BY a.audience_group
ORDER BY a.audience_group;


-- COMMAND ----------

-- MAGIC %md
-- MAGIC Campaign worked - but not in the way you'd expect. The lift is in *how much they spent*, not in getting them to buy at all.
-- MAGIC  Holdout (did NOT get it) Treatment (got it) Lift
-- MAGIC Customers 1,054 2,422 -
-- MAGIC Bought in March 835 to 1,985 -
-- MAGIC Conversion rate moved from 79.22% to 81.96% **+2.74pp, +3.5% relative**
-- MAGIC Total March sales R3,091,441 R8,407,016 -
-- MAGIC Avg spend per customer in group R2,933 to R3,471 **+R538, +18.3%**
-- MAGIC Avg spend per buyer R3,702 to R4,235 **+R533, +14.4%**
-- MAGIC Avg transactions per buyer 4.52 to 4.70 **+4.0%**
-- MAGIC
-- MAGIC
-- MAGIC  The March 2026 Wellness Club campaign was effective on spend, not on acquisition. Conversion lift was small (+2.74pp, from 79.22% to 81.96%) because the audience was already highly engaged. The main effect was basket / spend lift: +18.3% avg spend per customer in the group, +14.4% per buyer, and +4.0% transactions per buyer, implying ~R1.30M incremental March sales vs holdout behaviour.

-- COMMAND ----------

-- DBTITLE 1,Q5 Part D1: Campaign worth in rands
-- Q5 Part D1: What was the March 2026 campaign worth in rands?
-- Correct comparison = PER MEMBER. The "over 180% more" claim compares group TOTALS of
-- unequal sizes (2,422 treatment vs 1,054 holdout): R8.41M vs R3.09M = +171.9%,
-- which is a group-size artifact, not a lift.

SELECT
  audience_group,
  COUNT(*) AS members,
  ROUND(SUM(march_spend), 2) AS total_march_spend,
  ROUND(AVG(march_spend), 2) AS avg_spend_per_member
FROM q5_campaign_member_spend
GROUP BY audience_group
ORDER BY audience_group;

-- Incremental value of the campaign (per-member lift x treated members)
SELECT
  ROUND(AVG(CASE WHEN audience_group = 'treatment' THEN march_spend END)
       - AVG(CASE WHEN audience_group = 'holdout'    THEN march_spend END), 2) AS uplift_per_member,
  ROUND(SUM(CASE WHEN audience_group = 'treatment' THEN march_spend END), 2) AS actual_treatment_spend,
  ROUND(AVG(CASE WHEN audience_group = 'holdout' THEN march_spend END)
       * SUM(CASE WHEN audience_group = 'treatment' THEN 1 ELSE 0 END), 2) AS expected_without_campaign,
  ROUND(SUM(CASE WHEN audience_group = 'treatment' THEN march_spend END)
       - AVG(CASE WHEN audience_group = 'holdout' THEN march_spend END)
         * SUM(CASE WHEN audience_group = 'treatment' THEN 1 ELSE 0 END), 2) AS incremental_march_spend
FROM q5_campaign_member_spend;

-- COMMAND ----------

-- DBTITLE 1,Q5 Part D2: Holdout size for a 5% uplift
-- Q5 Part D2: Holdout size needed to detect a 5% uplift in average member spend
-- Two-sided test, alpha = 0.05, power = 80%
-- n per arm = 2 * sd^2 * (z_alpha/2 + z_beta)^2 / MDE^2, where MDE = 5% of the holdout mean
WITH stats AS (
  SELECT
    AVG(CASE WHEN audience_group = 'holdout' THEN march_spend END) AS holdout_mean,
    STDDEV(CASE WHEN audience_group = 'treatment' THEN march_spend END) AS sd_t,
    STDDEV(CASE WHEN audience_group = 'holdout' THEN march_spend END) AS sd_h,
    SUM(CASE WHEN audience_group = 'treatment' THEN 1 ELSE 0 END) AS n_t,
    SUM(CASE WHEN audience_group = 'holdout' THEN 1 ELSE 0 END) AS n_h
  FROM q5_campaign_member_spend
), calc AS (
  SELECT *,
    SQRT((sd_t * sd_t * (n_t - 1) + sd_h * sd_h * (n_h - 1)) / (n_t + n_h - 2)) AS sd_pooled
  FROM stats
)
SELECT
  ROUND(holdout_mean, 2) AS holdout_mean_spend,
  ROUND(sd_pooled, 2) AS pooled_sd,
  ROUND(0.05 * holdout_mean, 2) AS mde_5pct_in_rand,
  ROUND(2 * sd_pooled * sd_pooled * POWER(1.959964 + 0.841621, 2)
        / POWER(0.05 * holdout_mean, 2), 0) AS n_per_arm_required,
  ROUND(2 * 2 * sd_pooled * sd_pooled * POWER(1.959964 + 0.841621, 2)
        / POWER(0.05 * holdout_mean, 2), 0) AS total_audience_required
FROM calc;

-- COMMAND ----------

-- DBTITLE 1,Q5 Part D verdict: worth, the 180% claim, and scaling
-- MAGIC %md
-- MAGIC ### Q5 Part D verdict: what the campaign was worth, the "180%" claim, and whether to scale
-- MAGIC
-- MAGIC **What it was worth.** Treated members spent R3,471 each in March vs R2,933 for the holdout — **+R538 per member (+18.3%)**. Across the 2,422 treated members that is **≈ R1.30M of incremental March spend** (R8.41M actual vs ≈ R7.10M expected without the campaign). The lift came from spend per member (+R533 per buyer), not from winning new buyers (conversion only +2.7pp, 79.2% → 82.0%).
-- MAGIC
-- MAGIC **Where "over 180% more" comes from.** Treatment *totals* were R8.41M vs holdout R3.09M — +171.9% — but the treatment group had 2.3× as many members (2,422 vs 1,054). Comparing totals of unequal groups is a size artifact; the R07 figure of 189.4 (12 weeks) is consistent with the same mistake. The honest number is **+18.3% per member**.
-- MAGIC
-- MAGIC **Does the evidence support scaling?** Cautiously — the per-member lift is real and worth roughly R1.3M in its launch month, but three caveats: (1) our window is March only, while R07's definition uses the 12 weeks after send — the true worth may be higher, and we only have Marketing's artifact-prone 12-week figure; (2) we have not verified that treatment and holdout were randomly assigned — pre-campaign spend should be compared before attributing the full +18.3% to the campaign; (3) one month is one observation.
-- MAGIC
-- MAGIC **Holdout needed to detect a 5% uplift.** With observed spend variability (pooled SD ≈ R4,519 around a ≈ R2,933 mean), a two-sided test at α = 0.05 with 80% power needs **≈ 14,906 members per arm — about 29,800 in total**. The club has only 6,240 members, so a 5% uplift is **undetectable at current scale**, whatever the budget. What *is* achievable at 6,240 members:
-- MAGIC
-- MAGIC | Split (treatment / holdout) | Smallest detectable uplift |
-- MAGIC | --- | --- |
-- MAGIC | 50% / 50% | 10.9% (≈ R321) |
-- MAGIC | 80% / 20% | 13.7% (≈ R401) |
-- MAGIC | 90% / 10% | 18.2% (≈ R534) |
-- MAGIC
-- MAGIC **Recommendation:** scale only with a redesigned holdout of at least 10% (ideally 20% for one campaign), judge success on **per-member spend, never group totals**, and set the success threshold at the achievable minimum detectable effect — not 5%. *Ask Marketing:* how the treatment and holdout groups were selected, and their 12-week per-member split.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ###Question 6: Legacy reporting audit
-- MAGIC
-- MAGIC Tables: Legacy reports, legacy figures, gold-layer tables.
-- MAGIC
-- MAGIC  Do the old legacy reports match what we can rebuild from the gold layer (fact_sales_line etc.)? If not, where do they break?
-- MAGIC

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Part A: Inspect all 12 reports

-- COMMAND ----------

 SELECT *
FROM data_analytics_catalog.data_analytics_schema.legacy_reports;

-- COMMAND ----------

 DESCRIBE TABLE
data_analytics_catalog.data_analytics_schema.legacy_reports;

-- COMMAND ----------

 SELECT
    report_id,
    definition,
    views_90d

FROM data_analytics_catalog.data_analytics_schema.legacy_reports

ORDER BY views_90d ASC;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Part B: Inspect historical report figures

-- COMMAND ----------

 SELECT
    report_id,
    as_of,
    measure,
    dimension,
    value

FROM data_analytics_catalog.data_analytics_schema.legacy_report_figures

ORDER BY report_id, as_of;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Part C: Inspect all report definitions

-- COMMAND ----------

 SELECT
    report_id,
    definition

FROM data_analytics_catalog.data_analytics_schema.legacy_reports

ORDER BY report_id;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Part D: Investigate R01

-- COMMAND ----------

 CREATE OR REPLACE VIEW q6_r01_gold_march AS

SELECT
    p.category,

    SUM(f.gross_amount) AS gross_sales,

    SUM(f.discount_amount) AS discounts,

    SUM(f.dispensing_fee) AS dispensing_fees,

    SUM(f.net_amount) AS gold_net_sales,

    SUM(
        f.gross_amount
        - f.discount_amount
        + f.dispensing_fee
    ) AS recalculated_net_sales

FROM data_analytics_catalog.data_analytics_schema.fact_sales_line f

JOIN data_analytics_catalog.data_analytics_schema.dim_product p
    ON f.product_key = p.product_key

JOIN data_analytics_catalog.data_analytics_schema.dim_date d
    ON f.date_key = d.date_key

WHERE d.date_key >= DATE '2026-03-01'
  AND d.date_key < DATE '2026-04-01'

GROUP BY p.category;

-- COMMAND ----------

 SELECT *
FROM q6_r01_gold_march
ORDER BY category;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Retrieve the original R01 figures:

-- COMMAND ----------

 SELECT
    report_id,
    as_of,
    measure,
    dimension,
    value

FROM data_analytics_catalog.data_analytics_schema.legacy_report_figures

WHERE report_id = 'R01'

ORDER BY dimension, measure;

-- COMMAND ----------



-- COMMAND ----------

 

-- COMMAND ----------

-- MAGIC %md
-- MAGIC

-- COMMAND ----------



-- COMMAND ----------

 SELECT table_name
FROM information_schema.tables
WHERE table_schema NOT IN ('information_schema', 'pg_catalog')
  AND (
    LOWER(table_name) LIKE '%legacy%'
    OR LOWER(table_name) LIKE '%report%'
    OR LOWER(table_name) LIKE '%figure%'
    OR LOWER(table_name) LIKE '%gold%'
  )
ORDER BY table_name;

-- COMMAND ----------

  SELECT table_name, column_name, data_type
FROM information_schema.columns
WHERE table_name IN ('legacy_reports', 'legacy_report_figures')
ORDER BY table_name, ordinal_position;



-- COMMAND ----------

SELECT * FROM legacy_reports;


-- COMMAND ----------

 SELECT * FROM legacy_report_figures LIMIT 20;

-- COMMAND ----------

SELECT report_id, as_of, measure, dimension, value
FROM legacy_report_figures
ORDER BY report_id, dimension;


-- COMMAND ----------

 --Let's audit them one by one. Start with R01 + R03 - the easiest:
-- R01 audit: Gold March 2026 net sales by category
SELECT 
  p.category,
  ROUND(SUM(f.net_amount), 2) AS gold_mar2026_net_sales,
  COUNT(*) AS lines
FROM fact_sales_line f
JOIN dim_date d ON f.date_key = d.date_key
JOIN dim_product p ON f.product_key = p.product_key
WHERE d.date_key >= DATE '2026-03-01'
  AND d.date_key < DATE '2026-04-01'
GROUP BY p.category
ORDER BY p.category;


-- COMMAND ----------

 -- R03 audit: How many customers in dim_customer?
SELECT COUNT(*) AS dim_customer_rows,
       COUNT(DISTINCT customer_key) AS distinct_customer_keys
FROM dim_customer;

-- COMMAND ----------

 -- What columns does fact_sales_line actually have? Is there a gross amount?
SELECT column_name, data_type
FROM information_schema.columns
WHERE table_name = 'fact_sales_line'
ORDER BY ordinal_position;

-- COMMAND ----------

 -- What columns does dim_customer have? What is the natural key?
SELECT column_name, data_type
FROM information_schema.columns
WHERE table_name = 'dim_customer'
ORDER BY ordinal_position;

-- COMMAND ----------

 -- Duplicates in dim_customer: same person, multiple rows?
SELECT customer_key, COUNT(*) AS rows_per_key
FROM dim_customer
GROUP BY customer_key
HAVING COUNT(*) > 1
ORDER BY rows_per_key DESC
LIMIT 10;


-- COMMAND ----------

 -- R01 CORRECT audit: Gold GROSS vs Legacy GROSS, March 2026
SELECT 
  p.category,
  ROUND(SUM(f.gross_amount), 2) AS gold_gross,
  ROUND(SUM(f.discount_amount), 2) AS discount,
  ROUND(SUM(f.dispensing_fee), 2) AS dispensing_fee,
  ROUND(SUM(f.net_amount), 2) AS gold_net,
  ROUND(SUM(f.gross_amount - f.discount_amount + f.dispensing_fee), 2) AS check_net_calc
FROM fact_sales_line f
JOIN dim_date d ON f.date_key = d.date_key
JOIN dim_product p ON f.product_key = p.product_key
WHERE d.date_key >= DATE '2026-03-01'
  AND d.date_key < DATE '2026-04-01'
GROUP BY p.category
ORDER BY p.category;


-- COMMAND ----------

 -- R03 check: current-tier rows should = 6,240
SELECT COUNT(*) AS current_tier_rows,
       COUNT(DISTINCT customer_key) AS distinct_keys
FROM dim_customer
WHERE is_current_tier = TRUE;

-- COMMAND ----------

 SELECT report_id, definition
FROM legacy_reports
WHERE report_id = 'R01';

-- COMMAND ----------

 -- Returns in March 2026?
SELECT 
  COUNT(*) AS total_lines,
  SUM(CASE WHEN quantity < 0 THEN 1 ELSE 0 END) AS negative_qty_lines,
  SUM(CASE WHEN gross_amount < 0 THEN 1 ELSE 0 END) AS negative_gross_lines,
  ROUND(SUM(CASE WHEN gross_amount < 0 THEN gross_amount ELSE 0 END), 2) AS negative_gross_sum,
  ROUND(SUM(ABS(gross_amount)), 2) AS abs_gross_sum,
  ROUND(SUM(gross_amount), 2) AS net_gross_sum
FROM fact_sales_line f
JOIN dim_date d ON f.date_key = d.date_key
WHERE d.date_key >= DATE '2026-03-01'
  AND d.date_key < DATE '2026-04-01';


-- COMMAND ----------

 -- Same by category, ABS vs net
SELECT 
  p.category,
  ROUND(SUM(f.gross_amount), 2) AS net_gross,
  ROUND(SUM(ABS(f.gross_amount)), 2) AS abs_gross,
  ROUND(SUM(ABS(f.gross_amount)) - SUM(f.gross_amount), 2) AS gap_abs_minus_net
FROM fact_sales_line f
JOIN dim_date d ON f.date_key = d.date_key
JOIN dim_product p ON f.product_key = p.product_key
WHERE d.date_key >= DATE '2026-03-01'
  AND d.date_key < DATE '2026-04-01'
GROUP BY p.category
ORDER BY p.category;

-- COMMAND ----------

-- DBTITLE 1,R01 reconciliation explained
-- MAGIC %md
-- MAGIC ### R01 explained: why the legacy March 2026 figure and the gold fiscal-period number both look "right"
-- MAGIC
-- MAGIC The R01 owner says the March 2026 figure is correct and the gold fiscal-period number is wrong. Both statements were audited against the gold data — **the March figure is exactly reproducible from `fact_sales_line`, to the cent, in every category**, and the gold fiscal-period number isn't wrong either. The two numbers answer different questions, driven by two differences:
-- MAGIC
-- MAGIC **1. What is counted.** Per its own definition, R01 reports the *till amount before discounts, with returns included so the report shows all till activity*. That means: discounts are never deducted, a returned item's value is added back as positive activity, and dispensing fees are excluded (they never touched the till). R01 therefore equals `SUM(ABS(gross_amount))` per calendar month. The gold layer does the opposite: net sales = gross − discounts + dispensing fees, with returns netted off.
-- MAGIC
-- MAGIC **2. Which days.** The 4-4-5 fiscal calendar does not align with calendar months. Calendar March 2026 straddles **FY2027 P01 (1–22 March)** and **FY2027 P02 (23–31 March)**, so there is no single gold "fiscal period" number for March — comparing R01's March to any one fiscal period compares different days *and* a different measure.
-- MAGIC
-- MAGIC **Line-by-line reconciliation, March 2026 (calendar month):**
-- MAGIC
-- MAGIC | Category | R01 (legacy) | Gold net | What closes the gap |
-- MAGIC | --- | --- | --- | --- |
-- MAGIC | Baby | R2,249,005 | R2,109,358 | returns swing R84,042 + discounts R55,605 |
-- MAGIC | Beauty | R4,602,738 | R3,926,184 | returns swing R160,006 + discounts R516,548 |
-- MAGIC | Dispensary | R2,646,973 | R3,312,642 | gold is *higher*: dispensing fees +R757,128 are net revenue but never touched the till; net of returns swing R91,458 |
-- MAGIC | Front shop | R2,777,620 | R2,518,541 | returns swing R126,252 + discounts R132,827 |
-- MAGIC | Pharmacy OTC | R1,413,663 | R1,340,432 | returns swing R43,669 + discounts R29,563 |
-- MAGIC | Wellness food | R492,548 | R441,980 | returns swing R15,634 + discounts R34,934 |
-- MAGIC
-- MAGIC Notes:
-- MAGIC
-- MAGIC * "Returns swing" is twice the returned value, because a return both removes a sale (netted off in gold) and is added back as positive till activity in R01. March 2026 had 376 return lines totalling −R260,530 gross.
-- MAGIC * Dispensary is the only category where the gold number exceeds R01, because its net includes dispensing fees (+R757,128) which the till report never shows.
-- MAGIC * Example of the period mismatch: Beauty's R01 March is R4.60M, while gold FY2027 P01 is R3.46M and P02 is R3.89M — neither covers the same days or the same measure.
-- MAGIC
-- MAGIC **Bottom line for the owner:** the March figure is correct and reconciles to source to the cent; the fiscal-period figure isn't wrong — it is net sales measured over different weeks. To reproduce R01 from the gold layer: take the absolute till amount (`ABS(gross_amount)`) per calendar month.

-- COMMAND ----------

-- DBTITLE 1,R07 audit: campaign-related tables
-- R07 audit prep: find the campaign-related tables
SELECT table_name
FROM information_schema.tables
WHERE LOWER(table_name) LIKE '%campaign%'
   OR LOWER(table_name) LIKE '%send%'
   OR LOWER(table_name) LIKE '%member%';

-- COMMAND ----------

-- DBTITLE 1,R12 audit: dim_date fiscal columns
-- R12 audit prep: which fiscal columns does dim_date have?
SELECT column_name
FROM information_schema.columns
WHERE table_name = 'dim_date'
ORDER BY ordinal_position;

-- COMMAND ----------

-- DBTITLE 1,Q6: R12 audit - avg spend by tier vs gold
-- Q6: R12 audit - average spend per member by current tier, FY2026, vs the legacy figures
-- Legacy R12: Blue 6,285.70 | Silver 19,447.28 | Gold 49,087.03 | Platinum 115,972.07
WITH cur AS (
  SELECT customer_key, tier FROM dim_customer WHERE is_current_tier = TRUE
), spend AS (
  SELECT f.customer_key, SUM(f.net_amount) AS spend
  FROM fact_sales_line f
  JOIN dim_date d ON f.date_key = d.date_key
  WHERE d.fiscal_year = 2026 AND f.customer_key IS NOT NULL
  GROUP BY f.customer_key
)
SELECT c.tier,
  COUNT(DISTINCT s.customer_key) AS members_with_spend,
  ROUND(SUM(s.spend) / COUNT(DISTINCT s.customer_key), 2) AS gold_avg_spend_fy2026
FROM spend s
JOIN cur c ON s.customer_key = c.customer_key
GROUP BY c.tier
ORDER BY c.tier;

-- COMMAND ----------

-- DBTITLE 1,R11 audit: dispensing fee distribution
-- R11 audit: what does dispensing_fee look like? Script units = ?
-- R11's fee bands (Under R159 / R159-R423 / R424-R1,530 / R1,531+) vs the gold fee distribution
SELECT 
  COUNT(*) AS lines_with_fee,
  SUM(quantity) AS total_qty,
  ROUND(MIN(dispensing_fee),2) AS min_fee,
  ROUND(MAX(dispensing_fee),2) AS max_fee
FROM fact_sales_line
WHERE dispensing_fee > 0;

-- COMMAND ----------

-- DBTITLE 1,Q6 verdict: retire list and gold conflicts
-- MAGIC %md
-- MAGIC ### Q6 verdict: the three reports to retire first, and which definitions conflict with the gold layer
-- MAGIC
-- MAGIC **Retire first:**
-- MAGIC
-- MAGIC 1. **R09 — Baby Range Performance (Qlik):** 0 views in 90 days, and its net sales and units by baby subcategory is a single gold-layer query. No audience, no unique logic.
-- MAGIC 2. **R10 — Front Shop Promo Tracker (Qlik):** 4 views in 90 days; discount value by funder for front-shop lines is one gold query and is already a slice of R05.
-- MAGIC 3. **R08 — Category Sales Monthly v2 (Power BI):** 19 views, but it is a copy of R01 rebuilt with the *opposite* measure (net after discounts vs till value before discounts). Two "category sales" reports that disagree by construction is a definition accident waiting to happen — retire one of R01/R08 and rebuild the survivor from gold.
-- MAGIC
-- MAGIC **Definitions that conflict with the gold layer:**
-- MAGIC
-- MAGIC * **R01** — till value before discounts, returns as positive activity, no dispensing fees. Conflicts with gold net, but reconciles to the cent under its own definition (see the R01 reconciliation note above).
-- MAGIC * **R08** — claims to be R01's replacement but measures net; conflicts with both R01 and any single agreed definition.
-- MAGIC * **R07** — the campaign uplift figure compares unequal group totals (+171.9% is a size artifact; the per-member truth is +18.3%).
-- MAGIC * **R11** — script units by fee band: the band edges (Under R159 / R159–R423 / R424–R1,530 / R1,531 and above) have not been reconciled to the gold dispensing-fee distribution; flagged, not yet audited.
-- MAGIC
-- MAGIC **Reports that reconcile with gold:** R02 (definition matches gold net by fiscal period), R03 (member count 6,240, exact), R12 (verified in the query above: Silver, Gold and Platinum match to the cent; Blue within 0.1%).

-- COMMAND ----------

-- DBTITLE 1,Final recommendations
-- MAGIC %md
-- MAGIC ### Final recommendations
-- MAGIC
-- MAGIC 1. **Make the gold layer the single source of truth and retire the redundant legacy reports.** Retire R09 and R10 now (no audience, trivially rebuildable), and collapse R01/R08 into one gold-built category report with a documented definition — till value for till-activity questions, net for management. R02, R03 and R12 already reconcile to the cent and can move first.
-- MAGIC 2. **Do not use Marketing's category extract for decisions until its undercount is explained.** It reports R18.1M (−8.2%) less than the gold layer over 18 months, uniformly across categories, with bigger holes in April 2026 (−14.3%) and June 2026 (−37.0%, likely a mid-month extract). Until Marketing explains the scope and refresh logic, report gold numbers — and ask Greg for the missing cost prices so profit levels can be tightened.
-- MAGIC 3. **Scale the Wellness Club campaign only with a redesigned holdout.** The real per-member lift is +18.3% (≈ R1.3M incremental March spend) — not the "+180%" claimed, which compares group totals of unequal size. At 6,240 members a 5% uplift is statistically undetectable (needs ≈ 29,800 members); use at least a 10–20% holdout, judge per-member spend, and verify random assignment before crediting the campaign.

-- COMMAND ----------

-- DBTITLE 1,Q3 addendum: 18-month growth sources
-- MAGIC %md
-- MAGIC ### Q3 addendum: where did 18-month net sales growth come from — category, store, price vs volume
-- MAGIC
-- MAGIC Complete months only: **January 2025 – June 2026** (18 months). July 2026 is excluded — it is a truncated extract month with one sale day (see the cell-52 caveat above).
-- MAGIC
-- MAGIC Method: compare the **first 6 months (Jan–Jun 2025)** with the **last 6 (Jan–Jun 2026)** so single-month noise and the mid-window April 2026 peak do not drive the answer. For each slice, net sales = quantity × average net price, so the change decomposes exactly into:
-- MAGIC
-- MAGIC - **volume effect** = Δquantity × base price
-- MAGIC - **price effect** = Δprice × base quantity  
-- MAGIC - **interaction** = Δprice × Δquantity

-- COMMAND ----------

-- DBTITLE 1,18-month monthly net sales trend
-- 18-month trajectory: monthly net sales, quantity and average net price (complete months only)
SELECT
    DATE_TRUNC('MONTH', f.date_key) AS sales_month,
    ROUND(SUM(f.net_amount), 2) AS net_sales,
    SUM(f.quantity) AS quantity,
    ROUND(SUM(f.net_amount) / NULLIF(SUM(f.quantity), 0), 2) AS avg_net_price
FROM data_analytics_catalog.data_analytics_schema.fact_sales_line f
WHERE f.date_key >= DATE '2025-01-01'
  AND f.date_key <  DATE '2026-07-01'  -- exclude truncated July 2026 (one sale day)
GROUP BY DATE_TRUNC('MONTH', f.date_key)
ORDER BY sales_month;

-- COMMAND ----------

-- DBTITLE 1,Growth decomposition by category
-- Where has growth come from, BY CATEGORY: first 6 months (Jan-Jun 2025) vs last 6 (Jan-Jun 2026),
-- decomposed into price / volume / interaction effects. Total row included.
WITH monthly AS (
    SELECT
        p.category,
        DATE_TRUNC('MONTH', f.date_key) AS sales_month,
        SUM(f.quantity) AS total_quantity,
        SUM(f.net_amount) AS net_sales
    FROM data_analytics_catalog.data_analytics_schema.fact_sales_line f
    JOIN data_analytics_catalog.data_analytics_schema.dim_product p
        ON f.product_key = p.product_key
    WHERE f.date_key >= DATE '2025-01-01'
      AND f.date_key <  DATE '2026-07-01'
    GROUP BY p.category, DATE_TRUNC('MONTH', f.date_key)
),
agg AS (
    SELECT
        COALESCE(category, 'Total') AS category,
        SUM(CASE WHEN sales_month <  DATE '2025-07-01' THEN net_sales END) AS base_sales,
        SUM(CASE WHEN sales_month <  DATE '2025-07-01' THEN total_quantity END) AS base_qty,
        SUM(CASE WHEN sales_month >= DATE '2026-01-01' THEN net_sales END) AS recent_sales,
        SUM(CASE WHEN sales_month >= DATE '2026-01-01' THEN total_quantity END) AS recent_qty
    FROM monthly
    GROUP BY GROUPING SETS ((category), ())
),
priced AS (
    SELECT *,
        base_sales   / NULLIF(base_qty, 0)   AS p0,
        recent_sales / NULLIF(recent_qty, 0) AS p1
    FROM agg
)
SELECT
    category,
    ROUND(base_sales, 2)   AS base_sales_jan_jun_2025,
    ROUND(recent_sales, 2) AS recent_sales_jan_jun_2026,
    ROUND(recent_sales - base_sales, 2) AS net_sales_change,
    ROUND((recent_sales - base_sales) * 100.0 / NULLIF(base_sales, 0), 2) AS growth_pct,
    ROUND(p0, 2) AS base_avg_price,
    ROUND(p1, 2) AS recent_avg_price,
    ROUND((p1 - p0) * 100.0 / NULLIF(p0, 0), 2) AS price_change_pct,
    (recent_qty - base_qty) AS qty_change,
    ROUND((recent_qty - base_qty) * 100.0 / NULLIF(base_qty, 0), 2) AS qty_change_pct,
    ROUND((p1 - p0) * base_qty, 2) AS price_effect,
    ROUND((recent_qty - base_qty) * p0, 2) AS volume_effect,
    ROUND((p1 - p0) * (recent_qty - base_qty), 2) AS interaction_effect,
    CASE
        WHEN ABS((p1 - p0) * base_qty) > ABS((recent_qty - base_qty) * p0) THEN 'Price-led'
        WHEN ABS((p1 - p0) * base_qty) < ABS((recent_qty - base_qty) * p0) THEN 'Volume-led'
        ELSE 'Equal'
    END AS growth_driver
FROM priced
ORDER BY CASE WHEN category = 'Total' THEN 1 ELSE 0 END, net_sales_change DESC;

-- COMMAND ----------

-- DBTITLE 1,Growth decomposition by store
-- Where has growth come from, BY STORE: first 6 months (Jan-Jun 2025) vs last 6 (Jan-Jun 2026),
-- decomposed into price / volume / interaction effects. Total row included.
WITH monthly AS (
    SELECT
        s.store_name,
        DATE_TRUNC('MONTH', f.date_key) AS sales_month,
        SUM(f.quantity) AS total_quantity,
        SUM(f.net_amount) AS net_sales
    FROM data_analytics_catalog.data_analytics_schema.fact_sales_line f
    JOIN data_analytics_catalog.data_analytics_schema.dim_store s
        ON f.store_key = s.store_key
    WHERE f.date_key >= DATE '2025-01-01'
      AND f.date_key <  DATE '2026-07-01'
    GROUP BY s.store_name, DATE_TRUNC('MONTH', f.date_key)
),
agg AS (
    SELECT
        COALESCE(store_name, 'Total') AS store_name,
        SUM(CASE WHEN sales_month <  DATE '2025-07-01' THEN net_sales END) AS base_sales,
        SUM(CASE WHEN sales_month <  DATE '2025-07-01' THEN total_quantity END) AS base_qty,
        SUM(CASE WHEN sales_month >= DATE '2026-01-01' THEN net_sales END) AS recent_sales,
        SUM(CASE WHEN sales_month >= DATE '2026-01-01' THEN total_quantity END) AS recent_qty
    FROM monthly
    GROUP BY GROUPING SETS ((store_name), ())
),
priced AS (
    SELECT *,
        base_sales   / NULLIF(base_qty, 0)   AS p0,
        recent_sales / NULLIF(recent_qty, 0) AS p1
    FROM agg
)
SELECT
    store_name,
    ROUND(base_sales, 2)   AS base_sales_jan_jun_2025,
    ROUND(recent_sales, 2) AS recent_sales_jan_jun_2026,
    ROUND(recent_sales - base_sales, 2) AS net_sales_change,
    ROUND((recent_sales - base_sales) * 100.0 / NULLIF(base_sales, 0), 2) AS growth_pct,
    ROUND(p0, 2) AS base_avg_price,
    ROUND(p1, 2) AS recent_avg_price,
    ROUND((p1 - p0) * 100.0 / NULLIF(p0, 0), 2) AS price_change_pct,
    (recent_qty - base_qty) AS qty_change,
    ROUND((recent_qty - base_qty) * 100.0 / NULLIF(base_qty, 0), 2) AS qty_change_pct,
    ROUND((p1 - p0) * base_qty, 2) AS price_effect,
    ROUND((recent_qty - base_qty) * p0, 2) AS volume_effect,
    ROUND((p1 - p0) * (recent_qty - base_qty), 2) AS interaction_effect,
    CASE
        WHEN ABS((p1 - p0) * base_qty) > ABS((recent_qty - base_qty) * p0) THEN 'Price-led'
        WHEN ABS((p1 - p0) * base_qty) < ABS((recent_qty - base_qty) * p0) THEN 'Volume-led'
        ELSE 'Equal'
    END AS growth_driver
FROM priced
ORDER BY CASE WHEN store_name = 'Total' THEN 1 ELSE 0 END, net_sales_change DESC;
