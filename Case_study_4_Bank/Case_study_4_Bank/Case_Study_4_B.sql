#1 What is the unique count and total amount for each transaction type?
select 
txn_type
,count(txn_type) as transaction_count
,sum(txn_amount) as transaction_total_amount
from 
customer_transactions ct 
group by 1

txn_type  |transaction_count|transaction_total_amount|
----------+-----------------+------------------------+
deposit   |             2671|                 1359168|
withdrawal|             1580|                  793003|
purchase  |             1617|                  806537|

;

#2 What is the average total historical deposit counts and amounts for all customers?
with a1 as (select 
customer_id
,ct.txn_amount 
from customer_transactions ct 
where ct.txn_type = 'deposit')
,
a2 as (select 
customer_id
,COUNT(customer_id) as deposit_count
,avg(txn_amount) as avg_amount
from a1
group by 1)
select 
AVG(deposit_count) as average_deposit_per_clietn
,avg(avg_amount) as average_mount_deposit
from a2


average_deposit_per_clietn|average_mount_deposit|
--------------------------+---------------------+
                    5.3420|         508.61278120|
                    
;

#3 For each month - how many Data Bank customers make more than 1 deposit and either 1 purchase or 1 withdrawal in a single month?
with a1 as (select 
ct.customer_id 
,ct.txn_date 
,ct.txn_type 
,MONTH(ct.txn_date) as month_num
,case when ct.txn_type = "deposit" then 1 else 0 end as deposit_type
,case when ct.txn_type = "purchase" then 1 else 0 end as purchase_type
,case when ct.txn_type = "withdrawal" then 1 else 0 end as withdrawal_type
from customer_transactions ct)
,
a2 as (select 
customer_id
,month_num 
,sum(deposit_type) as deposit_count
,sum(purchase_type) as purchase_count
,SUM(withdrawal_type) as withdrawal_count
from a1
group by 1,2)
,
a3 as (select *
,case when deposit_count > 1 and purchase_count >= 1 or withdrawal_count >= 1 then 1 else 0 end as checklist
from a2)
select 
month_num
,sum(checklist) as criteria_passed
from a3 
group by 1

month_num|criteria_passed|
---------+---------------+
        1|            246|
        3|            354|
        2|            337|
        4|            171|
        
        
;
#4 What is the closing balance for each customer at the end of the month?
with a1 as (select 
customer_id
,txn_date
,txn_Type
,case when txn_type = "deposit" then txn_amount
else -1 *txn_amount end as value 
from customer_transactions ct 
)
,
a2 as (SELECT
customer_id
,txn_date
,sum(value) over (partition by customer_id order by txn_date asc) as running_total
,row_number() over (partition by customer_id order by txn_date asc) as rnk
from a1)
,
a3 as (select
customer_id
,txn_date
,month(txn_date) as month_num
,running_total
,rnk
,case when max(rnk) over (partition by customer_id order by month(txn_date) asc)=rnk then running_total end as end_of_month_balance
from a2)
select 
customer_id
,month_num
,end_of_month_balance
from a3
where end_of_month_balance is not null


customer_id|month_num|end_of_month_balance|
-----------+---------+--------------------+
          1|        1|                 312|
          1|        3|                -640|
          2|        1|                 549|
          2|        3|                 610|
          3|        1|                 144|
          3|        2|                -821|
          3|        3|               -1222|
          3|        4|                -729|
          4|        1|                 848|
          4|        3|                 655|

;

#5 What is the percentage of customers who increase their closing balance by more than 5%?
with a1 as (select 
customer_id
,txn_date
,txn_type
,txn_amount
,month(txn_date) as month_num
,case when ct.txn_type = 'deposit' then txn_amount else -txn_amount end as transaction_amount
from customer_transactions ct )
,
a2 as (select 
customer_id
,month_num 
,SUM(transaction_amount) as monthly_change
from a1
group by 1,2)
,
balance_table as (
select
customer_id
,month_num
,sum(monthly_change) over (partition by customer_id order by month_num asc) as balance
from a2
group by 1,2)
,
a3 as (
select 
customer_id
,month_num
,balance
,row_number()over (partition by customer_id order by month_num asc) as rnk_start
,row_number()over (partition by customer_id order by month_num desc) as rnk_end
from balance_table)
,
a4 as (
select
customer_id
,month_num
,balance
,rnk_start
,rnk_end
,case when rnk_start = 1 then 1 
when rnk_end = 1 then 2 
else 0 end as start_end_balance
from a3)
,
a5 as (
select 
customer_id
,month_num
,balance
,start_end_balance
from a4
where start_end_balance = 1 or start_end_balance = 2)
,
a6 as(
select
customer_id
,max(case when start_end_balance = 1 then balance end) as start_balance
,max(case when start_end_balance = 2 then balance end) as end_balance
from a5
group by 1)
,a7 as (
select 
customer_id
,case when end_balance >= start_balance *1.05 then 1 else 0 end as end_increase
from a6)
select 
(sum(end_increase)/count(end_increase))*100 as percent_of_client_who_increased_end_balance_by_5_percent
from a7
;
