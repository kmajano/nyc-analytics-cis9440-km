-- Following example given in walkthrough
-- named dimensions CTEs, what context describes each row
-- then ONLY the surrogate key and join fields from each dimension
with
    stg_311 as (select * from {{ ref("stg_nyc_311_dot") }}),

-- all dimensions in their own CTEs
dim_date as (
    select date_key, full_date from {{ ref("dim_date") }}
),

dim_locations as (
    select location_key, borough, zip_code from {{ ref("dim_location") }}
),

dim_complaint as (
    select complaint_type_key, complaint_type, descriptor
    from {{ ref("dim_complaint_type") }}
),

-- structure final CTE to put in the resulting table
final as (
    -- write this 5th( fill in select, first sk, then other)
    select  
        {{ dbt_utils.generate_surrogate_key(["r.request_id"]) }} as request_key,
    -- surrogate key, generated from unique id in data
        r.request id as unique_key,
    -- natural key, from staging data
        r.request_id,
        -- timestampls, from staging data
        r.created_date as request_created_at,
        r.closed_date as request_closed at,
        -- forieng keys , can write as ??
        d_created.date_key as created_date_key,
        d.closed.date_key as closed_date_key,
        l.location_key,
        c.complaint_type_key,
        -- request location details,
        r.incident_address,
        r.address_type,
        r.cross_street_1,
        r.cross_street_2,
        r.latitude,
        r.longitude,
        -- Measures : aka small calculations in fact tbale
        case
            when r.closed_date is not null
            then
                date_diff(
                    cast(r.closed_date as date), cast(r.created_date as date), day
                    )
                else null
            end as days_to_close,

        -- flags, support easy fact queries
        case when upper(r.status) = 'CLOSED' then true else false end as is_closed,

        -- additional attributes
        r.status,
        r.open_data_channel_type as channel_type,
        r.resolution_description
        -- Do joins here? JOIN FOR EACH CTE!!!!
    from requests r  -- all staging data

    left join
        dim_date d_created  -- date dim to get created date
        on cast(r.created_date as date) = d_created.full_date  -- CAST TO MATCH FORMAT

    left join dim_date d_closed on cast(r.closed_date as date) = d_closed.full_date  -- cast to match

    left join dim_location l on r.borough = l.borough and r.zip_code = l.zip_code

    left join
        dim_complaint c
        on r.complaint_type = c.complaint_type
        and coalesce(r.descriptor, '') = coalesce(c.descriptor, '')  -- COALESCE get the first non null
    -- COALESCE ensures that fact table works ?
    -- GOOD WHEN SOMETIMES NULL SOMETIMES NOT!!
    )

select * from final
