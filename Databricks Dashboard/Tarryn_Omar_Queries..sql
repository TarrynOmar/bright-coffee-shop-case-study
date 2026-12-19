-- =====================================================================
-- Bright Coffee Shop Sales Case Study - Databricks SQL
-- Table: bright_coffee_sales  (created from Bright_Coffee_Shop_Sales_Data.csv)
-- NOTE: the CSV is SEMICOLON-delimited. When uploading, set delimiter to ';'
--       and tick "first row is header". TOTAL_REVENUE / NUMBER_OF_SALES must be integers.
-- If your table lives in a schema, prefix it, e.g. workspace.default.bright_coffee_sales
-- =====================================================================

-- Q1: What are the total revenue and total items sold for the period?
SELECT
    SUM(TOTAL_REVENUE)             AS total_revenue,
    SUM(NUMBER_OF_SALES)           AS total_items_sold,
    ROUND(SUM(TOTAL_REVENUE) * 1.0 / SUM(NUMBER_OF_SALES), 2) AS avg_revenue_per_item,
    MIN(PURCHASE_DATE)             AS first_date,
    MAX(PURCHASE_DATE)             AS last_date
FROM bright_coffee_sales;

-- Q2a: Which product categories bring in the most / least revenue? (ranked)
SELECT
    PRODUCT_CATEGORY,
    SUM(TOTAL_REVENUE)   AS revenue,
    SUM(NUMBER_OF_SALES) AS items_sold,
    ROUND(100.0 * SUM(TOTAL_REVENUE) / SUM(SUM(TOTAL_REVENUE)) OVER (), 1) AS pct_of_revenue,
    RANK() OVER (ORDER BY SUM(TOTAL_REVENUE) DESC) AS revenue_rank
FROM bright_coffee_sales
GROUP BY PRODUCT_CATEGORY
ORDER BY revenue DESC;

-- Q2b: Which product types bring in the most / least revenue? (ranked)
SELECT
    PRODUCT_TYPE,
    PRODUCT_CATEGORY,
    SUM(TOTAL_REVENUE)   AS revenue,
    SUM(NUMBER_OF_SALES) AS items_sold,
    RANK() OVER (ORDER BY SUM(TOTAL_REVENUE) DESC) AS revenue_rank
FROM bright_coffee_sales
GROUP BY PRODUCT_TYPE, PRODUCT_CATEGORY
ORDER BY revenue DESC;

-- Q2c: Top 3 products (PRODUCT_DETAIL) within each category - window function
WITH product_rev AS (
    SELECT
        PRODUCT_CATEGORY,
        PRODUCT_DETAIL,
        SUM(TOTAL_REVENUE)   AS revenue,
        SUM(NUMBER_OF_SALES) AS items_sold
    FROM bright_coffee_sales
    GROUP BY PRODUCT_CATEGORY, PRODUCT_DETAIL
),
ranked AS (
    SELECT *,
           ROW_NUMBER() OVER (PARTITION BY PRODUCT_CATEGORY ORDER BY revenue DESC) AS rank_in_category
    FROM product_rev
)
SELECT PRODUCT_CATEGORY, rank_in_category, PRODUCT_DETAIL, revenue, items_sold
FROM ranked
WHERE rank_in_category <= 3
ORDER BY PRODUCT_CATEGORY, rank_in_category;

-- Q2d: Top 10 and bottom 10 individual products overall (best and worst performers)
WITH product_rev AS (
    SELECT PRODUCT_DETAIL, PRODUCT_CATEGORY,
           SUM(TOTAL_REVENUE) AS revenue, SUM(NUMBER_OF_SALES) AS items_sold
    FROM bright_coffee_sales
    GROUP BY PRODUCT_DETAIL, PRODUCT_CATEGORY
),
ranked AS (
    SELECT *,
           RANK() OVER (ORDER BY revenue DESC) AS rank_top,
           RANK() OVER (ORDER BY revenue ASC)  AS rank_bottom
    FROM product_rev
)
SELECT CASE WHEN rank_top <= 10 THEN 'Top 10' ELSE 'Bottom 10' END AS performance_group,
       PRODUCT_DETAIL, PRODUCT_CATEGORY, revenue, items_sold
FROM ranked
WHERE rank_top <= 10 OR rank_bottom <= 10
ORDER BY revenue DESC;

-- Q3a: Which time bucket performs best?
SELECT
    TIME_BUCKETS,
    SUM(TOTAL_REVENUE)   AS revenue,
    SUM(NUMBER_OF_SALES) AS items_sold,
    ROUND(100.0 * SUM(TOTAL_REVENUE) / SUM(SUM(TOTAL_REVENUE)) OVER (), 1) AS pct_of_revenue
FROM bright_coffee_sales
GROUP BY TIME_BUCKETS
ORDER BY revenue DESC;

-- Q3b: Which hours perform best?
SELECT
    HOUR_OF_DAY,
    SUM(TOTAL_REVENUE)   AS revenue,
    SUM(NUMBER_OF_SALES) AS items_sold,
    RANK() OVER (ORDER BY SUM(TOTAL_REVENUE) DESC) AS revenue_rank
FROM bright_coffee_sales
GROUP BY HOUR_OF_DAY
ORDER BY HOUR_OF_DAY;

-- Q4a: Weekdays vs weekends (total, and average revenue per trading day)
SELECT
    DAY_CLASSIFICATION,
    SUM(TOTAL_REVENUE)   AS revenue,
    SUM(NUMBER_OF_SALES) AS items_sold,
    COUNT(DISTINCT PURCHASE_DATE) AS trading_days,
    ROUND(SUM(TOTAL_REVENUE) * 1.0 / COUNT(DISTINCT PURCHASE_DATE), 0) AS avg_revenue_per_day
FROM bright_coffee_sales
GROUP BY DAY_CLASSIFICATION
ORDER BY revenue DESC;

-- Q4b: Which days of the week perform best?
SELECT
    DAY_NAME,
    SUM(TOTAL_REVENUE)   AS revenue,
    SUM(NUMBER_OF_SALES) AS items_sold,
    COUNT(DISTINCT PURCHASE_DATE) AS trading_days,
    ROUND(SUM(TOTAL_REVENUE) * 1.0 / COUNT(DISTINCT PURCHASE_DATE), 0) AS avg_revenue_per_day,
    RANK() OVER (ORDER BY SUM(TOTAL_REVENUE) DESC) AS revenue_rank
FROM bright_coffee_sales
GROUP BY DAY_NAME
ORDER BY revenue DESC;

-- Q5: Month-to-month change in revenue and items sold (LAG window function)
WITH monthly AS (
    SELECT MONTH_ID, NAME_OF_MONTH,
           SUM(TOTAL_REVENUE)   AS revenue,
           SUM(NUMBER_OF_SALES) AS items_sold
    FROM bright_coffee_sales
    GROUP BY MONTH_ID, NAME_OF_MONTH
)
SELECT
    MONTH_ID, NAME_OF_MONTH, revenue, items_sold,
    ROUND(100.0 * (revenue - LAG(revenue) OVER (ORDER BY MONTH_ID))
          / LAG(revenue) OVER (ORDER BY MONTH_ID), 1)       AS revenue_mom_pct,
    ROUND(100.0 * (items_sold - LAG(items_sold) OVER (ORDER BY MONTH_ID))
          / LAG(items_sold) OVER (ORDER BY MONTH_ID), 1)    AS items_mom_pct
FROM monthly
ORDER BY MONTH_ID;

-- Q6a: How do the three stores compare? (overall)
SELECT
    STORE_LOCATION,
    SUM(TOTAL_REVENUE)   AS revenue,
    SUM(NUMBER_OF_SALES) AS items_sold,
    ROUND(SUM(TOTAL_REVENUE) * 1.0 / SUM(NUMBER_OF_SALES), 2) AS avg_revenue_per_item,
    ROUND(100.0 * SUM(TOTAL_REVENUE) / SUM(SUM(TOTAL_REVENUE)) OVER (), 1) AS pct_of_revenue
FROM bright_coffee_sales
GROUP BY STORE_LOCATION
ORDER BY revenue DESC;

-- Q6b: Stores by month (trend chart / filter source for the dashboard)
SELECT MONTH_ID, STORE_LOCATION,
       SUM(TOTAL_REVENUE)   AS revenue,
       SUM(NUMBER_OF_SALES) AS items_sold
FROM bright_coffee_sales
GROUP BY MONTH_ID, STORE_LOCATION
ORDER BY MONTH_ID, STORE_LOCATION;

-- Q6c: Each store's best time bucket - CASE expression + window function
SELECT STORE_LOCATION, TIME_BUCKETS, revenue, bucket_rank,
       CASE WHEN bucket_rank = 1 THEN 'Peak period' ELSE 'Other' END AS flag
FROM (
    SELECT STORE_LOCATION, TIME_BUCKETS,
           SUM(TOTAL_REVENUE) AS revenue,
           RANK() OVER (PARTITION BY STORE_LOCATION ORDER BY SUM(TOTAL_REVENUE) DESC) AS bucket_rank
    FROM bright_coffee_sales
    GROUP BY STORE_LOCATION, TIME_BUCKETS
) t
ORDER BY STORE_LOCATION, bucket_rank;

-- Q1/Q2 (CASE): Classify each product category into a price tier by average revenue per item
SELECT
    PRODUCT_CATEGORY,
    ROUND(SUM(TOTAL_REVENUE) * 1.0 / SUM(NUMBER_OF_SALES), 2) AS avg_revenue_per_item,
    CASE
        WHEN SUM(TOTAL_REVENUE) * 1.0 / SUM(NUMBER_OF_SALES) >= 15 THEN 'Premium (15+)'
        WHEN SUM(TOTAL_REVENUE) * 1.0 / SUM(NUMBER_OF_SALES) >= 5  THEN 'Mid (5-15)'
        ELSE 'Everyday (under 5)'
    END AS price_tier,
    SUM(TOTAL_REVENUE) AS revenue
FROM bright_coffee_sales
GROUP BY PRODUCT_CATEGORY
ORDER BY avg_revenue_per_item DESC;

-- Dashboard source: daily revenue trend (Q5 trend chart; PURCHASE_DATE is yyyy/MM/dd text so it sorts correctly)
SELECT PURCHASE_DATE, SUM(TOTAL_REVENUE) AS revenue, SUM(NUMBER_OF_SALES) AS items_sold
FROM bright_coffee_sales
GROUP BY PURCHASE_DATE
ORDER BY PURCHASE_DATE;
