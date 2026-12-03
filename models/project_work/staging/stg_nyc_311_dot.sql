{{ config(materialized='table') }}

with source as (
    select * from {{ source('raw', 'source_service_requests_dot') }}
),

typed as (
    select
        * except (
            unique_key, created_date, closed_date, agency, agency_name,
            complaint_type, descriptor, status, incident_zip, borough,
            incident_address, street_name, cross_street_1, cross_street_2,
            latitude, longitude, open_data_channel_type
        ),

        cast(unique_key as string) as request_id,
        safe_cast(created_date as timestamp) as created_date,
        safe_cast(closed_date as timestamp) as closed_date,

        cast(agency as string) as agency,
        cast(agency_name as string) as agency_name,
        cast(complaint_type as string) as complaint_type,
        cast(descriptor as string) as descriptor,
        upper(trim(cast(status as string))) as status,

        case
            when regexp_contains(trim(cast(incident_zip as string)), r'^\d{5}(-?\d{4})?$')
                then trim(cast(incident_zip as string))
            else null
        end as zip,

        case
            when upper(trim(borough)) in ('MANHATTAN', 'NEW YORK COUNTY') then 'Manhattan'
            when upper(trim(borough)) in ('BRONX', 'THE BRONX') then 'Bronx'
            when upper(trim(borough)) in ('BROOKLYN', 'KINGS COUNTY') then 'Brooklyn'
            when upper(trim(borough)) in ('QUEENS', 'QUEEN', 'QUEENS COUNTY') then 'Queens'
            when upper(trim(borough)) in ('STATEN ISLAND', 'RICHMOND COUNTY') then 'Staten Island'
            else 'UNKNOWN or CITYWIDE'
        end as borough,

        cast(incident_address as string) as incident_address,
        cast(street_name as string) as street_name,
        cast(cross_street_1 as string) as cross_street_1,
        cast(cross_street_2 as string) as cross_street_2,
        safe_cast(latitude as float64) as latitude,
        safe_cast(longitude as float64) as longitude,
        cast(open_data_channel_type as string) as method_of_submission,

        current_timestamp() as _stg_loaded_at
    from source
    where (upper(agency) = 'DOT' or agency_name like '%Transportation%')
      and unique_key is not null
      and borough is not null
      and safe_cast(created_date as timestamp)
          >= timestamp(date_sub(current_date(), interval 7 year))
),

deduped as (
    select *
    from typed
    qualify row_number() over (
        partition by request_id
        order by closed_date desc nulls last, created_date desc
    ) = 1
)

select * from deduped