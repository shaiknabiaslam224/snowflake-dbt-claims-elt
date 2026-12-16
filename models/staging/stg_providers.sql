select
    provider_id,
    trim(provider_name)  as provider_name,
    trim(specialty)      as specialty,
    upper(state)         as state
from {{ ref('raw_providers') }}
