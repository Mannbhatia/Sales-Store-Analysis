/* If you don't wan't to write update and delete 
command to your table you can use this techinque 
it simply just extract the clean data 
from your unclean table and 
then you put that to another table  

These steps are done perticulaly for this data 
for your data steps may differ */

if object_id('store2','U') is not null 
	drop table store2
go

create table store2 (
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

truncate table store2
go

insert into store2 
select 
transaction_id,
case 
	when customer_name = 'Ehsaan Ram' then 'CUST9494'
	when customer_name = 'Damini Raju' then 'CUST1401'
	else customer_id 
end as customer_id,
case 
	when transaction_id = 'TXN432798' then 'Mahika Saini'
	else customer_name 
end as customer_name,
case 
	when customer_age is null and transaction_id = 'TXN432798' then 35 
	else customer_age 
end as customer_age,
case 
	when transaction_id = 'TXN432798' then 'Male'
	when gender = 'M' then 'Male'
	when gender = 'F' then 'Female'
	else gender 
end as gender,
product_id, 
trim(product_name) as product_name, 
product_category, 
quantiy ,
prce ,
case 
	when payment_mode in ('CC','Credit Card') then 'Credit Card'
	else payment_mode 
end as payment_mode,
purchase_date,
time_of_purchase, 
status
from (
select *,
row_number() over(partition by transaction_id order by transaction_id) rn 
from sales_store
)t
where rn = 1 and transaction_id is not null 

