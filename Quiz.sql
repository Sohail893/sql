/*Task 1 — Build the Sales Detail Dataset (6 marks)
Management needs a detailed sales dataset for analysis. Return one row per order item containing:
order_id and order_date
customer full name
store name
staff full name
product name
category name
brand name
quantity, list_price, discount
calculated net_line_revenue

Include only completed orders (order_status = 4). Sort the result from newest order to oldest.*/
select
    o.order_id,
    o.order_date,
    c.first_name + ' ' + c.last_name as customer_name,
    s.store_name,
    st.first_name + ' ' + st.last_name as staff_name,
    p.product_name,
    cat.category_name,
    b.brand_name,
    oi.quantity,
    oi.list_price,
    oi.discount,
    (oi.quantity * oi.list_price * (1 - oi.discount)) as net_line_revenue
from sales.orders as o
inner join  sales.order_items as oi
    on o.order_id = oi.order_id
inner join  sales.customers as c
    on o.customer_id = c.customer_id
inner join  sales.stores as s
    on o.store_id = s.store_id
inner join  sales.staffs as st
    on o.staff_id = st.staff_id
inner join production.products as p
    on oi.product_id = p.product_id
inner join production.categories as cat
    on p.category_id = cat.category_id
inner join production.brands as b
    on p.brand_id = b.brand_id
where o.order_status = 4
order by o.order_date desc;
 

/* Task 2 — Store Performance Summary (5 marks)
Create a store-level performance report for completed orders showing:
store name
number of distinct orders
total units sold
total net revenue
average order value

Return one row per store and order the stores from highest to lowest total net revenue.*/
select 
    s.store_name,
    count(distinct o.order_id) as total_orders,
    sum(oi.quantity) as total_units_sold,
    sum(oi.quantity * oi.list_price * (1 - oi.discount)) as total_net_revenue,
    sum(oi.quantity * oi.list_price * (1 - oi.discount))
        / count(distinct o.order_id) as average_order_value
from sales.orders as o
inner join sales.order_items as oi
    on o.order_id = oi.order_id
inner join sales.stores as s
    on o.store_id = s.store_id
where o.order_status = 4
group by s.store_id, s.store_name
order by total_net_revenue desc;


/*Task 3 — High-Value Customers (5 marks)
Management wants to identify high-value customers. Return customers whose total completed-order spending 
is greater than the average total spending of customers who have completed orders.

Show customer_id, customer name, completed order count, and total spending. 
Order the result by total spending descending.*/
with customer_spending as (
       select
        c.customer_id,
        c.first_name + ' ' + c.last_name as customer_name,
        count(distinct o.order_id) as completed_order_count,
        sum(oi.quantity * oi.list_price * (1 - oi.discount)) as total_spending
       from sales.customers c
         inner join sales.orders o
        on c.customer_id = o.customer_id
    INNER JOIN sales.order_items oi
        on o.order_id = oi.order_id
    where o.order_status = 4

    group by
        c.customer_id,
        c.first_name,
        c.last_name
),
average_spending as (
    select avg(total_spending) as avg_spending
    from customer_spending
)
 select
     cs.customer_id,
     cs.customer_name,
    cs.completed_order_count,
    cs.total_spending
from customer_spending cs
cross join average_spending a
where cs.total_spending > a.avg_spending
order by cs.total_spending desc;
/*Task 4 — Inventory Risk Report (5 marks)
Operations wants to identify inventory risk. Return products where the stock quantity is below 5 in at least one store.

Show product name, store name, current quantity, category name, and brand name. 
Products with zero stock should appear first, followed by the lowest remaining quantities.*/

select
    p.product_name,
    s.store_name,
    st.quantity as current_quantity,
    c.category_name,
    b.brand_name
from production.stocks as st
inner join production.products as p
    on st.product_id = p.product_id
inner join sales.stores as s
    on st.store_id = s.store_id
inner join production.categories as c
    on p.category_id = c.category_id
inner join production.brands as b
    on p.brand_id = b.brand_id
where st.quantity < 5
order by
    case when st.quantity = 0 
    then 0 else 1 end,
    st.quantity asc;

/*Task 5 — Top Products Within Each Category (6 marks)
For each product category, identify the top 3 products by total net revenue from completed orders.

Return category name, product name, total units sold, total net revenue, and the product's
position within its category. Tied products must receive the 
same position and the next position should not contain gaps.*/

with product_sales as (
    select
        c.category_name,
        p.product_name,
        sum(oi.quantity) as total_units_sold,
        sum(oi.quantity * oi.list_price * (1 - oi.discount)) as total_net_revenue
    from sales.orders as o
    join sales.order_items as oi
        on o.order_id = oi.order_id
    join production.products as p
        on oi.product_id = p.product_id
    join production.categories as c
        on p.category_id = c.category_id
    where o.order_status = 4
    group by
        c.category_name,
        p.product_id,
        p.product_name
),
ranked_products as (
    select
        category_name,
        product_name,
        total_units_sold,
        total_net_revenue,
        dense_rank() over (
            partition by category_name
            order by total_net_revenue desc
        ) as product_position
    from product_sales
)
select
    category_name,
    product_name,
    total_units_sold,
    total_net_revenue,
    product_position
from ranked_products
where product_position <= 3
order by category_name, product_position;

/*Task 6 — Monthly Sales Trend (6 marks)
Create a monthly sales trend for completed orders.

For each calendar month return:
year
month
total net revenue
previous month's total net revenue
revenue change from the previous month

The first month may have NULL for the previous-month comparison. Sort chronologically.*/

with monthly_sales as (
    select
       year(o.order_date) as year,
       month(o.order_date) as month,
       sum(oi.quantity * oi.list_price * (1 - oi.discount)) as total_net_revenue
    from sales.orders as o
    inner join sales.order_items as oi
        on o.order_id = oi.order_id
    where o.order_status = 4
    group by
        year(o.order_date),
        month(o.order_date)
),
monthly_comparison as (
    select
        year,
        month,
        total_net_revenue,
        lag(total_net_revenue) over (
            order by year, month
        ) as previous_month_revenue
    from monthly_sales
)
select
    year,
    month,
    total_net_revenue,
    previous_month_revenue,
    total_net_revenue - previous_month_revenue as revenue_change
from monthly_comparison
order by year, month;


/* Reusable Reporting View (4 marks)
Create a view named sales.vw_customer_sales_summary that returns one row per customer and includes:
customer_id
customer full name
total number of completed orders
total units purchased
total net revenue
most recent completed order date

Customers with no completed orders must still be represented where possible, 
with appropriate zero/NULL values.*/

create view sales.vw_customer_sales_summary
as
select
    c.customer_id,
    c.first_name + ' ' + c.last_name as customer_name,
    count(distinct o.order_id) as total_completed_orders,
    coalesce(sum(oi.quantity), 0) as total_units_purchased,
    coalesce(
        sum(oi.quantity * oi.list_price * (1 - oi.discount)),
        0
    ) as total_net_revenue,
    max(o.order_date) as most_recent_completed_order_date
from sales.customers as c
left join sales.orders as o
    on c.customer_id = o.customer_id
    and o.order_status = 4
left join sales.order_items as oi
    on o.order_id = oi.order_id
group by
    c.customer_id,
    c.first_name,
    c.last_name;

 /*Task 8 — Safe Data Modification (4 marks)
A customer with customer_id = 1 has requested that their phone number be changed to '(999) 555-0101'.

Write SQL that performs this update inside an explicit transaction.
Include a validation query after the UPDATE and show how the change
can be rolled back during testing so the assessment database is not permanently changed.*/


begin transaction;

update sales.customers
set phone = '(999) 555-0101'
where customer_id = 1;

-- validation
select
    customer_id,
    first_name,
    last_name,
    phone
from sales.customers
where customer_id = 1;














