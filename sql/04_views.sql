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
WITH recent_snapshots AS (
    SELECT
        s.id AS snapshot_id,
        s.locker_id,
        l.city_id,
        aql.code AS quality_code
    FROM measurement_snapshots s
    JOIN lockers l ON l.id = s.locker_id
    LEFT JOIN air_quality_levels aql ON aql.id = s.overall_quality_id
    WHERE s.measured_at >= NOW() - INTERVAL '24 hours'
),
city_snapshot_stats AS (
    SELECT
        rs.city_id,
        COUNT(DISTINCT rs.locker_id) AS lockers_with_measurements,
        COUNT(*) AS measurement_count,
        MODE() WITHIN GROUP (ORDER BY rs.quality_code)
            FILTER (WHERE rs.quality_code IS NOT NULL) AS dominant_quality_code
    FROM recent_snapshots rs
    GROUP BY rs.city_id
),
city_value_stats AS (
    SELECT
        rs.city_id,
        ROUND(AVG(mv.value) FILTER (WHERE st.code = 'PM10'), 2) AS avg_pm10,
        ROUND(AVG(mv.value) FILTER (WHERE st.code = 'PM25'), 2) AS avg_pm25,
        ROUND(AVG(mv.norm_percentage) FILTER (WHERE st.code = 'PM10'), 2) AS avg_norm_pm10,
        ROUND(AVG(mv.norm_percentage) FILTER (WHERE st.code = 'PM25'), 2) AS avg_norm_pm25
    FROM recent_snapshots rs
    JOIN measurement_values mv ON mv.snapshot_id = rs.snapshot_id
    JOIN locker_sensors ls ON ls.id = mv.locker_sensor_id
    JOIN sensor_types st ON st.id = ls.sensor_type_id
    GROUP BY rs.city_id
)
SELECT
    ci.id AS city_id,
    ci.name AS city_name,
    v.id AS voivodeship_id,
    v.name AS voivodeship_name,
    css.lockers_with_measurements,
    css.measurement_count,
    cvs.avg_pm10,
    cvs.avg_pm25,
    cvs.avg_norm_pm10,
    cvs.avg_norm_pm25,
    css.dominant_quality_code
FROM city_snapshot_stats css
JOIN cities ci ON ci.id = css.city_id
JOIN voivodeships v ON v.id = ci.voivodeship_id
LEFT JOIN city_value_stats cvs ON cvs.city_id = css.city_id;

COMMIT;
