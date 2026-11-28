BEGIN;

CREATE OR REPLACE FUNCTION sync_locker_geom()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF NEW.latitude IS NULL OR NEW.longitude IS NULL THEN
        NEW.location_geom := NULL;
    ELSE
        NEW.location_geom := ST_SetSRID(ST_MakePoint(NEW.longitude::double precision,
                                                     NEW.latitude::double precision), 4326);
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_sync_locker_geom
BEFORE INSERT OR UPDATE OF latitude, longitude
ON lockers
FOR EACH ROW
EXECUTE FUNCTION sync_locker_geom();

CREATE OR REPLACE FUNCTION update_locker_has_sensor()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF TG_OP = 'DELETE' THEN
        UPDATE lockers
        SET has_sensor = EXISTS (
            SELECT 1
            FROM locker_sensors ls
            WHERE ls.locker_id = OLD.locker_id
              AND ls.is_active = TRUE
        )
        WHERE id = OLD.locker_id;
    ELSE
        UPDATE lockers
        SET has_sensor = EXISTS (
            SELECT 1
            FROM locker_sensors ls
            WHERE ls.locker_id = NEW.locker_id
              AND ls.is_active = TRUE
        )
        WHERE id = NEW.locker_id;

        IF TG_OP = 'UPDATE' AND NEW.locker_id IS DISTINCT FROM OLD.locker_id THEN
            UPDATE lockers
            SET has_sensor = EXISTS (
                SELECT 1
                FROM locker_sensors ls
                WHERE ls.locker_id = OLD.locker_id
                  AND ls.is_active = TRUE
            )
            WHERE id = OLD.locker_id;
        END IF;
    END IF;
    RETURN NULL;
END;
$$;

CREATE TRIGGER trg_update_has_sensor
AFTER INSERT OR UPDATE OR DELETE
ON locker_sensors
FOR EACH ROW
EXECUTE FUNCTION update_locker_has_sensor();

COMMIT;
