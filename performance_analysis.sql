-- Performance Analysis



-- =========================================================
-- Basic performance view
-- Shows individual sales records by year and product
-- Transaction-level (no aggregation)
-- =========================================================
SELECT
    EXTRACT(YEAR FROM f.order_date) AS order_year,  -- Extract year from order date
    p.product_name,                                 -- Product name
    f.sales_amount                                  -- Sales amount for each order
FROM fact_sales f
LEFT JOIN dim_products p
    ON f.product_key = p.product_key
ORDER BY f.order_date;                              -- Chronological order



-- =========================================================
-- Yearly product sales analysis
-- Aggregates total sales for each product by year
-- =========================================================
SELECT 
    EXTRACT(YEAR FROM f.order_date) AS order_year,   -- Extract year from order date
    p.product_name,                                  -- Product name
    SUM(f.sales_amount) AS current_sales             -- Total sales for the product in that year
FROM fact_sales f
LEFT JOIN dim_products p
    ON f.product_key = p.product_key
WHERE order_date is NOT NULL
-- Group data at yearly + product level
GROUP BY
    EXTRACT(YEAR FROM f.order_date),
    p.product_name





-- =========================================================
-- Step 1: Yearly product-level sales
-- Aggregates total sales per product per year
-- =========================================================
WITH yearly_product_sales AS (
    SELECT
        EXTRACT(YEAR FROM f.order_date) AS order_year,  -- Sales year
        p.product_name,                                 -- Product name
        SUM(f.sales_amount) AS current_sales            -- Total yearly sales
    FROM fact_sales f
    LEFT JOIN dim_products p
        ON f.product_key = p.product_key
    WHERE f.order_date IS NOT NULL
    GROUP BY
        order_year,
        p.product_name
)

-- =========================================================
-- Step 2: Performance comparison using window functions
-- =========================================================
SELECT
    order_year,                    -- Year
    product_name,                  -- Product
    current_sales,                 -- Sales in that year

    -- Average yearly sales for the product (across all years)
    ROUND(
        AVG(current_sales) OVER (PARTITION BY product_name),
        2
    ) AS avg_sales,

    -- Difference from product's average sales
    ROUND(
        current_sales
        - AVG(current_sales) OVER (PARTITION BY product_name),
        2
    ) AS diff_avg,

    -- Classification vs average performance
    CASE
        WHEN current_sales
             - AVG(current_sales) OVER (PARTITION BY product_name) > 0
            THEN 'Above Avg'
        WHEN current_sales
             - AVG(current_sales) OVER (PARTITION BY product_name) < 0
            THEN 'Below Avg'
        ELSE 'Avg'
    END AS avg_change,

    -- Previous year's sales (year-over-year comparison)
    LAG(current_sales) OVER (
        PARTITION BY product_name
        ORDER BY order_year
    ) AS previous_year,

    -- Difference from previous year's sales
    current_sales
    - LAG(current_sales) OVER (
        PARTITION BY product_name
        ORDER BY order_year
    ) AS diff_py,

    -- Year-over-year performance change
    CASE
        WHEN current_sales
             - LAG(current_sales) OVER (PARTITION BY product_name ORDER BY order_year) > 0
            THEN 'Increase'
        WHEN current_sales
             - LAG(current_sales) OVER (PARTITION BY product_name ORDER BY order_year) < 0
            THEN 'Decrease'
        ELSE 'No Change'
    END AS previous_change

FROM yearly_product_sales;
