BEGIN;

CREATE EXTENSION IF NOT EXISTS postgis;

CREATE TABLE operators (
    id SERIAL PRIMARY KEY,
    code VARCHAR(50) NOT NULL UNIQUE,
    name VARCHAR(255) NOT NULL,
    website_url VARCHAR(500)
);

CREATE TABLE voivodeships (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL UNIQUE
);

CREATE TABLE cities (
    id SERIAL PRIMARY KEY,
    voivodeship_id INTEGER NOT NULL REFERENCES voivodeships(id),
    name VARCHAR(150) NOT NULL,
    slug VARCHAR(150) NOT NULL,
    UNIQUE (voivodeship_id, name),
    UNIQUE (voivodeship_id, slug)
);

CREATE TABLE lockers (
    id SERIAL PRIMARY KEY,
    operator_id INTEGER NOT NULL REFERENCES operators(id),
    city_id INTEGER NOT NULL REFERENCES cities(id),
    locker_code VARCHAR(50) NOT NULL,
    external_id VARCHAR(100),
    street_address VARCHAR(255) NOT NULL,
    postal_code VARCHAR(20),
    latitude NUMERIC(9, 6),
    longitude NUMERIC(9, 6),
    location_geom geometry(Point, 4326),
    description TEXT,
    is_24_7 BOOLEAN NOT NULL DEFAULT TRUE,
    has_sensor BOOLEAN NOT NULL DEFAULT FALSE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (operator_id, locker_code),
    CONSTRAINT chk_lockers_latitude CHECK (latitude IS NULL OR (latitude BETWEEN -90 AND 90)),
    CONSTRAINT chk_lockers_longitude CHECK (longitude IS NULL OR (longitude BETWEEN -180 AND 180))
);

CREATE TABLE locker_opening_hours (
    id SERIAL PRIMARY KEY,
    locker_id INTEGER NOT NULL REFERENCES lockers(id) ON DELETE CASCADE,
    day_of_week SMALLINT NOT NULL,
    open_time TIME NOT NULL,
    close_time TIME NOT NULL,
    CONSTRAINT chk_opening_hours_day CHECK (day_of_week BETWEEN 0 AND 6),
    UNIQUE (locker_id, day_of_week)
);

CREATE TABLE air_quality_levels (
    id SERIAL PRIMARY KEY,
    code VARCHAR(30) NOT NULL UNIQUE,
    label_pl VARCHAR(100) NOT NULL,
    color_hex VARCHAR(7) NOT NULL,
    CONSTRAINT chk_air_quality_color CHECK (color_hex ~ '^#[0-9A-Fa-f]{6}$')
);

CREATE TABLE sensor_types (
    id SERIAL PRIMARY KEY,
    code VARCHAR(30) NOT NULL UNIQUE,
    name VARCHAR(100) NOT NULL,
    unit VARCHAR(20) NOT NULL,
    norm_limit_daily NUMERIC
);

CREATE TABLE locker_sensors (
    id SERIAL PRIMARY KEY,
    locker_id INTEGER NOT NULL REFERENCES lockers(id) ON DELETE CASCADE,
    sensor_type_id INTEGER NOT NULL REFERENCES sensor_types(id),
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    installed_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (locker_id, sensor_type_id)
);

CREATE TABLE measurement_snapshots (
    id BIGSERIAL PRIMARY KEY,
    locker_id INTEGER NOT NULL REFERENCES lockers(id) ON DELETE CASCADE,
    overall_quality_id INTEGER REFERENCES air_quality_levels(id),
    measured_at TIMESTAMPTZ NOT NULL,
    fetched_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (locker_id, measured_at)
);

CREATE TABLE measurement_values (
    id BIGSERIAL PRIMARY KEY,
    snapshot_id BIGINT NOT NULL REFERENCES measurement_snapshots(id) ON DELETE CASCADE,
    locker_sensor_id INTEGER NOT NULL REFERENCES locker_sensors(id) ON DELETE CASCADE,
    value NUMERIC NOT NULL,
    norm_percentage NUMERIC,
    quality_level_id INTEGER REFERENCES air_quality_levels(id),
    UNIQUE (snapshot_id, locker_sensor_id),
    CONSTRAINT chk_measurement_norm_percentage CHECK (norm_percentage IS NULL OR norm_percentage >= 0)
);

CREATE TABLE users (
    id SERIAL PRIMARY KEY,
    username VARCHAR(100) NOT NULL UNIQUE,
    email VARCHAR(255) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    role VARCHAR(50) NOT NULL DEFAULT 'user',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE user_favorite_lockers (
    id SERIAL PRIMARY KEY,
    user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    locker_id INTEGER NOT NULL REFERENCES lockers(id) ON DELETE CASCADE,
    alias_name VARCHAR(100),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (user_id, locker_id)
);

INSERT INTO operators (code, name, website_url) VALUES
    ('INPOST', 'InPost', 'https://inpost.pl'),
    ('ALLEGRO', 'Allegro One Box', 'https://allegro.pl');

INSERT INTO air_quality_levels (code, label_pl, color_hex) VALUES
    ('VERY_GOOD', 'Bardzo dobry', '#00E400'),
    ('GOOD', 'Dobry', '#FFFF00'),
    ('MODERATE', 'Umiarkowany', '#FF7E00'),
    ('SUFFICIENT', 'Dostateczny', '#FF0000'),
    ('BAD', 'Zły', '#99004C'),
    ('VERY_BAD', 'Bardzo zły', '#7E0023');

INSERT INTO sensor_types (code, name, unit, norm_limit_daily) VALUES
    ('PM10', 'Pyły zawieszone PM10', 'µg/m³', 50),
    ('PM25', 'Pyły zawieszone PM2.5', 'µg/m³', 25),
    ('PM4', 'Pyły zawieszone PM4', 'µg/m³', NULL),
    ('PM1', 'Pyły zawieszone PM1', 'µg/m³', NULL),
    ('TEMPERATURE', 'Temperatura', '°C', NULL),
    ('HUMIDITY', 'Wilgotność', '%', NULL),
    ('PRESSURE', 'Ciśnienie', 'hPa', NULL);

COMMIT;
