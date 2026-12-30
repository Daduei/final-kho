-- One row per customer, with nation and region folded in. CHAR columns arrive padded, hence trim().
select
    c_custkey as customer_key,
    c_name as customer_name,
    trim(c_mktsegment) as market_segment,
    trim(n_name) as nation,
    trim(r_name) as region,
    c_address as address,
    trim(c_phone) as phone,
    c_acctbal as account_balance
from {{ source('staging', 'customer') }}
join {{ source('staging', 'nation') }} on n_nationkey = c_nationkey
join {{ source('staging', 'region') }} on r_regionkey = n_regionkey
