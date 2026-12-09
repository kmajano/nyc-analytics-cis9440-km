-- Violation dimension for NYC restaurant inspections
-- Grain: one row per violation_code.

with stg_insps as (
    select violation_code, violation_description, rec_date
    from {{ ref('stg_rest_insps') }}
    where violation_code is not null
),

dim_violation as (
    select
        {{ dbt_utils.generate_surrogate_key(['violation_code']) }} as violation_key,
        cast(violation_code as string)        as violation_code,
        cast(violation_description as string) as violation_description
    from stg_insps
    qualify row_number() over (
        partition by violation_code
        order by rec_date desc
    ) = 1
),

-- Placeholder for inspections with no violation recorded.
null_placeholder as (
    select
        '-1'                       as violation_key,
        cast(null as string)       as violation_code,
        'No violation recorded'    as violation_description
)

select * from dim_violation
union all
select * from null_placeholder
