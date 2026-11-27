CREATE DATABASE rfm_project;
use rfm_project

# creating customers table under rfm database

create table customers (
	customer_id Int primary key,
    signup_date date,
    state varchar(20),
    acquisition_channel varchar(50)
);
# creating orders table

create table orders (
 order_id int,
 customer_id int,
 order_date datetime,
 status varchar (20),
 discount_code varchar(30),
 payment_method varchar(30),
 shipping_fee decimal(6,2)
);
USE rfm_project;
SHOW TABLES;

# load customers table 

describe customers;
select count(*) from customers;
select * from customers limit 5;

# load orders table

DESCRIBE orders;
select count(*) from orders;
select count(distinct order_id) from orders;

# create order_items table

CREATE TABLE order_items (
    order_id INT,
    product_id INT,
    quantity INT,
    unit_price DECIMAL(10,2),
    discount_amount DECIMAL(10,2)
);
# load order_items table
describe order_items;
select count(*) from order_items;
select count(*) from order_items where unit_price is null;

# note-order_items: the import wizard skipped the 199 rows with a blank unit_price, so the SQL table has 15,409 rows. This matches the cleaned data in Python, where the same 199 rows were dropped.

# create products table
CREATE TABLE products (
    product_id INT PRIMARY KEY,
    product_name VARCHAR(100),
    category VARCHAR(50),
    list_price DECIMAL(10,2),
    unit_cost DECIMAL(10,2)
);

# load product table 
select count(*) from products;
select * from products limit 5;

# checking data - Does every order belong to a real customer?

select count(*) as orders_without_customers
from orders o
left join customers c on o.customer_id=c.customer_id
where c.customer_id is null;

# conclusion - 0 orders without customers

# building rfm query

#A- one clean row per order, with its total value

with clean_orders as(
	select distinct order_id,customer_id,order_date
    from orders
    where status='completed'
) 
select co.order_id,co.customer_id,co.order_date,sum(oi.unit_price*oi.quantity-oi.discount_amount) as order_value
from clean_orders co
join order_items oi on co.order_id=oi.order_id
group by co.order_id,co.customer_id,co.order_date
LIMIT 10;

# matching total revenue against python

with clean_orders as(
	select distinct order_id,customer_id,order_date
    from orders
    where status='completed'
),
order_totals as(
select co.order_id,co.customer_id,co.order_date,sum(oi.unit_price*oi.quantity-oi.discount_amount) as order_value
from clean_orders co
join order_items oi on co.order_id=oi.order_id
group by co.order_id,co.customer_id,co.order_date
)
select count(*) as orders,
	round(sum(order_value),1) as total_revenue
from order_totals;

# conclusion - total revenue is 1858121

# calculating recency, frequncy and monetary values

with clean_orders as(
	select distinct order_id,customer_id,order_date
    from orders
    where status='completed'
),
order_totals as(
select co.order_id,co.customer_id,co.order_date,sum(oi.unit_price*oi.quantity-oi.discount_amount) as order_value
from clean_orders co
join order_items oi on co.order_id=oi.order_id
group by co.order_id,co.customer_id,co.order_date
),
rfm_base AS (
    SELECT customer_id,
           TIMESTAMPDIFF(DAY, MAX(order_date),
               (SELECT DATE_ADD(MAX(order_date), INTERVAL 1 DAY) FROM order_totals)) AS recency,
           COUNT(*) AS frequency,
           ROUND(SUM(order_value), 2) AS monetary
    FROM order_totals
    GROUP BY customer_id
)
SELECT * FROM rfm_base
ORDER BY customer_id
LIMIT 10;

# calculating RFM score

with clean_orders as(
	select distinct order_id,customer_id,order_date
    from orders
    where status='completed'
),
order_totals as(
select co.order_id,co.customer_id,co.order_date,sum(oi.unit_price*oi.quantity-oi.discount_amount) as order_value
from clean_orders co
join order_items oi on co.order_id=oi.order_id
group by co.order_id,co.customer_id,co.order_date
),
rfm_base AS (
    SELECT customer_id,
           TIMESTAMPDIFF(DAY, MAX(order_date),
               (SELECT DATE_ADD(MAX(order_date), INTERVAL 1 DAY) FROM order_totals)) AS recency,
           COUNT(*) AS frequency,
           ROUND(SUM(order_value), 2) AS monetary
    FROM order_totals
    GROUP BY customer_id
),
scored as(
	select customer_id,recency,frequency,monetary,
	
	ntile (5) over (order by recency desc,customer_id) as r_score,
    ntile(5) over (order by frequency desc,customer_id) as f_score,
    ntile(5) over (order by monetary desc,customer_id) as m_score
    from rfm_base
    
)
SELECT * FROM scored
ORDER BY customer_id
LIMIT 10;

# creating a view

create or replace view vw_rfm_score as 
with clean_orders as(
	select distinct order_id,customer_id,order_date
    from orders
    where status='completed'
),
order_totals as(
select co.order_id,co.customer_id,co.order_date,sum(oi.unit_price*oi.quantity-oi.discount_amount) as order_value
from clean_orders co
join order_items oi on co.order_id=oi.order_id
group by co.order_id,co.customer_id,co.order_date
),
rfm_base AS (
    SELECT customer_id,
           TIMESTAMPDIFF(DAY, MAX(order_date),
               (SELECT DATE_ADD(MAX(order_date), INTERVAL 1 DAY) FROM order_totals)) AS recency,
           COUNT(*) AS frequency,
           ROUND(SUM(order_value), 2) AS monetary
    FROM order_totals
    GROUP BY customer_id
),
scored as(
	select customer_id,recency,frequency,monetary,
	
	ntile (5) over (order by recency desc,customer_id) as r_score,
    ntile(5) over (order by frequency asc,customer_id) as f_score,
    ntile(5) over (order by monetary asc,customer_id) as m_score
    from rfm_base
    
)
select customer_id,frequency,monetary,recency,r_score,f_score,m_score,
concat(r_score,f_score,m_score) as rfm_score
from scored;

# name or create segments

create or replace view vw_rfm_segments as 
select customer_id,frequency,monetary,recency,r_score,f_score,m_score,
case 
	when r_score>=4 and f_score>=4 then 'Champions'
	WHEN r_score >= 3 AND f_score >= 3 THEN 'Loyal Customers'
	WHEN r_score >= 4 AND f_score <= 2 THEN 'New / Promising'
	WHEN r_score <= 2 AND f_score >= 4 THEN 'Can''t Lose Them'
	WHEN r_score <= 2 AND f_score >= 2 THEN 'At Risk'
	WHEN r_score <= 2 AND f_score <= 1 THEN 'Lost'
	ELSE 'Need Attention'
end as segment
from vw_rfm_score;

#segmentation of customer

SELECT segment, COUNT(*) AS customers
FROM vw_rfm_segments
GROUP BY segment
ORDER BY customers DESC;

# counting total customers -2046

SELECT COUNT(*) AS total_customers
FROM vw_rfm_segments;

# revenue summary by segment

select segment,
	count(*) as customers,
    ROUND(AVG(recency), 1) AS avg_recency,
       ROUND(AVG(frequency), 1) AS avg_frequency,
       ROUND(AVG(monetary), 1) AS avg_monetary,
       ROUND(SUM(monetary), 1) AS total_revenue,
       ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 1) AS customer_pct,
       ROUND(SUM(monetary) * 100.0 / SUM(SUM(monetary)) OVER (), 1) AS revenue_pct
FROM vw_rfm_segments
GROUP BY segment
ORDER BY total_revenue DESC;

# error correction

SHOW FULL TABLES;
drop view rw_rfm_score;

# top 3 customers by revenue from each segments

WITH ranked AS (
    SELECT segment, customer_id, monetary,
           ROW_NUMBER() OVER (PARTITION BY segment ORDER BY monetary DESC) AS rn
    FROM vw_rfm_segments
)
SELECT * FROM ranked
WHERE rn <= 3;

# comparing with my pthon value
# CUSTOMER COUNT - 2046 - CORRECT
SELECT COUNT(*) AS total_customers FROM vw_rfm_segments; 

# MONETARY VALUE - 1858121 - CORRECT
SELECT ROUND(SUM(monetary), 0) AS total_revenue FROM vw_rfm_segments;



