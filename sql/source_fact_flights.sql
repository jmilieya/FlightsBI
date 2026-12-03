/* Requete source SSIS (OLE DB Source) -> Conditional Split sur error_reason
   error_reason IS NULL      -> fact_flights
   error_reason IS NOT NULL  -> err_flights                                   */
WITH src AS (
    SELECT
        TRY_CAST(NULLIF(LTRIM(RTRIM(s.YEAR)),'')  AS int) AS yr,
        TRY_CAST(NULLIF(LTRIM(RTRIM(s.MONTH)),'') AS int) AS mo,
        TRY_CAST(NULLIF(LTRIM(RTRIM(s.DAY)),'')   AS int) AS dy,
        NULLIF(LTRIM(RTRIM(s.AIRLINE)),'')                AS airline_code,
        NULLIF(LTRIM(RTRIM(s.FLIGHT_NUMBER)),'')          AS flight_number,
        NULLIF(LTRIM(RTRIM(s.TAIL_NUMBER)),'')            AS tail_number,
        NULLIF(LTRIM(RTRIM(s.ORIGIN_AIRPORT)),'')         AS origin_raw,
        NULLIF(LTRIM(RTRIM(s.DESTINATION_AIRPORT)),'')    AS dest_raw,
        TRY_CAST(NULLIF(LTRIM(RTRIM(s.SCHEDULED_DEPARTURE)),'') AS int) AS scheduled_departure,
        TRY_CAST(NULLIF(LTRIM(RTRIM(s.SCHEDULED_ARRIVAL)),'')   AS int) AS scheduled_arrival,
        TRY_CAST(NULLIF(LTRIM(RTRIM(s.SCHEDULED_TIME)),'')      AS int) AS scheduled_time,
        TRY_CAST(NULLIF(LTRIM(RTRIM(s.ELAPSED_TIME)),'')        AS int) AS elapsed_time,
        TRY_CAST(NULLIF(LTRIM(RTRIM(s.DEPARTURE_DELAY)),'')     AS int) AS departure_delay,
        TRY_CAST(NULLIF(LTRIM(RTRIM(s.ARRIVAL_DELAY)),'')       AS int) AS arrival_delay,
        TRY_CAST(NULLIF(LTRIM(RTRIM(s.TAXI_OUT)),'')            AS int) AS taxi_out,
        TRY_CAST(NULLIF(LTRIM(RTRIM(s.TAXI_IN)),'')             AS int) AS taxi_in,
        TRY_CAST(NULLIF(LTRIM(RTRIM(s.AIR_TIME)),'')            AS int) AS air_time,
        TRY_CAST(NULLIF(LTRIM(RTRIM(s.DISTANCE)),'')            AS int) AS distance,
        TRY_CAST(NULLIF(LTRIM(RTRIM(s.DIVERTED)),'')            AS int) AS diverted,
        TRY_CAST(NULLIF(LTRIM(RTRIM(s.CANCELLED)),'')           AS int) AS cancelled,
        CAST(NULLIF(LTRIM(RTRIM(s.CANCELLATION_REASON)),'') AS char(1)) AS cancellation_reason,
        TRY_CAST(NULLIF(LTRIM(RTRIM(s.AIR_SYSTEM_DELAY)),'')    AS int) AS air_system_delay,
        TRY_CAST(NULLIF(LTRIM(RTRIM(s.SECURITY_DELAY)),'')      AS int) AS security_delay,
        TRY_CAST(NULLIF(LTRIM(RTRIM(s.AIRLINE_DELAY)),'')       AS int) AS airline_delay,
        TRY_CAST(NULLIF(LTRIM(RTRIM(s.LATE_AIRCRAFT_DELAY)),'') AS int) AS late_aircraft_delay,
        TRY_CAST(NULLIF(LTRIM(RTRIM(REPLACE(s.WEATHER_DELAY, CHAR(13), ''))),'') AS int) AS weather_delay
    FROM dbo.stg_flights s
),
k AS (
    SELECT
        src.*,
        dd.date_key,
        al.airline_key,
        ao.airport_key                     AS origin_airport_key,
        ad.airport_key                     AS destination_airport_key,
        ts.hour_key                        AS scheduled_hour_key,
        COALESCE(mo_.code_iata, src.origin_raw) AS origin_code,
        COALESCE(md_.code_iata, src.dest_raw)   AS dest_code
    FROM src
    LEFT JOIN dbo.dim_date dd
           ON dd.date_key = src.yr * 10000 + src.mo * 100 + src.dy
    LEFT JOIN dbo.dim_airline al
           ON al.iata_code = src.airline_code
    LEFT JOIN dbo.map_airport_code mo_ ON mo_.code_num = src.origin_raw
    LEFT JOIN dbo.map_airport_code md_ ON md_.code_num = src.dest_raw
    LEFT JOIN dbo.dim_airport ao ON ao.iata_code = COALESCE(mo_.code_iata, src.origin_raw)
    LEFT JOIN dbo.dim_airport ad ON ad.iata_code = COALESCE(md_.code_iata, src.dest_raw)
    LEFT JOIN dbo.dim_time_slot ts
           ON ts.hour_key = (src.scheduled_departure / 100) % 24   -- 2400 -> 0
)
SELECT TOP 100000
    date_key, airline_key, origin_airport_key, destination_airport_key, scheduled_hour_key,
    flight_number, tail_number, scheduled_departure, scheduled_arrival, scheduled_time, elapsed_time,
    departure_delay, arrival_delay, taxi_out, taxi_in, air_time, distance,
    CAST(CASE WHEN arrival_delay >= 15 THEN 1 ELSE 0 END AS bit) AS is_delayed_15,
    CAST(ISNULL(cancelled,0) AS bit) AS is_cancelled,
    CAST(ISNULL(diverted,0)  AS bit) AS is_diverted,
    cancellation_reason, air_system_delay, security_delay, airline_delay, late_aircraft_delay, weather_delay,
    -- colonnes pour err_flights
    airline_code, origin_code, dest_code,
    CAST(CASE
        WHEN origin_airport_key IS NULL AND destination_airport_key IS NULL
                                              THEN 'Aeroports origine et destination inconnus'
        WHEN origin_airport_key IS NULL       THEN 'Aeroport origine inconnu'
        WHEN destination_airport_key IS NULL  THEN 'Aeroport destination inconnu'
        WHEN date_key IS NULL                 THEN 'Date invalide'
        WHEN airline_key IS NULL              THEN 'Compagnie inconnue'
        WHEN scheduled_hour_key IS NULL       THEN 'Heure programmee invalide'
    END AS varchar(100)) AS error_reason
FROM k;