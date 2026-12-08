
/*
Project: Sales Store Analysis

Description:
Analyzed store sales data to identify:
1. Top 5 best-selling products by quantity.
2. Products with the highest cancellations.
3. Peak purchase times during the day.
4. Top 5 highest-spending customers.
5. Highest revenue-generating product categories.
6. Return and cancellation rates by product category.
7. Most preferred payment methods.
8. Purchasing behavior across different age groups.
9. Monthly sales trends.
10. Gender-based product category preferences.

Tool: SQL Server (SSMS)
Author: Mann Bhatia
*/

use cleaning;
go
-----------------------------------
-- DATABASE EXPLORATION
-----------------------------------

select * from 
information_schema.tables

-----------------------------------
-- CREATE TABLE
-----------------------------------

if object_id ('sales_store','U') is not null 
	drop table sales_store
go

create table sales_store (
transaction_id varchar(50),
customer_id varchar(50),
customer_name varchar(50),
customer_age int,
gender varchar(50),
product_id varchar(50),
product_name varchar(50),
product_category varchar(50),
quantiy int,
prce float,
payment_mode varchar(50),
purchase_date date,
time_of_purchase time,
status varchar(50)
);

select * from sales_store 

-----------------------------------
-- INSERT DATA INTO TABLE
-----------------------------------
truncate table sales_store 
go

set dateformat dmy
bulk insert sales_store 
from 'C:\Users\user\OneDrive\Documents\sql\cleaning\cleaning2\sales_store.csv'
with (
	format = 'csv',
	firstrow = 2,
	fieldterminator = ',',
	rowterminator = '\n',
	tablock 
)

select * from sales_store

-----------------------------------
-- CREATE A COPY
-----------------------------------

select * 
into store 
from sales_store

select * from store

-----------------------------------
-- DATA CLEANING
-----------------------------------

-- step 1 : check for duplicates 

select transaction_id,
count(*) 
from store 
group by transaction_id 
having count(*) > 1;

select * from store 
where transaction_id in ('TXN240646' ,'TXN342128' ,'TXN855235' ,'TXN981773')

-- entire record is duplicate so delete any of one row

with cte as 
(
select *,
row_number() over(partition by transaction_id order by purchase_date) rn 
from store
)
delete from cte 
where rn > 1
--select * from cte 
--where rn > 1

-- step 2 : correction of headers

exec sp_rename 'store.quantiy','quantity','column';

exec sp_rename 'store.prce','price','COLUMN';

-- step 3 : check datatype (just in case) 

select column_name, data_type 
from information_schema.columns 
where table_name = 'store';

-- step 4 : check null values 

DECLARE @SQL NVARCHAR(MAX) = '';

SELECT @SQL = STRING_AGG(
    'SELECT ''' + COLUMN_NAME + ''' AS ColumnName, 
    COUNT(*) AS NullCount 
    FROM ' + QUOTENAME(TABLE_SCHEMA) + '.store 
    WHERE ' + QUOTENAME(COLUMN_NAME) + ' IS NULL', 
    ' UNION ALL '
)
WITHIN GROUP (ORDER BY COLUMN_NAME)
FROM INFORMATION_SCHEMA.COLUMNS 
WHERE TABLE_NAME = 'store';

-- Execute the dynamic SQL
EXEC sp_executesql @SQL;

select * from store 
where transaction_id is null 
or
customer_age is null
or 
customer_id is null 
or
customer_name is null 
or 
gender is null 
or 
payment_mode is null 
or 
purchase_date is null
or
status is null 
or 
time_of_purchase is null

-- here found one record with all the key columns are null 
-- so better to delete that column 

delete from store 
where transaction_id is null;

-- here we have nulls in customer_id and customer_name 
-- check for record in corresponding column 
-- means where customer_name is null 
-- check its customer_id should be present multiple times 

select * from store 
where customer_id = 'CUST1003'

-- update the name & age & gender

update store 
set customer_name = 'Mahika Saini' , customer_age = 35 , gender = 'Male'
where transaction_id = 'TXN432798';

-- same for customer_id 

select * from store 
where customer_name = 'Ehsaan Ram'

update store 
set customer_id = 'CUST9494'
where customer_name = 'Ehsaan Ram'

select * from store 
where customer_name = 'Damini Raju'

update store 
set customer_id = 'CUST1401'
where customer_name = 'Damini Raju'

-- step 5 : data normalization and standardization 

select * from store 

-- gender 

select distinct gender 
from store 

update store 
set gender = 'Male'
where gender = 'M';

update store 
set gender = 'Female'
where gender = 'F';

-- payment mode 

select distinct payment_mode from store 

update store 
set payment_mode = 'Credit Card'
where payment_mode = 'CC';

-- step 6 : check for any extra spaces 

-- paymant mode
select payment_mode 
from store 
where payment_mode <> trim(payment_mode);

-- gender 
select gender 
from store 
where gender <> trim(gender);

-- product name 
select product_name  
from store 
where product_name <> trim(product_name);

-- product category 
select product_category  
from store 
where product_category <> trim(product_category);

-- status
select status  
from store 
where status <> trim(status);

-------------------------------------------------------------
--          DATA ANALYSIS 
-------------------------------------------------------------


--🔥 1. What are the top 5 most selling products by quantity?


select top 5
product_name,
sum(quantity) as total_quantity
from store 
where status = 'delivered'
group by product_name
order by total_quantity desc;

--Business Problem: We don't know which products are most in demand.

--Business Impact: Helps prioritize stock and boost sales through targeted promotions.

------------------------------------------------------------------

--📉 2. Which products are most frequently cancelled?

select * from store;

select top 5
product_name,
count(*) cancelled_products
from store
where status = 'cancelled'
group by product_name
order by cancelled_products desc;

---- method 2 dense rank

select * from (
select 
product_name,
count(*) cancelled_products,
dense_rank() over(order by count(*) desc) rn
from store
where status = 'cancelled'
group by product_name)t
where rn <= 5;

--Business Problem: Frequent cancellations affect revenue and customer trust.

--Business Impact: Identify poor-performing products to improve quality or remove from catalog.

------------------------------------------------------------------------------------

--🕒 3. What time of the day has the highest number of purchases?

select * from store

select 
case 
	when datepart(hour,time_of_purchase) between 0 and 5 then '0-5 Night'
	when datepart(hour,time_of_purchase) between 6 and 11 then '6-11 Morning'
	when datepart(hour,time_of_purchase) between 12 and 17 then '12-17 Afternoon'
	else '18-23 Evening'
end as time_of_day,
count(*) as total_orders 
from store 
group by 
case 
	when datepart(hour,time_of_purchase) between 0 and 5 then '0-5 Night'
	when datepart(hour,time_of_purchase) between 6 and 11 then '6-11 Morning'
	when datepart(hour,time_of_purchase) between 12 and 17 then '12-17 Afternoon'
	else '18-23 Evening'
end 
order by total_orders desc;

-- method 2 

select 
datepart(hour,time_of_purchase) time_of_day,
count(*) total_orders 
from store 
group by datepart(hour,time_of_purchase)
order by total_orders desc,time_of_day 

--Business Problem Solved: Find peak sales times.

--Business Impact: Optimize staffing, promotions, and server loads.

-------------------------------------------------------------------

--👥 4. Who are the top 5 highest spending customers?

select top 5
customer_id,
customer_name,
format(sum(price*quantity),'C0','en-IN') as total_spending 
from store 
group by 
customer_id,
customer_name 
order by sum(price*quantity) desc;

---- method 2 dense rank 

;with cte as 
(
select 
customer_id,
customer_name,
sum(price*quantity) as total_spending 
from store 
group by 
customer_id,
customer_name 
),
ranking as 
(
select * ,
dense_rank() over(order by total_spending desc) rn 
from cte 
) 
select 
customer_id,
customer_name,
FORMAT(total_spending, 'C0', 'en-IN') as total_spending
from ranking 
where rn <= 5;

--Business Problem Solved: Identify VIP customers.

--Business Impact: Personalized offers, loyalty rewards, and retention.

---------------------------------------------------------------------

--🛍️ 5. Which product categories generate the highest revenue?

select * from store

select 
product_category,
format(sum(price*quantity),'C0','en-IN') revenue 
from store
group by product_category 
order by sum(price*quantity) desc;

--Business Problem Solved: Identify top-performing product categories.

--Business Impact: Refine product strategy, supply chain, and promotions.
--allowing the business to invest more in high-margin or high-demand categories.

----------------------------------------------------------------------------

--🔄 6. What is the return/cancellation rate per product category?

select * from store

-- cancellation rate 

select product_category ,
format(count(case 
		when status = 'cancelled' then 1 
	end) * 1.0 / count(*),'P2') as cancellation_rate
from store 
group by product_category
order by cancellation_rate desc

-- returned rate

select product_category ,
format(count(case 
		when status = 'returned' then 1 
	end) * 1.0 / count(*),'P2') as returned_rate
from store 
group by product_category
order by returned_rate desc

--- using subquery
select 
product_category,
format(cancelled_product * 1.0 / total_product ,'P2') as cancellation_rate
from (
select 
product_category,
count(case 
	when status = 'cancelled' then 1 
end) as cancelled_product,
count(*) total_product
from store 
group by product_category)t
order by cancellation_rate desc;

--- using cte 
;with cte as 
(
select 
product_category,
count(case 
		when status = 'cancelled' then 1 
	end) as cancelled_product ,
count(*) as total_product 
from store 
group by product_category 
)
select product_category,
format(cancelled_product * 1.0 / total_product , 'P2') as cancellation_rate
from cte
order by cancellation_rate desc;

--Business Problem Solved: Monitor dissatisfaction trends per category.

--Business Impact: Reduce returns, improve product descriptions/expectations.
--Helps identify and fix product or logistics issues.

-----------------------------------------------------------------------

--💳 7. What is the most preferred payment mode?

select 
payment_mode,
count(payment_mode) as most_used 
from store
group by payment_mode 
order by most_used desc;

--Business Problem Solved: Know which payment options customers prefer.

--Business Impact: Streamline payment processing, prioritize popular modes.

--------------------------------------------------------------------------

--🧓 8. How does age group affect purchasing behavior?

select * from store

select min(customer_age) as min_age,
max(customer_age) as max_age 
from store ;

select 
case 
	when customer_age between 18 and 30 then '18-30'
	when customer_age between 31 and 40 then '31-40'
	when customer_age between 41 and 50 then '41-50'
	else '50 plus'
end as age_bucket,
count(distinct customer_id) as total_customer,
format(sum(price*quantity),'C0','en-IN') as total_purchase
from store 
group by 
case 
	when customer_age between 18 and 30 then '18-30'
	when customer_age between 31 and 40 then '31-40'
	when customer_age between 41 and 50 then '41-50'
	else '50 plus'
end
order by sum(price*quantity) desc;

--Business Problem Solved: Understand customer demographics.

--Business Impact: Targeted marketing and product recommendations by age group.

-------------------------------------------------------------------------------

--🔁 9. What’s the monthly sales trend?

select * from store 

-- method 1 

select 
year(purchase_date) year,
month(purchase_date) month ,
sum(quantity) as total_quantity,
format(sum(price*quantity),'N0') as total_revenue 
from store 
group by 
year(purchase_date),month(purchase_date) 
order by year(purchase_date),month(purchase_date) 

-- method 2 

select 
datetrunc(month,purchase_date) as month,
sum(quantity) as total_quantity,
format(sum(price*quantity),'C0','en-IN') as total_revenue
from store
group by datetrunc(month,purchase_date)
order by sum(price*quantity) desc

-- method 3

select 
format(purchase_date,'yyyy-MM')  month ,
sum(quantity) as total_quantity,
sum(price*quantity) as total_revenue
from store 
group by format(purchase_date,'yyyy-MM') 
order by format(purchase_date,'yyyy-MM') 

--Business Problem: Sales fluctuations go unnoticed.

--Business Impact: Plan inventory and marketing according to seasonal trends.

-----------------------------------------------------------------------------

--🔎 10. Are certain genders buying more specific product categories?

-- method 1 

select 
product_category,
gender,
count(product_category) as total
from store 
group by product_category,gender 
order by product_category , total desc;

-- method 2

select 
product_category,
count(case 
	when gender = 'Male' then 1 
end ) as male_count,
count(case 
	when gender = 'Female' then 1 
end ) as female_count
from store 
group by product_category
order by product_category;

--- method 3 

select 
product_category,
sum(case 
	when gender = 'Male' then 1 
	else 0
end ) as male_count,
sum(case 
	when gender = 'Female' then 1 
	else 0
end ) as female_count
from store 
group by product_category
order by product_category;

--- method 4 

select * from (
select 
	product_category,
	gender 
from store 
)t
pivot 
(
	count(gender) 
	for gender in ([Male],[Female])
)u
order by product_category;

--Business Problem Solved: Gender-based product preferences.

--Business Impact: Personalized ads, gender-focused campaigns.

-----------------------------------------------------------------------
