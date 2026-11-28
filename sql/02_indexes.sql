BEGIN;

CREATE INDEX idx_lockers_location_geom
    ON lockers USING GIST (location_geom);

CREATE INDEX idx_snapshots_locker_measured
    ON measurement_snapshots (locker_id, measured_at DESC);

CREATE INDEX idx_snapshots_measured_at
    ON measurement_snapshots (measured_at DESC);

CREATE INDEX idx_cities_voivodeship_id
    ON cities (voivodeship_id);

CREATE INDEX idx_lockers_operator_id
    ON lockers (operator_id);

CREATE INDEX idx_lockers_city_id
    ON lockers (city_id);

CREATE INDEX idx_lockers_has_sensor
    ON lockers (has_sensor)
    WHERE has_sensor = TRUE;

CREATE INDEX idx_opening_hours_locker_id
    ON locker_opening_hours (locker_id);

CREATE INDEX idx_locker_sensors_locker_id
    ON locker_sensors (locker_id);

CREATE INDEX idx_locker_sensors_sensor_type_id
    ON locker_sensors (sensor_type_id);

CREATE INDEX idx_locker_sensors_active_locker
    ON locker_sensors (locker_id)
    WHERE is_active = TRUE;

CREATE INDEX idx_measurement_values_snapshot_id
    ON measurement_values (snapshot_id);

CREATE INDEX idx_measurement_values_locker_sensor_id
    ON measurement_values (locker_sensor_id);

CREATE INDEX idx_user_favorite_lockers_user_id
    ON user_favorite_lockers (user_id);

CREATE INDEX idx_user_favorite_lockers_locker_id
    ON user_favorite_lockers (locker_id);

COMMIT;
