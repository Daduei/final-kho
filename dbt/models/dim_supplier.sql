-- One row per supplier, with nation and region folded in.
select
    s_suppkey as supplier_key,
    trim(s_name) as supplier_name,
    trim(n_name) as nation,
    trim(r_name) as region,
    s_address as address,
    trim(s_phone) as phone,
    s_acctbal as account_balance
from {{ source('staging', 'supplier') }}
join {{ source('staging', 'nation') }} on n_nationkey = s_nationkey
join {{ source('staging', 'region') }} on r_regionkey = n_regionkey
