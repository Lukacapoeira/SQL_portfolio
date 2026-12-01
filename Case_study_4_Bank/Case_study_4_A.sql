#1 How many unique nodes are there on the Data Bank system?
select 
count(distinct(node_id)) as unique_nodes_in_system
from customer_nodes cn 


unique_nodes_in_system|
----------------------+
                     5|
                     
                     
;

#2 What is the number of nodes per region?
select 
region_id 
,count(distinct(node_id)) as unique_nodes_per_region
from customer_nodes
group by 1

region_id|unique_nodes_per_region|
---------+-----------------------+
        1|                      5|
        2|                      5|
        3|                      5|
        4|                      5|
        5|                      5|
 
        
;

#3 How many customers are allocated to each region?
select 
region_id
,count(distinct(customer_id)) as unique_customer_per_region
from customer_nodes cn 
group by 1


region_id|unique_customer_per_region|
---------+--------------------------+
        1|                       110|
        2|                       105|
        3|                       102|
        4|                        95|
        5|                        88|
;

#4 How many days on average are customers reallocated to a different node?
with a1 as(select
customer_id
,node_id
,start_date
,end_date
,lead(node_id) over (partition by customer_id order by start_date asc) as next_node
,lead(start_date) over (partition by customer_id order by start_date asc) as next_node_start_date
from customer_nodes cn )
,
a2 as (select *
,dateDIFF(next_node_start_date ,start_date) as days_beetwen_change
from a1
where node_id <> next_node)
select 
round(avg(days_beetwen_change),0) as avg_node_change
from a2


avg_node_change|
---------------+
             16|

# 5 What is the median, 80th and 95th percentile for this same reallocation days metric for each region?
 with a1 as(select
customer_id
,node_id
,region_id
,start_date
,end_date
,lead(node_id) over (partition by customer_id order by start_date asc) as next_node
,lead(start_date) over (partition by customer_id order by start_date asc) as next_node_start_date
from customer_nodes cn )
,
a2 as (select *
,dateDIFF(next_node_start_date ,start_date) as days_beetwen_change
from a1
where node_id <> next_node)
,
a3 as (select 
region_id 
,days_beetwen_change 
,row_number() over (partition by region_id order by days_beetwen_change asc) as rn
,count(*) over (partition by region_id) as cn
from a2)
select 
region_id
,max(case when rn = round(cn * 0.5) then days_beetwen_change end) as median
,max(case when rn = round(cn*0.8) then days_beetwen_change end) as 80_percentile
,max(case when rn = round(cn*0.95) then days_beetwen_change end) as 95_percentile
from a3
group by 1