{{ config(materialized='table') }}

-- Fact: NYC restaurant inspections
-- Grain: one row per (camis, inspection_date, violation_code).

with stg as (
    select * from {{ ref('stg_rest_insps') }}
)

select
    {{ dbt_utils.generate_surrogate_key(['camis', 'insp_date', 'violation_code']) }} as inspection_violation_key,
    camis,

    case
        when borough is null and zip is null then '-1'
        else {{ dbt_utils.generate_surrogate_key(['borough', 'zip']) }}
    end as location_key,

    case
        when violation_code is null then '-1'
        else {{ dbt_utils.generate_surrogate_key(['violation_code']) }}
    end as violation_key,

    insp_date  as inspection_date,
    grade_date,
    rec_date   as record_date,

    inspection_type,
    action,
    violation_code,
    grade,
    score,
    critical_flag = 'Critical' as is_critical,

    latitude,
    longitude
from stg