-- Fails if a denied claim carries a payment.
select claim_id
from {{ ref('fct_claims') }}
where claim_status = 'DENIED' and paid_amount <> 0
