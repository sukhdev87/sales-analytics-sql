-- Cumulative Analysis


SELECT
order_date,
sales_amount,
sum(sales_amount) over(partition by EXTRACT(month FROM order_date) 
ORDER by order_date)

from fact_sales







SELECT
    order_month,            -- Month (truncated to first day of the month)
    total_sales,            -- Total sales for that month

    -- Running (cumulative) total of sales within the same year
    SUM(total_sales) OVER (
        PARTITION BY EXTRACT(YEAR FROM order_month)  -- Reset cumulative total every year
        ORDER BY order_month                          -- Accumulate month by month
    ) AS running_total,

    -- Running (cumulative) average of monthly average price within the same year
    ROUND(
        AVG(avg_price) OVER (
            PARTITION BY EXTRACT(YEAR FROM order_month)  -- Reset every year
            ORDER BY order_month                          -- Calculate running average over months
        ),
        2                                                -- Round to 2 decimal places
    ) AS running_price

FROM (
    SELECT
        -- Convert order_date to month level (e.g., 2024-03-15 → 2024-03-01)
        DATE_TRUNC('month', order_date) AS order_month,

        -- Total sales in that month
        SUM(sales_amount) AS total_sales,

        -- Average price for that month (simple average, not weighted)
        AVG(price) AS avg_price

    FROM fact_sales
    WHERE order_date IS NOT NULL           -- Ignore records with missing dates
    GROUP BY DATE_TRUNC('month', order_date)
) t

-- Sort result chronologically by month
ORDER BY order_month;


