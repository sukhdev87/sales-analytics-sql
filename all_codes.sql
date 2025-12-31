SELECT *
FROM dim_customers


 Over Time Analysis 

SELECT
EXTRACT(YEAR FROM order_date) AS year,
sum(sales_amount) as total_Sales,
count(distinct customer_key) as total_customers
FROM fact_sales
where order_date is not NULL
GROUP BY EXTRACT(YEAR FROM order_date)
ORDER BY EXTRACT(YEAR FROM order_date)


SELECT
count(distinct order_date) as dates 

FROM fact_sales
where order_date is not NULL and  
EXTRACT(YEAR FROM order_date) = 2014

SELECT
EXTRACT(month FROM order_date) AS months,
sum(sales_amount) as total_Sales,
count(distinct customer_key) as total_customers
FROM fact_sales
where order_date is not NULL
GROUP BY EXTRACT(month FROM order_date)
ORDER BY EXTRACT(month FROM order_date)



SELECT
EXTRACT(YEAR FROM order_date) AS year,
EXTRACT(month FROM order_date) AS months,
sum(sales_amount) as total_Sales,
count(distinct customer_key) as total_customers
FROM fact_sales
where order_date is not NULL
GROUP BY EXTRACT(YEAR FROM order_date),EXTRACT(month FROM order_date)
ORDER BY EXTRACT(YEAR FROM order_date), EXTRACT(month FROM order_date)


SELECT
EXTRACT(month FROM order_date) AS months,
round(avg(sales_amount),2 )as total_Sales,
count(distinct customer_key) as total_customers
FROM fact_sales
where order_date is not NULL
GROUP BY EXTRACT(month FROM order_date)
ORDER BY EXTRACT(month FROM order_date)




SELECT
DATE_TRUNC('year', order_date)AS months,
round(avg(sales_amount),2 )as avg_Sales,
count(distinct customer_key) as total_customers
FROM fact_sales
where order_date is not NULL
GROUP BY DATE_TRUNC('year', order_date)
ORDER BY DATE_TRUNC('year', order_date)



Cumulative Analysis


SELECT
order_date,
sales_amount,
sum(sales_amount) over(partition by EXTRACT(month FROM order_date) 
ORDER by order_date)

from fact_sales



SELECT
    order_month,
    total_sales,
    SUM(total_sales) OVER (
        PARTITION BY EXTRACT(YEAR FROM order_month)
        ORDER BY order_month
    ) AS running_total
FROM (
    SELECT
        DATE_TRUNC('month', order_date) AS order_month,
        SUM(sales_amount) AS total_sales
    FROM fact_sales
    WHERE order_date IS NOT NULL
    GROUP BY DATE_TRUNC('month', order_date)
) t
ORDER BY order_month;



SELECT
    order_month,
    total_sales,
    SUM(total_sales) OVER (
        PARTITION BY EXTRACT(YEAR FROM order_month)
        ORDER BY order_month
    ) AS running_total,

    round(
     avg(avg_price) OVER (
        PARTITION BY EXTRACT(YEAR FROM order_month)
        ORDER BY order_month
    ),2 )AS running_price
FROM (
    SELECT
        DATE_TRUNC('month', order_date) AS order_month,
        SUM(sales_amount) AS total_sales,
        avg(price) as avg_price
        
    FROM fact_sales
    WHERE order_date IS NOT NULL
    GROUP BY DATE_TRUNC('month', order_date)
) t
ORDER BY order_month;



Performance Analysis



SELECT
EXTRACT('year' from f.order_date),
p.product_name,
(f.sales_amount)
from fact_sales f
left join dim_products p
on f.product_key = p.product_key
order by order_date 



SELECT
EXTRACT('year' from f.order_date),
p.product_name,
sum(f.sales_amount) as total_Sales_
from fact_sales f
left join dim_products p
on f.product_key = p.product_key
GROUP by f.order_date , p.product_name
order by order_date 


SELECT 
year(f.order_date) as order_year,
p.product_name,
sum(f.sales_amount) as current_sales
from fact_sales f
left join dim_products p
on f.product_key = p.product_key
GROUP BY
year(f.order_date),
p.product_name


with yearly_product_sales as (SELECT
    EXTRACT(YEAR FROM f.order_date) AS order_year,
    p.product_name,
    SUM(f.sales_amount) AS current_sales
FROM fact_sales f
LEFT JOIN dim_products p
    ON f.product_key = p.product_key
where f.order_date is not null 
GROUP by
    order_year,
    p.product_name)

SELECT
order_year,
product_name,
current_sales,
round(avg(current_sales) over(PARTITION by product_name), 2) as avg_sales,
round(current_sales - avg(current_sales) over(PARTITION by product_name),2) as diff_avg,

case when current_sales - avg(current_sales) over(PARTITION by product_name) > 0 then 'Above Avg'
when current_sales - avg(current_sales) over(PARTITION by product_name) < 0 then 'Below Avg'

else 'Avg'

end avg_change,

LAG(current_sales) over(PARTITION by product_name ORDER by order_year) as pervious_year,
current_sales - LAG(current_sales) over(PARTITION by product_name ORDER by order_year) as diff_py,

case when current_sales - LAG(current_sales) over(PARTITION by product_name ORDER by order_year) > 0 then 'increase'
when current_sales - LAG(current_sales) over(PARTITION by product_name ORDER by order_year) < 0 then 'decrease'

else 'No change'

end pervious_change


from yearly_product_sales



-- part to whole Analysis

with category_sales as(
SELECT 
category,
sum(sales_amount) as total_sales
from fact_sales f
left join dim_products p
on f.product_key = p.product_key
GROUP By category
)

SELECT

category,
total_Sales,
sum(total_sales) over() as overall_sales,
concat(round((total_Sales / SUM(total_Sales) over() )* 100 , 2),'%' )as percentage_of_total

from category_sales



-- Data segmentation
with  product_segments as
(
SELECT
product_key,
product_name,
cost,
CASE 
    WHEN cost < 100 THEN 'Below 100'
    WHEN cost BETWEEN 100 AND 500 THEN '100-500'
    WHEN cost BETWEEN 501 AND 1000 THEN '500-1000'
    ELSE 'Above 1000'
    END AS cost_range
FROM dim_products
)

SELECT
cost_range,
count(product_key) as total_products
from product_segments
GROUP by cost_range
order  by total_products Desc



with customer_spending as 
(SELECT
    c.customer_key,
    SUM(f.sales_amount) AS total_spending,
    MIN(f.order_date) AS first_order,
    MAX(f.order_date) AS last_order,

    (
        EXTRACT(YEAR FROM age(MAX(f.order_date), MIN(f.order_date))) * 12
        + EXTRACT(MONTH FROM age(MAX(f.order_date), MIN(f.order_date)))
    ) AS lifespan_months

FROM fact_sales f
LEFT JOIN dim_customers c
    ON f.customer_key = c.customer_key


GROUP BY c.customer_key)


SELECT
customer_segment,
count(customer_key) as total_customers
from

(SELECT
customer_key,
total_spending,
lifespan_months,

CASE when lifespan_months >= 12 and total_spending > 5000 then 'VIP'
when lifespan_months >= 12 and total_spending <= 5000 then 'Regular'
else 'New'
end customer_segment


from customer_spending
)t  GROUP by customer_segment
ORDER by total_customers Desc


-- building customer report

with base_query as
(SELECT
f.order_number,
f.product_key,
f.order_date,
f.sales_amount,
f.quantity,
c.customer_key,
c.customer_number,

concat(c.first_name ,' ', c.last_name) as customer_name,
EXTRACT(YEAR FROM AGE(CURRENT_DATE, c.birthdate)) AS age

from fact_sales f 
left join dim_customers c
on f.customer_key = c.customer_key
WHERE f.order_date IS NOT NULL
  AND c.birthdate IS NOT NULL
),

customer_aggregation as

(SELECT
customer_key,
customer_number,
customer_name,
age,

count(distinct order_number) as total_orders,
sum(sales_amount) as total_sales,
sum(quantity) as total_quantity,
count(distinct product_key) as total_products,
max(order_date) as last_order,

 
    (
        EXTRACT(YEAR FROM AGE(MAX(order_date), MIN(order_date))) * 12
        + EXTRACT(MONTH FROM AGE(MAX(order_date), MIN(order_date)))
    ) AS lifespan_months
 from base_query


 GROUP by customer_key,
customer_number,
customer_name,
age)

SELECT
customer_key,
customer_number,
customer_name,
age,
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



total_orders,
total_sales,
total_quantity,
total_products,
last_order,
(
  (EXTRACT(YEAR FROM CURRENT_DATE) - EXTRACT(YEAR FROM last_order)) * 12
  +
  (EXTRACT(MONTH FROM CURRENT_DATE) - EXTRACT(MONTH FROM last_order))
)
as receny,
lifespan_months,
case when total_orders = 0 then 0
 ELSE total_Sales/ total_orders 
 end avg_order_value ,

case when lifespan_months = 0 then total_sales 
else round(total_sales / lifespan_months,2)
end as Avg_Monthly_Sales,

CASE when lifespan_months >= 12 and total_sales > 5000 then 'VIP'
when lifespan_months >= 12 and total_sales <= 5000 then 'Regular'
else 'New'
end customer_segment

from customer_aggregation



