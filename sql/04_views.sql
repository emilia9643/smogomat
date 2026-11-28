BEGIN;

CREATE OR REPLACE VIEW v_latest_measurements AS
WITH latest_snapshots AS (
    SELECT DISTINCT ON (s.locker_id)
        s.id,
        s.locker_id,
        s.overall_quality_id,
        s.measured_at,
        s.fetched_at
    FROM measurement_snapshots s
    ORDER BY s.locker_id, s.measured_at DESC, s.id DESC
)
SELECT
    l.id AS locker_id,
    l.locker_code,
    l.city_id,
    ci.name AS city_name,
    v.name AS voivodeship_name,
    l.street_address,
    l.latitude,
    l.longitude,
    ls.id AS snapshot_id,
    ls.measured_at,
    ls.fetched_at,
    aql.code AS overall_quality_code,
    aql.label_pl AS overall_quality_label,
    aql.color_hex AS overall_quality_color
FROM lockers l
LEFT JOIN cities ci ON ci.id = l.city_id
LEFT JOIN voivodeships v ON v.id = ci.voivodeship_id
LEFT JOIN latest_snapshots ls ON ls.locker_id = l.id
LEFT JOIN air_quality_levels aql ON aql.id = ls.overall_quality_id;

CREATE OR REPLACE VIEW v_city_air_stats AS
WITH recent_values AS (
    SELECT
        s.locker_id,
        s.overall_quality_id,
        aql.code AS quality_code,
        mv.value,
        mv.norm_percentage,
        st.code AS sensor_code
    FROM measurement_snapshots s
    JOIN measurement_values mv ON mv.snapshot_id = s.id
    JOIN locker_sensors ls ON ls.id = mv.locker_sensor_id
    JOIN sensor_types st ON st.id = ls.sensor_type_id
    LEFT JOIN air_quality_levels aql ON aql.id = s.overall_quality_id
    WHERE s.measured_at >= NOW() - INTERVAL '24 hours'
)
SELECT
    ci.id AS city_id,
    ci.name AS city_name,
    v.id AS voivodeship_id,
    v.name AS voivodeship_name,
    COUNT(DISTINCT rv.locker_id) AS lockers_with_measurements,
    COUNT(*) AS measurement_count,
    ROUND(AVG(rv.value) FILTER (WHERE rv.sensor_code = 'PM10'), 2) AS avg_pm10,
    ROUND(AVG(rv.value) FILTER (WHERE rv.sensor_code = 'PM25'), 2) AS avg_pm25,
    ROUND(AVG(rv.norm_percentage), 2) AS avg_norm_percentage,
    MODE() WITHIN GROUP (ORDER BY rv.quality_code) AS dominant_quality_code
FROM recent_values rv
JOIN lockers l ON l.id = rv.locker_id
JOIN cities ci ON ci.id = l.city_id
JOIN voivodeships v ON v.id = ci.voivodeship_id
GROUP BY ci.id, ci.name, v.id, v.name;

COMMIT;
