-- One row per day. TPC-H dates always fall between these two days.
select
    d::date as date_key,
    extract(year from d)::int as year,
    extract(quarter from d)::int as quarter,
    extract(month from d)::int as month,
    extract(week from d)::int as iso_week,
    to_char(d, 'FMMonth') as month_name,
    extract(day from d)::int as day,
    extract(isodow from d)::int as day_of_week,
    to_char(d, 'FMDay') as day_name,
    extract(isodow from d) >= 6 as is_weekend
from generate_series(timestamp '1992-01-01', timestamp '1998-12-31', interval '1 day') as d
