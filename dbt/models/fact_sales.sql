-- Grain: one line of one order.
select
    l_orderkey as order_key,
    l_linenumber as line_number,

    o_custkey as customer_key,
    l_suppkey as supplier_key,
    l_partkey as part_key,
    o_orderdate as order_date,
    l_shipdate as ship_date,
    l_commitdate as commit_date,
    l_receiptdate as receipt_date,

    trim(o_orderpriority) as order_priority,
    trim(l_shipmode) as ship_mode,
    l_returnflag as return_flag,

    l_quantity as quantity,
    l_extendedprice as gross_amount,
    l_extendedprice * l_discount as discount_amount,
    l_extendedprice * (1 - l_discount) as net_amount,
    l_extendedprice * (1 - l_discount) * l_tax as tax_amount,
    l_quantity * ps_supplycost as supply_cost,
    l_extendedprice * (1 - l_discount) - l_quantity * ps_supplycost as profit
from {{ source('staging', 'lineitem') }}
join {{ source('staging', 'orders') }} on o_orderkey = l_orderkey
join {{ source('staging', 'partsupp') }} on ps_partkey = l_partkey and ps_suppkey = l_suppkey
