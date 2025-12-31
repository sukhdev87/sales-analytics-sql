-- =========================================================
-- Step 1: Base query
-- Join fact_sales with dim_customers
-- Calculate customer age
-- Remove rows with missing order dates or birthdates
-- =========================================================
WITH base_query AS (
    SELECT
        f.order_number,                         -- Unique order identifier
        f.product_key,                          -- Product identifier
        f.order_date,                           -- Date of the order
        f.sales_amount,                         -- Sales value for the order
        f.quantity,                             -- Quantity sold
        c.customer_key,                         -- Surrogate customer key
        c.customer_number,                      -- Business/customer number

        -- Full customer name
        CONCAT(c.first_name, ' ', c.last_name) AS customer_name,

        -- Customer age calculated from birthdate
        EXTRACT(YEAR FROM AGE(CURRENT_DATE, c.birthdate)) AS age

    FROM fact_sales f
    LEFT JOIN dim_customers c
        ON f.customer_key = c.customer_key

    -- Ensure valid dates for analysis
    WHERE f.order_date IS NOT NULL
      AND c.birthdate IS NOT NULL
),

-- =========================================================
-- Step 2: Customer-level aggregation
-- Aggregate transactional data to customer level
-- Calculate customer lifespan in months
-- =========================================================
customer_aggregation AS (
    SELECT
        customer_key,
        customer_number,
        customer_name,
        age,

        -- Number of unique orders per customer
        COUNT(DISTINCT order_number) AS total_orders,

        -- Total sales across all orders
        SUM(sales_amount) AS total_sales,

        -- Total quantity purchased
        SUM(quantity) AS total_quantity,

        -- Number of distinct products purchased
        COUNT(DISTINCT product_key) AS total_products,

        -- Most recent order date
        MAX(order_date) AS last_order,

        -- Customer lifespan in months (completed months)
        (
            EXTRACT(YEAR FROM AGE(MAX(order_date), MIN(order_date))) * 12
            + EXTRACT(MONTH FROM AGE(MAX(order_date), MIN(order_date)))
        ) AS lifespan_months

    FROM base_query
    GROUP BY
        customer_key,
        customer_number,
        customer_name,
        age
)

-- =========================================================
-- Step 3: Final select
-- Add derived metrics and customer segmentation
-- =========================================================
SELECT
    customer_key,
    customer_number,
    customer_name,
    age,

    -- Age bucket for demographic analysis
    CASE
        WHEN age < 20 THEN 'Below 20'
        WHEN age < 30 THEN 'Below 30'
        WHEN age < 40 THEN 'Below 40'
        WHEN age < 50 THEN 'Below 50'
        WHEN age < 60 THEN 'Below 60'
        WHEN age < 70 THEN 'Below 70'
        WHEN age < 80 THEN 'Below 80'
        ELSE '80+'
    END AS age_group,

    total_orders,          -- Total number of orders
    total_sales,           -- Total sales value
    total_quantity,        -- Total quantity purchased
    total_products,        -- Distinct products purchased
    last_order,            -- Most recent order date

    -- Recency: months since last order (SQL Server DATEDIFF(MONTH) equivalent)
    (
        (EXTRACT(YEAR FROM CURRENT_DATE) - EXTRACT(YEAR FROM last_order)) * 12
        +
        (EXTRACT(MONTH FROM CURRENT_DATE) - EXTRACT(MONTH FROM last_order))
    ) AS recency,

    lifespan_months,       -- Customer lifespan in months

    -- Average Order Value (AOV)
    CASE
        WHEN total_orders = 0 THEN 0
        ELSE total_sales / total_orders
    END AS avg_order_value,

    -- Average monthly sales
    CASE
        WHEN lifespan_months = 0 THEN total_sales
        ELSE ROUND(total_sales / lifespan_months, 2)
    END AS avg_monthly_sales,

    -- Customer segmentation based on lifespan and total sales
    CASE
        WHEN lifespan_months >= 12 AND total_sales > 5000 THEN 'VIP'
        WHEN lifespan_months >= 12 AND total_sales <= 5000 THEN 'Regular'
        ELSE 'New'
    END AS customer_segment

FROM customer_aggregation;
