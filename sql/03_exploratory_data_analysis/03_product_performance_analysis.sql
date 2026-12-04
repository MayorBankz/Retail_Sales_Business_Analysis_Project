-- ============================================================================
-- PRODUCT PERFORMANCE ANALYSIS (EXPLORATORY DATA ANALYSIS) 
-- DATE: 01/12/2026.
-- ============================================================================

-- ============================================================================
-- 1. Product Revenue Performance
-- ============================================================================

-- Business Scenario: Management wants to identify the products generating the 
-- highest revenue and understand which products contribute most to the 
-- company's sales:

-- Business question: Which products generate the highest revenue?

with product_details as (
select 
	p.product_id,
    p.product_name,
    c.category_name,
	sum(oi.quantity) as total_quantity,
    sum(oi.quantity * oi.unit_price * (1 - oi.discount_pct)) as total_revenue
from products as p
join order_items as oi
	on p.product_id = oi.product_id
join orders as o
	on o.order_id = oi.order_id
join categories as c
	on c.category_id = p.category_id
where o.order_status = 'completed'
group by p.product_id, p.product_name, c.category_name
)
select 
	product_id,
    product_name,
    category_name,
    total_quantity,
    total_revenue,
    dense_rank() over(order by total_revenue desc) as product_rank
from product_details
order by total_revenue desc;

-- KEY FINDINGS:
-- Total products analysed: 55
-- Highest revenue-generating product:
-- Power Bank 10000mAh (#4,751,725.00)
-- Second highest:
-- Electric Kettle (#3,445,925.00)
-- Third highest:
-- Bluetooth Speaker Mini (#2,928,937.50)
-- Lowest revenue-generating product:
-- Bottled water 75cl (#55,637.50)

-- BUSINESS INSIGHTS:
-- Power Bank 10000mAh leads product revenue performance.
-- Electronics accessories has three products among the 
-- top five revenue-generating products.
-- Higher sales quantity does not necessarily translate
-- into higher revenue.
-- Revenue ranking alone does not establish profitability
-- CONCLUSION
-- Product revenue performance varies significantly.
-- Further analysis is required to understand product
-- profitability and category_level contributions


-- ============================================================================
-- 2. Product Revenue CONTRIBUTION
-- ============================================================================
-- Business question: What percentage of total product revenue is contributed
-- by each product

with product_revenue as (
select
	p.product_id,
	p.product_name,
    sum(oi.quantity * oi.unit_price * (1 - oi.discount_pct)) as total_revenue
from products as p
join order_items as oi
	on p.product_id = oi.product_id
join orders as o
	on o.order_id = oi.order_id
where o.order_status = 'completed'
group by p.product_id, p.product_name
),
overall_net_rev as (
select
	product_id,
	product_name,
    total_revenue,
    sum(total_revenue) over() as overall_revenue
from product_revenue
),
rev_contr_pct as (
select
	product_id,
	product_name,
    total_revenue,
    overall_revenue,
    round(total_revenue / nullif(overall_revenue, 0) * 100, 2) as
    rev_contribution
from overall_net_rev
)
select
	product_id,
	product_name,
    total_revenue,
    overall_revenue,
    rev_contribution,
    dense_rank() over(order by total_revenue desc) as prod_rev_rank
from rev_contr_pct;


-- ============================================================================
-- 3. PRODUCT QUANTITY VS REVENUE PERFORMANCE
-- ============================================================================

-- Which products sell the highest quantities, and do those products also 
-- generate the highest revenue?

with product_details as (
select
	p.product_id,
    p.product_name,
    sum(oi.quantity) as total_qty,
    sum(oi.quantity * oi.unit_price * (1 - oi.discount_pct)) as total_revenue
from products as p
join order_items as oi
	on p.product_id = oi.product_id
join orders as o
	on o.order_id = oi.order_id
where o.order_status = 'completed'
group by p.product_id, p.product_name
)
select
	product_id,
    product_name,
    total_qty,
    total_revenue,
    dense_rank() over(order by total_qty desc) as product_rank,
    dense_rank() over(order by total_revenue desc) as revenue_rank
from product_details
order by product_rank;

-- ============================================================================
-- 4. CATEGORY PERFORMANCE ANALYSIS
-- ============================================================================

-- Business question: Which product categories generate the highest revenue, 
-- and which categories contribute the most to total units sold?

with category_details as (
select
	c.category_name,
    sum(oi.quantity) as total_quantity,
    sum(oi.quantity * oi.unit_price * (1 - oi.discount_pct)) as total_revenue
from categories as c
join products as p
	on c.category_id = p.category_id
join order_items as oi
	on oi.product_id = p.product_id
join orders as o
	on o.order_id = oi.order_id
where o.order_status = 'completed'
group by c.category_name
),
overall_revenue as (
select
	category_name,
    total_quantity,
    total_revenue,
    sum(total_revenue) over() as overall_rev,
    sum(total_quantity) over() as overall_quantity
from category_details
),
rev_pct_contri as (
select
	category_name,
    total_quantity,
    total_revenue,
    overall_rev,
    round(total_revenue / nullif(overall_rev, 0) * 100, 2) as rev_cont_pct,
    round(total_quantity / nullif(overall_quantity, 0) * 100, 2) as
    quantity_contribution_pct
from overall_revenue
)
select
	category_name,
    total_quantity,
    total_revenue,
    overall_rev,
    rev_cont_pct,
    quantity_contribution_pct,
    dense_rank() over(order by total_revenue desc) as category_rank
from rev_pct_contri;

-- KEY FINDINGS:
-- Beverages has the highest quantity contribution at 14.11%, with 1,812 units sold.
-- Snacks follows at 13.83% with 1776 units
-- Electronic Accessories contributes 13.14% of total units
-- Baby care has the lowest quantity contribution at 8.50%.

-- ============================================================================
-- 5. CATEGORY AVERAGE SELLING PRICE
-- ============================================================================

-- Business question: what is the average revenue generated per unit sold by
-- each category?

with category_details as (
select
	c.category_id,
    c.category_name,
    sum(oi.quantity) as total_quantity,
    sum(oi.quantity * oi.unit_price * (1 - oi.discount_pct)) as total_revenue
from categories as c
join products as p
	on c.category_id = p.category_id
join order_items as oi
	on oi.product_id = p.product_id
join orders as o
	on o.order_id = oi.order_id
where o.order_status = 'completed'
group by c.category_id, c.category_name
)
select
	category_id,
    category_name,
    total_quantity,
    total_revenue,
    round(total_revenue / nullif(total_quantity, 0), 2) as avg_rev_per_unit
from category_details;

-- ============================================================================
-- 6. PRODUCT PROFITABILITY ANALYSIS
-- ============================================================================

-- Business question: Which products generate the highest gross 
-- profit?

with product_details as (
select
	p.product_id,
    p.product_name,
    p.unit_cost,
    sum(oi.quantity) as total_quantity,
    sum(oi.quantity * oi.unit_price * (1 - oi.discount_pct)) as total_revenue,
    sum(oi.quantity * p.unit_cost) as total_cost_of_goods_sold
from products as p
join order_items as oi
	on p.product_id = oi.product_id
join orders as o
	on o.order_id = oi.order_id
where o.order_status = 'completed'
group by p.product_id, p.product_name, p.unit_cost
),
gross_calc as (
select
	product_id,
    product_name,
    unit_cost,
    total_quantity,
    total_revenue,
    total_cost_of_goods_sold,
    total_revenue - total_cost_of_goods_sold as gross_profit
from product_details
)
select
	product_id,
    product_name,
    unit_cost,
    total_quantity,
    total_revenue,
    total_cost_of_goods_sold,
    gross_profit,
    dense_rank() over(order by gross_profit desc) as gross_rank
from gross_calc;
    
-- Revenue: Money generated from sales after discounts
-- COGS: Direct cost of the products sold
-- Gross Profit: Revenue remaining after deducting COGS.
-- Gross profit margin: Gross profit expressed as a percentage of revenue.

-- ============================================================================
-- 7. GROSS PROFIT MARGIN 
-- ============================================================================

-- Business question: Which products generate the highest gross profit margin?

with product_details as (
select
	p.product_id,
    p.product_name,
    p.unit_cost,
    sum(oi.quantity) as total_quantity,
    sum(oi.quantity * oi.unit_price * (1 - oi.discount_pct)) as total_revenue,
    sum(oi.quantity * p.unit_cost) as total_cost_of_goods_sold
from products as p
join order_items as oi
	on p.product_id = oi.product_id
join orders as o
	on o.order_id = oi.order_id
where o.order_status = 'completed'
group by p.product_id, p.product_name, p.unit_cost
),
gross_calc as (
select
	product_id,
    product_name,
    unit_cost,
    total_quantity,
    total_revenue,
    total_cost_of_goods_sold,
    total_revenue - total_cost_of_goods_sold as gross_profit
from product_details
),
gross_profit_calc as(
select
	product_id,
    product_name,
    unit_cost,
    total_quantity,
    total_revenue,
    total_cost_of_goods_sold,
    gross_profit,
    round(gross_profit / nullif(total_revenue, 0) * 100, 2) as gross_profit_margin
    from gross_calc
)
select 
	product_id,
    product_name,
    unit_cost,
    total_quantity,
    total_revenue,
    total_cost_of_goods_sold,
    gross_profit,
    gross_profit_margin,
    dense_rank() over(order by gross_profit desc) as gross_profit_amount_rank,
    dense_rank() over(order by gross_profit_margin desc) as gross_profit_margin_rank
from gross_profit_calc;

-- ============================================================================
-- 8. CATEGORY PROFITABILITY ANALYSIS
-- ============================================================================

-- which product categories generate the highest gross profit and gross profi 
-- margin?

with category_details as (
select
	c.category_id,
	c.category_name,
    sum(oi.quantity) as total_quantity_sold,
    sum(oi.quantity * oi.unit_price * (1 - oi.discount_pct)) as total_net_rev,
    sum(oi.quantity * p.unit_cost) as total_cost_of_goods_sold
from categories as c
join products as p
	on c.category_id = p.category_id
join order_items as oi
	on p.product_id = oi.product_id
join orders as o
	on o.order_id = oi.order_id
where o.order_status = 'completed'
group by c.category_id, c.category_name
),
gross_profit_calc as (
select
	category_id,
    category_name,
    total_quantity_sold,
    total_net_rev,
    total_cost_of_goods_sold,
     total_net_rev - total_cost_of_goods_sold as gross_profit
from category_details
),
gross_profit_margin_calc as (
select
	category_id,
    category_name,
    total_quantity_sold,
    total_net_rev,
    total_cost_of_goods_sold,
    gross_profit,
     round(gross_profit / nullif(total_net_rev, 0) * 100, 2) as gross_profit_margin
from gross_profit_calc
)
select
	category_id,
    category_name,
    total_quantity_sold,
    total_net_rev,
    total_cost_of_goods_sold,
    gross_profit,
    gross_profit_margin,
    dense_rank() over(order by gross_profit desc) as gross_profit_rank,
    dense_rank() over(order by gross_profit_margin desc) as margin_rank
from gross_profit_margin_calc;

-- KEY FINDINGS:
-- Electronics Accessories ranks first, generating #5,437,362.50 gross profit
-- Kitchenware ranks second, generating #4,012,060.
-- Snacks generates the lowest gross profit at #591,409.50
-- Electronics Accessories and Kitchenware together generate #9,499,422.50 gross profit.

-- Gross Profit Margin by Category
-- KEY FINDINGS:
-- Snacks has the highest gross profit margin at 46.60%.
-- Electronics Accessories follows at 42.03%.
-- Beverages has the lowest gross profit margin at 32.81%
-- This means Snacks retains approximately #46.60 in gross profit for every #100 of net
-- revenue, before other operating expenses. 




    