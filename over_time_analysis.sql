

--  Over Time Analysis 

-- =========================================================
-- Year-wise analysis
-- Shows total sales and number of unique customers per year
-- =========================================================
SELECT
    EXTRACT(YEAR FROM order_date) AS year,      -- Calendar year
    SUM(sales_amount) AS total_sales,           -- Total sales in that year
    COUNT(DISTINCT customer_key) AS total_customers  -- Unique customers in that year
FROM fact_sales
WHERE order_date IS NOT NULL                    -- Exclude records without dates
GROUP BY EXTRACT(YEAR FROM order_date)
ORDER BY EXTRACT(YEAR FROM order_date);         -- Chronological order

-- =========================================================
-- Count of distinct order dates in a given year (2014)
-- Helps understand business activity days
-- =========================================================
SELECT
    COUNT(DISTINCT order_date) AS dates          -- Number of unique selling days
FROM fact_sales
WHERE order_date IS NOT NULL
  AND EXTRACT(YEAR FROM order_date) = 2014;     -- Filter for year 2014



-- =========================================================
-- Month-wise aggregation (ignores year)
-- WARNING: Same month from different years will be combined
-- =========================================================
SELECT
    EXTRACT(MONTH FROM order_date) AS month,     -- Month number (1–12)
    SUM(sales_amount) AS total_sales,            -- Total sales for that month
    COUNT(DISTINCT customer_key) AS total_customers
FROM fact_sales
WHERE order_date IS NOT NULL
GROUP BY EXTRACT(MONTH FROM order_date)
ORDER BY EXTRACT(MONTH FROM order_date);


-- =========================================================
-- Year + month analysis
-- Proper monthly time series without mixing years
-- =========================================================
SELECT
    EXTRACT(YEAR FROM order_date) AS year,       -- Year
    EXTRACT(MONTH FROM order_date) AS month,     -- Month
    SUM(sales_amount) AS total_sales,            -- Monthly sales
    COUNT(DISTINCT customer_key) AS total_customers
FROM fact_sales
WHERE order_date IS NOT NULL
GROUP BY
    EXTRACT(YEAR FROM order_date),
    EXTRACT(MONTH FROM order_date)
ORDER BY
    EXTRACT(YEAR FROM order_date),
    EXTRACT(MONTH FROM order_date);



-- =========================================================
-- Month-wise average sales and customers
-- Used for identifying seasonal patterns
-- =========================================================
SELECT
    EXTRACT(MONTH FROM order_date) AS month,     -- Month number
    ROUND(AVG(sales_amount), 2) AS avg_sales,    -- Average sales per order
    COUNT(DISTINCT customer_key) AS total_customers
FROM fact_sales
WHERE order_date IS NOT NULL
GROUP BY EXTRACT(MONTH FROM order_date)
ORDER BY EXTRACT(MONTH FROM order_date);





-- =========================================================
-- Year-wise aggregation using DATE_TRUNC
-- Cleaner and BI-tool friendly
-- =========================================================
SELECT
    DATE_TRUNC('year', order_date) AS year,      -- Year as a date (YYYY-01-01)
    ROUND(AVG(sales_amount), 2) AS avg_sales,    -- Average sales per order
    COUNT(DISTINCT customer_key) AS total_customers
FROM fact_sales
WHERE order_date IS NOT NULL
GROUP BY DATE_TRUNC('year', order_date)
ORDER BY DATE_TRUNC('year', order_date);
