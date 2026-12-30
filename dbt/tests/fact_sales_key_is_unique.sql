-- The primary key of fact_sales is the pair (order_key, line_number).
select order_key, line_number
from {{ ref('fact_sales') }}
group by order_key, line_number
having count(*) > 1
