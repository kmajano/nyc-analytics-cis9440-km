{{ config(materialized='table') }}

-- Fact: DOT 311 service requests
-- Grain: one row per request_id.

with stg as (
    select * from {{ ref('stg_rest_insps') }}
)

select
    request_id,

    -- Foreign keys: must be built exactly like the dimensions
    case
        when borough is null and zip is null then '-1'
        else {{ dbt_utils.generate_surrogate_key(['borough', 'zip']) }}
    end as location_key,
    case
    when camis is null then '-1'
    else {{ dbt_utils.generate_surrogate_key(['camis']) }}
    end as restaurant_key,
    case
        when complaint_type is null then '-1'
        else {{ dbt_utils.generate_surrogate_key(['complaint_type', 'descriptor']) }}
    end as complaint_type_key,

    -- Dates
    created_date,
    closed_date,

    -- Degenerate attributes
    agency,
    status,
    method_of_submission,

    -- Measures / flags
    latitude,
    longitude
from stg