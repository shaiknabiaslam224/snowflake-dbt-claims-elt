select
    member_id,
    date_of_birth,
    sex,
    state,
    plan_type,
    enrolled_at,
    case
        when date_of_birth > cast('2007-01-01' as date) then 'Under 18'
        when date_of_birth > cast('1961-01-01' as date) then '18-64'
        else '65+'
    end as age_band
from {{ ref('stg_members') }}
