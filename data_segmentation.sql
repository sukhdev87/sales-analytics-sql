-- =========================================================
-- Step 1: Create product segments based on product cost
-- Each product is categorized into a cost range
-- =========================================================
WITH product_segments AS (
    SELECT
        product_key,            -- Unique product identifier
        product_name,           -- Product name
        cost,                   -- Product cost

        -- Assign cost range buckets
        CASE 
            WHEN cost < 100 THEN 'Below 100'
            WHEN cost BETWEEN 100 AND 500 THEN '100-500'
            WHEN cost BETWEEN 501 AND 1000 THEN '500-1000'
            ELSE 'Above 1000'
        END AS cost_range

    FROM dim_products
)

-- =========================================================
-- Step 2: Count number of products in each cost range
-- =========================================================
SELECT
    cost_range,                        -- Cost bucket
    COUNT(product_key) AS total_products  -- Number of products in that bucket
FROM product_segments
GROUP BY cost_range
ORDER BY total_products DESC;          -- Show most common ranges first




-- =========================================================
-- Step 1: Aggregate customer spending and activity lifespan
-- =========================================================
WITH customer_spending AS (
    SELECT
        c.customer_key,                -- Unique customer identifier

        -- Total amount spent by the customer
        SUM(f.sales_amount) AS total_spending,

        -- First and last order dates
        MIN(f.order_date) AS first_order,
        MAX(f.order_date) AS last_order,

        -- Customer lifespan in months (completed months)
        (
            EXTRACT(YEAR FROM AGE(MAX(f.order_date), MIN(f.order_date))) * 12
            + EXTRACT(MONTH FROM AGE(MAX(f.order_date), MIN(f.order_date)))
        ) AS lifespan_months

    FROM fact_sales f
    LEFT JOIN dim_customers c
        ON f.customer_key = c.customer_key

    GROUP BY c.customer_key
)

-- =========================================================
-- Step 2: Classify customers into segments
-- based on lifespan and total spending
-- =========================================================
SELECT
    customer_segment,                   -- Customer category
    COUNT(customer_key) AS total_customers  -- Number of customers in each segment
FROM (
    SELECT
        customer_key,
        total_spending,
        lifespan_months,

        -- Customer segmentation logic
        CASE 
            WHEN lifespan_months >= 12 AND total_spending > 5000 THEN 'VIP'
            WHEN lifespan_months >= 12 AND total_spending <= 5000 THEN 'Regular'
            ELSE 'New'
        END AS customer_segment

    FROM customer_spending
) t
GROUP BY customer_segment
ORDER BY total_customers DESC;          -- Largest segment first
