-- Deduplicate on claim_id, keeping the most recently loaded version (CDC-style).
with ranked as (
    select
        *,
        row_number() over (partition by claim_id order by loaded_at desc) as rn
    from {{ ref('raw_claims') }}
)
select
    claim_id,
    member_id,
    provider_id,
    cast(service_date as date)              as service_date,
    cast(procedure_code as varchar)         as procedure_code,
    cast(billed_amount as decimal(12, 2))   as billed_amount,
    cast(paid_amount as decimal(12, 2))     as paid_amount,
    upper(claim_status)                     as claim_status,
    cast(loaded_at as timestamp)            as loaded_at
from ranked
where rn = 1
