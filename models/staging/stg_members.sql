select
    member_id,
    cast(date_of_birth as date)       as date_of_birth,
    upper(sex)                        as sex,
    upper(state)                      as state,
    upper(plan_type)                  as plan_type,
    cast(enrolled_at as date)         as enrolled_at
from {{ ref('raw_members') }}
