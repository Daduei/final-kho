-- One row per part.
select
    p_partkey as part_key,
    p_name as part_name,
    trim(p_mfgr) as manufacturer,
    trim(p_brand) as brand,
    p_type as part_type,
    p_size as size,
    trim(p_container) as container,
    p_retailprice as retail_price
from {{ source('staging', 'part') }}
