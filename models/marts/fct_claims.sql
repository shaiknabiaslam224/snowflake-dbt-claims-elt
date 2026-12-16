{{
  config(
    materialized='incremental',
    unique_key='claim_id',
    incremental_strategy='delete+insert'
  )
}}

select
    c.claim_id,
    c.member_id,
    c.provider_id,
    c.service_date,
    c.procedure_code,
    c.billed_amount,
    c.paid_amount,
    c.billed_amount - c.paid_amount as unpaid_amount,
    c.claim_status,
    c.loaded_at
from {{ ref('stg_claims') }} as c

{% if is_incremental() %}
  -- Only reprocess claims loaded since the last run (Streams & Tasks pattern on Snowflake).
  where c.loaded_at > (select coalesce(max(loaded_at), cast('1900-01-01' as timestamp)) from {{ this }})
{% endif %}
