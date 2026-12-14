#4 Option 1: data is allocated based off the amount of money at the end of the previous month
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

