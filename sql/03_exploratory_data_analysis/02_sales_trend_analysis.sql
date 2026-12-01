-- ============================================================================
-- SALES TREND ANALYSIS (EXPLORATORY DATA ANALYSIS) 
-- DATE: 30/11/2026.
-- ============================================================================

-- ============================================================================
-- 1. MONTHLY REVENUE TREND
-- ============================================================================

-- How does the business's net revenue change from month to month?

select 
	year(o.order_date) as order_year,
    monthname(o.order_date) as order_month,
    sum(oi.quantity * oi.unit_price * (1 - oi.discount_pct)) as total_net_rev
from orders as o
join order_items as oi
	on o.order_id = oi.order_id
where o.order_status = 'completed'
group by order_year, order_month
order by order_year, order_month
;

-- ============================================================================
-- 2. MONTH-OVER-MONTH (MoM) REVENUE GROWTH
-- ============================================================================

-- By what percentage did revenue increase or decrease compared with the
-- previous month

with monthly_revenue as (
select
	year(o.order_date) as order_year,
	month(o.order_date) as order_month,
    sum(oi.quantity * oi.unit_price * (1 - oi.discount_pct)) as total_revenue
from orders as o
join order_items as oi
	on o.order_id = oi.order_id
where o.order_status = 'completed'
group by order_year, order_month
),
last_month_rev as (
select
	order_year,
	order_month,
    total_revenue,
    lag(total_revenue) over(order by order_year, order_month) as prev_revenue
from monthly_revenue
)
select
	order_year,
	order_month,
    total_revenue,
    prev_revenue,
    round((total_revenue - prev_revenue) / nullif(prev_revenue, 0) * 100, 2) as growth_percentage
from last_month_rev;

-- ============================================================================
-- 3. MONTHLY REVENUE RANKING
-- ============================================================================

-- Identify the highest and lowest revenue months
-- Business question: Which months generated the highest and lowest net revenue
-- throughout the dataset?

with monthly_revenue as (
select
	year(o.order_date) as order_year,
    month(o.order_date) as order_month,
    monthname(o.order_date) as month_name,
    sum(oi.quantity * oi.unit_price * (1 - oi.discount_pct)) as total_revenue
from orders as o
join order_items as oi
	on o.order_id = oi.order_id
where o.order_status = 'completed'
group by year(o.order_date), month(o.order_date), monthname(o.order_date)
)
select
	order_year,
    order_month,
    month_name,
    total_revenue,
    dense_rank() over(order by total_revenue desc) as revenue_rank
from monthly_revenue
order by order_year, order_month;

-- The ranking is based on revenue across the entire dataset, not separately within
-- each year.

-- ============================================================================
-- 4. YEAR-OVER-YEAR (YOY) REVENUE GROWTH
-- ============================================================================

-- Business question: How much did the business's annual net revenue increase
-- or decrease compared with the previous year?

with annual_revenue as (
select
	year(o.order_date) as order_year,
    sum(oi.quantity * oi.unit_price * (1 - oi.discount_pct)) as total_revenue
from orders as o
join order_items as oi
	on o.order_id = oi.order_id
where o.order_status = 'completed'
group by order_year
),
prev_year_rev as (
select
	order_year,
    total_revenue,
    lag(total_revenue) over(order by order_year) as prev_revenue
from annual_revenue
)
select
	order_year,
    total_revenue,
    prev_revenue,
    (total_revenue - prev_revenue) / nullif(prev_revenue, 0) as yoy_growth
from prev_year_rev;

-- ============================================================================
-- 5. YEAR-TO-DATE COMPARABLE REVENUE
-- ============================================================================

-- Business question: How did revenue from January to September 2026 compare 
-- with revenue from January to September 2025?

with comparable_revenue as (
select
	sum( case when o.order_date >= '2025-01-01'
		and o.order_date < '2025-10-01'
		then oi.quantity * oi.unit_price * (1 - oi.discount_pct)
        else 0
        end) as revenue_2025,
	sum(case when o.order_date >= '2026-01-01'
		and o.order_date < '2026-10-01'
		then oi.quantity * oi.unit_price * (1 - oi.discount_pct)
        else 0
        end) as revenue_2026
from orders as o
join order_items as oi
	on o.order_id = oi.order_id
where o.order_status = 'completed'
)
select
	revenue_2025,
    revenue_2026,
    revenue_2026 - revenue_2025 as revenue_difference,
    round((revenue_2026 - revenue_2025) / nullif(revenue_2025, 0) * 100,
    2) as growth_percentage
from comparable_revenue;

-- Key findings:
-- Jan-Sep 2025 Revenue: #17,349,882.75
-- Jan-Sep 2026 Revenue: #16,858,378.00
-- Revenue Difference: -#491,504.75
-- Revenue Growth: -2.83%

-- Business Insight:
-- Revenue declined by 2.83% in January-September 2026
-- compared with the corresponding period in 2025.

-- ============================================================================
-- 6. QUARTERLY REVENUE TREND
-- ============================================================================

-- Business scenario: Management wants to understand how revenue is distributed
-- across the four quarters of the year to identify seasonal patterns and 
-- periods of stronger or weaker sales performance

with quarterly_revenue as (
select
	year(o.order_date) as order_year,
	quarter(o.order_date) as quarterly_order,
    sum(oi.quantity * unit_price * (1 - oi.discount_pct)) as total_revenue
from orders as o
join order_items as oi
	on o.order_id = oi.order_id
where o.order_status = 'completed'
group by order_year, quarterly_order
)
select
	order_year,
    quarterly_order,
    total_revenue,
    dense_rank() over(partition by order_year order by total_revenue desc) as revenue_rank
from quarterly_revenue
order by order_year, quarterly_order;

-- key findings:
-- 2025:
-- 	Highest revenue: Q4 (#6,183,489.50)
-- Lowest revenue: Q1 (#5,530,199.00)
-- 2026:
-- Highest revenue: Q1 (#6,393,888.50)
-- Lowest revenue: Q2 (#4,512,188.50)

-- Business Insights:
-- Q4 was the strongest quarter in 2025.
-- Q1 was the strongest quarter in 2026.
-- Revenue declined significantly in Q2 but recovered in Q3 2026.

-- Note:
-- 2026 Q4 is unavailable because the dataset covers January 2025 to 
-- September 2026.

-- ============================================================================
-- 7. WEEKDAY SALES PERFORMANCE
-- ============================================================================

-- Business question: Which days of the week record the highest revenue and
-- order volume?

with weekday_revenue as (
select
    dayname(o.order_date) as weekday,
    count(distinct o.order_id) as total_orders,
    sum(oi.quantity) as total_quantity,
    sum(oi.quantity * oi.unit_price * (1 - oi.discount_pct)) as total_revenue
from orders as o
join order_items as oi
	on o.order_id = oi.order_id
where o.order_status = 'completed'
group by weekday
)
select
	weekday,
    total_orders,
    total_quantity,
    total_revenue,
    dense_rank() over(order by total_revenue desc) as weekdays_rank
from weekday_revenue;

-- Key Findings
-- Highest revenue: Wednesday (#6,317,946.00)
-- Lowest revenue: Monday (#5,033,351.00)
-- Highest order volume: Thursday (350 orders)
-- Highest units sold: Friday (1,933 units)

-- BUSINESS INSIGHTS
-- Wednesday generated the highest revenue despite not
-- recording the highest number of orders.
-- Thursday recorded the highest order volume but ranked
-- second in revenue
-- Monday recorded the lowest revenue.

-- CONCLUSION
-- Order volume, units sold and revenue do not necessarily 
-- follow the same pattern across weekdays.

-- ============================================================================
-- 8. MONTLY ORDER VOLUME TREND
-- ============================================================================

-- Business question: How does the number of completed orders change from month
-- to month?

with monthly_details as ( 
select
	year(o.order_date) as order_year,
    month(o.order_date) as order_month,
    count(distinct oi.order_id) as total_orders,
    sum(oi.quantity) as total_quantity
from orders as o
join order_items as oi
	on o.order_id = oi.order_id
where o.order_status = 'completed'
group by order_year, order_month
),
prev_month_orders as (
select
	order_year,
    order_month,
    total_orders,
    total_quantity,
    lag(total_orders) over(order by order_year, order_month) as prev_orders
from monthly_details
)
select
	order_year,
    order_month,
    total_orders,
    total_quantity,
    prev_orders,
    round((total_orders - prev_orders) / nullif(prev_orders, 0) * 100, 2) as mom_growth
from prev_month_orders;

-- KEY FINDINGS
-- 2025:
-- Highest monthly orders: May (122)
-- Lowest monthly orders: April (82)
-- Highest MoM growth: May (+48.78%)
-- Largest MoM decline: April (-29.91%)

-- 2026:
-- Highest monthly orders: July (127)
-- Lowest monthly orders: June (87)
-- Highest MoM growth: July (+45.98%)
-- Largest MoM decline: June (-23.01%)

-- BUSINESS INSIGHTS:
-- May 2025 recorded a strong recovery in order volume
-- July 2026 recorded the highest monthly order volume
-- across the dataset
-- September 2026 maintained the same order volume as
-- August 2026.
-- Significant order-volume fluctuations occurred throughout
-- both years.

-- CONCLUSION:
-- Monthly order volume experienced periods of growth and
-- decline rather than following a consistent upward or 
-- downward trend.

-- ============================================================================
-- 9. REVENUE vs ORDER VOLUME TREND 
-- ============================================================================

-- Business question: Are increases in order volume accompanied by increases in
-- revenue?.

with monthly_details as (
select
	year(o.order_date) as order_year,
	month(o.order_date) as order_month,
	count(distinct oi.order_id) as total_completed_orders,
    sum(oi.quantity * oi.unit_price * (1 - oi.discount_pct)) as total_net_rev
from orders as o
join order_items as oi
	on o.order_id = oi.order_id
where o.order_status = 'completed'
group by order_year, order_month
),
average_order as (
select
	order_year,
    order_month,
    total_completed_orders,
    total_net_rev,
    round(total_net_rev / total_completed_orders, 2) as avg_ord_val
from monthly_details
),
previous_net_rev as (
select
	order_year,
    order_month,
    total_completed_orders,
    total_net_rev,
    avg_ord_val,
    lag(total_net_rev) over(order by order_year, order_month) as prev_net_rev
from average_order
),
prev_ord as (
select
	order_year,
    order_month,
    total_completed_orders,
    total_net_rev,
    avg_ord_val,
    prev_net_rev,
    lag(total_completed_orders) over(order by order_year, order_month) as prev_ord
from previous_net_rev
)
select
	order_year,
    order_month,
    total_completed_orders,
    total_net_rev,
    avg_ord_val,
    prev_net_rev,
    prev_ord,
    round((total_net_rev - prev_net_rev) / nullif(prev_net_rev, 0) * 100, 2) as
    mom_rev_growth,
    round((total_completed_orders - prev_ord) / nullif(prev_ord, 0) * 100, 2) as 
    mom_ord_growth
from prev_ord;

-- KEY FINDINGS:
-- 2025:
-- Highest monthly revenue: May (#2,656,840.00)
-- Lowest monthly revenue: February (#1,298,595.00)
-- Highest MoM revenue growth: March (+99.31%)
-- Largest MoM revenue decline: April (-36.00%)

-- 2026:
-- Highest monthly revenue: August (#2,251,958.50)
-- Lowest monthly revenue: June (#1,396,738.50)
-- Highest MoM revenue growth: July (+48.19%)
-- Largest MoM revenue decline: April (-32.04%)

-- BUSINESS INSIGHTS:
-- Revenue growth does not always correspond with order volume growth
-- August 2026 recorded revenue growth despite a decline in completed
-- order volume.
-- September 2026 recorded a revenue decline despite maintaining
-- the previous month's order volume.
-- Changes in Average Order Value contributed to differences between 
-- revenue and order growth.

-- CONCLUSION 
-- Monthly revenue performance is influenced by both transaction volume 
-- and the average value of transactions.