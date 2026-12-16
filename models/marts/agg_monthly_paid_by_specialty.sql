select
    date_trunc('month', f.service_date)  as service_month,
    p.specialty,
    m.plan_type,
    count(*)                             as claim_count,
    sum(f.billed_amount)                 as billed_amount,
    sum(f.paid_amount)                   as paid_amount,
    round(sum(case when f.claim_status = 'DENIED' then 1 else 0 end) * 1.0 / count(*), 4) as denial_rate
from {{ ref('fct_claims') }} as f
join {{ ref('dim_provider') }} as p on f.provider_id = p.provider_id
join {{ ref('dim_member') }}   as m on f.member_id = m.member_id
group by 1, 2, 3
