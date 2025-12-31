-- =========================================================
-- Step 1: Aggregate total sales by product category
-- =========================================================
WITH category_sales AS (
    SELECT 
        p.category,                      -- Product category
        SUM(f.sales_amount) AS total_sales  -- Total sales for each category
    FROM fact_sales f
    LEFT JOIN dim_products p
        ON f.product_key = p.product_key
    GROUP BY p.category
)

-- =========================================================
-- Step 2: Calculate overall sales and category contribution
-- =========================================================
SELECT
    category,                            -- Product category
    total_sales,                         -- Sales for this category

    -- Total sales across all categories
    SUM(total_sales) OVER () AS overall_sales,

    -- Percentage contribution of each category to overall sales
    CONCAT(
        ROUND(
            (total_sales / SUM(total_sales) OVER ()) * 100,
            2
        ),
        '%'
    ) AS percentage_of_total

FROM category_sales;
