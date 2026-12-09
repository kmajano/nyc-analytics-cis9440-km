{{ config(materialized='table') }}

-- Fact: DOT 311 service requests
-- Grain: one row per request_id.

with stg as (
    select * from {{ ref('stg_nyc_311_dot') }}
)

select
    request_id,

    -- Foreign keys: must be built exactly like the dimensions
    case
        when borough is null and zip is null then '-1'
        else {{ dbt_utils.generate_surrogate_key(['borough', 'zip']) }}
    end as location_key,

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
    closed_date is not null as is_closed,
    case
        when closed_date is not null and closed_date >= created_date
            then timestamp_diff(closed_date, created_date, hour)
    end as resolution_hours,

    latitude,
    longitude
from stg