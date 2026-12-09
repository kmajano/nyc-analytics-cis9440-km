-- Clean and standardize NYC restaurant inspections
-- Grain: one row per (camis, inspection_date, violation_code)
with source as (
    select * from {{ source('raw', 'source_nyc_inspection_results') }}
),

cleaned as (
    select
        * except (
            inspection_date, grade_date, record_date,
            boro, zipcode, latitude, longitude, building, street
        ),

        -- Dates
        safe_cast(inspection_date as timestamp) as insp_date,
        safe_cast(grade_date as timestamp)      as grade_date,
        safe_cast(record_date as timestamp)     as rec_date,

        -- Zip: 5-digit standard, matching the 311 staging model
        case
            when regexp_contains(trim(cast(zipcode as string)), r'^\d{5}(-?\d{4})?$')
                then left(trim(cast(zipcode as string)), 5)
            else null
        end as zip,

        case
            when upper(trim(boro)) in ('MANHATTAN', 'NEW YORK COUNTY') then 'Manhattan'
            when upper(trim(boro)) in ('BRONX', 'THE BRONX') then 'Bronx'
            when upper(trim(boro)) in ('BROOKLYN', 'KINGS COUNTY') then 'Brooklyn'
            when upper(trim(boro)) in ('QUEENS', 'QUEEN', 'QUEENS COUNTY') then 'Queens'
            when upper(trim(boro)) in ('STATEN ISLAND', 'RICHMOND COUNTY') then 'Staten Island'
            else 'UNKNOWN or CITYWIDE'
        end as borough,

        cast(building as string) as incident_address,
        cast(street as string)   as street_name,
        safe_cast(latitude as float64)  as latitude,
        safe_cast(longitude as float64) as longitude,

        current_timestamp() as _stg_loaded_at
    from source
    where inspection_date is not null
      and record_date is not null
    qualify row_number() over (
        partition by camis, inspection_date, violation_code
        order by record_date desc
    ) = 1
)

select * from cleaned