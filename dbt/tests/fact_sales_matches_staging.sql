-- The joins in fact_sales must neither drop nor duplicate an order line.
with fact as (
    select count(*) as line_count, sum(gross_amount) as gross_amount from {{ ref('fact_sales') }}
),
staging as (
    select count(*) as line_count, sum(l_extendedprice) as gross_amount from {{ source('staging', 'lineitem') }}
)
select * from fact
except
select * from staging
