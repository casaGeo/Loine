-- Loine self-test for the Windhoek sample data (sample/README.md)
--
-- Run after installing the sample data and switching it to pgr:
--   psql -h localhost -U postgres -d mydb -f sample/windhoek_test.sql
--
-- Every function is called with the sample data and its result is compared with a range of expected values.
-- The ranges allow small changes of the algorithms; a FAIL shows an incomplete installation, a wrong
-- projection or a defect. The script creates only temporary objects and changes nothing in the database.
-- Run time: less than a minute. The INFO lines of the functions are normal.

\set ON_ERROR_STOP on
\set QUIET on
SET client_min_messages = warning;

CREATE TEMPORARY TABLE loine_selftest
(
    nr     SERIAL,
    test   TEXT,
    result TEXT,
    detail TEXT
);

-- Points for the cost matrix and the snap report
CREATE TEMPORARY TABLE loine_selftest_points
(
    node_id TEXT,
    x       DOUBLE PRECISION,
    y       DOUBLE PRECISION
);
INSERT INTO loine_selftest_points
VALUES ('centre', 17.0832, -22.5594),
       ('katutura', 17.0500, -22.5280),
       ('klein_windhoek', 17.1050, -22.5700),
       ('eros_airport', 17.0790, -22.6100),
       ('olympia', 17.0900, -22.5950);

-- Runs one check: p_sql returns one row (ok BOOLEAN, detail TEXT). An error counts as FAIL.
CREATE PROCEDURE pg_temp.loine_check(p_test TEXT, p_sql TEXT)
    LANGUAGE plpgsql AS
$$
DECLARE
    v_ok     BOOLEAN;
    v_detail TEXT;
BEGIN
    EXECUTE p_sql INTO v_ok, v_detail;
    INSERT INTO pg_temp.loine_selftest (test, result, detail)
    VALUES (p_test, CASE WHEN v_ok THEN 'PASS' ELSE 'FAIL' END, COALESCE(v_detail, 'no result'));
EXCEPTION
    WHEN OTHERS THEN
        INSERT INTO pg_temp.loine_selftest (test, result, detail) VALUES (p_test, 'FAIL', 'error: ' || SQLERRM);
END
$$;

-- Installation ---------------------------------------------------------------------------------------------------------

CALL pg_temp.loine_check('installation',
       $q$SELECT COUNT(*) FILTER (WHERE status <> 'ok') = 0 AND COUNT(*) > 0,
                 COALESCE(STRING_AGG(check_name || ': ' || status || ' (' || detail || ')', '; ')
                              FILTER (WHERE status <> 'ok'), COUNT(*) || ' checks ok')
          FROM loine_admin.check_installation('pgr')$q$);

CALL pg_temp.loine_check('sample data',
       $q$SELECT n BETWEEN 150000 AND 170000, n || ' edges'
          FROM (SELECT COUNT(*) AS n FROM pgr.edges) s$q$);

-- Routes ---------------------------------------------------------------------------------------------------------------

CALL pg_temp.loine_check('cgo_path car time',
       $q$SELECT route_time BETWEEN 6 AND 10 AND route_distance BETWEEN 5500 AND 7500
                     AND ABS(ST_Length(geom::geography) - route_distance) < 0.1 * route_distance,
                 route_time || ' min, ' || route_distance || ' m'
          FROM pgr.cgo_path(17.0832, -22.5594, 17.0500, -22.5280, 'car', 'time')$q$);

CALL pg_temp.loine_check('cgo_path car distance',
       $q$SELECT d.route_distance BETWEEN 5000 AND 7000 AND d.route_distance <= t.route_distance,
                 d.route_distance || ' m (fastest route ' || t.route_distance || ' m)'
          FROM pgr.cgo_path(17.0832, -22.5594, 17.0500, -22.5280, 'car', 'distance') d,
               pgr.cgo_path(17.0832, -22.5594, 17.0500, -22.5280, 'car', 'time') t$q$);

CALL pg_temp.loine_check('cgo_path car return',
       $q$SELECT route_time BETWEEN 6 AND 10, route_time || ' min, ' || route_distance || ' m'
          FROM pgr.cgo_path(17.0500, -22.5280, 17.0832, -22.5594, 'car', 'time')$q$);

CALL pg_temp.loine_check('cgo_path same point',
       $q$SELECT route_time = 0 AND route_distance = 0, route_time || ' min, ' || route_distance || ' m'
          FROM pgr.cgo_path(17.0832, -22.5594, 17.0832, -22.5594, 'car', 'time')$q$);

CALL pg_temp.loine_check('cgo_path pedestrian time',
       $q$SELECT route_time BETWEEN 60 AND 85 AND route_distance BETWEEN 5000 AND 7500
                     AND ABS(route_distance / route_time * 60 / 1000 - 5) < 0.1,
                 route_time || ' min, ' || route_distance || ' m'
          FROM pgr.cgo_path(17.0832, -22.5594, 17.0500, -22.5280, 'pedestrian', 'time')$q$);

CALL pg_temp.loine_check('cgo_path pedestrian return',
       $q$SELECT ABS(b.route_time - f.route_time) < 0.5, b.route_time || ' min (outbound ' || f.route_time || ' min)'
          FROM pgr.cgo_path(17.0500, -22.5280, 17.0832, -22.5594, 'pedestrian', 'time') b,
               pgr.cgo_path(17.0832, -22.5594, 17.0500, -22.5280, 'pedestrian', 'time') f$q$);

-- Isolines -------------------------------------------------------------------------------------------------------------

CALL pg_temp.loine_check('cgo_isoline 10 min from',
       $q$SELECT ST_IsValid(g) AND ST_SRID(g) = 4326 AND ST_Intersects(g, ST_SetSRID(ST_Point(17.0832, -22.5594), 4326))
                     AND a BETWEEN 80 AND 160,
                 ROUND(a, 1) || ' km²'
          FROM (SELECT g, (ST_Area(g::geography) / 1e6)::NUMERIC AS a
                FROM pgr.cgo_isoline(17.0832, -22.5594, 10, 'car', 'time', 'from') g) s$q$);

CALL pg_temp.loine_check('cgo_isoline 10 min to',
       $q$SELECT ST_IsValid(g) AND a BETWEEN 80 AND 160, ROUND(a, 1) || ' km²'
          FROM (SELECT g, (ST_Area(g::geography) / 1e6)::NUMERIC AS a
                FROM pgr.cgo_isoline(17.0832, -22.5594, 10, 'car', 'time', 'to') g) s$q$);

CALL pg_temp.loine_check('cgo_isoline 3000 m',
       $q$SELECT ST_IsValid(g) AND a BETWEEN 10 AND 30, ROUND(a, 1) || ' km²'
          FROM (SELECT g, (ST_Area(g::geography) / 1e6)::NUMERIC AS a
                FROM pgr.cgo_isoline(17.0832, -22.5594, 3000, 'car', 'distance', 'from') g) s$q$);

CALL pg_temp.loine_check('cgo_isoline_static 10 min',
       $q$SELECT ST_IsValid(g) AND a BETWEEN 80 AND 160, ROUND(a, 1) || ' km²'
          FROM (SELECT g, (ST_Area(g::geography) / 1e6)::NUMERIC AS a
                FROM pgr.cgo_isoline_static(17.0832, -22.5594, 10, 'car', 'time', 'from') g) s$q$);

CALL pg_temp.loine_check('cgo_multiisolines 5,10 min',
       $q$SELECT COUNT(*) = 2 AND MAX(a) FILTER (WHERE buffer_value = 5) < MAX(a) FILTER (WHERE buffer_value = 10)
                     AND MAX(a) FILTER (WHERE buffer_value = 10) BETWEEN 80 AND 160,
                 STRING_AGG(buffer_value || ' min: ' || ROUND(a, 1) || ' km²', ', ' ORDER BY buffer_value)
          FROM (SELECT buffer_value, (ST_Area(isolines::geography) / 1e6)::NUMERIC AS a
                FROM pgr.cgo_multiisolines(17.0832, -22.5594, '5,10', 'car', 'time', 'from')) s$q$);

-- Reachable grid cells and segments ------------------------------------------------------------------------------------

CALL pg_temp.loine_check('cgo_grids car 10 min',
       $q$SELECT COUNT(*) BETWEEN 7000 AND 12000 AND COUNT(DISTINCT gitter_id_) = COUNT(*)
                     AND MIN(agg_cost) >= 0 AND MAX(agg_cost) <= 10,
                 COUNT(*) || ' cells, max ' || MAX(agg_cost) || ' min'
          FROM pgr.cgo_grids(17.0832, -22.5594, 10, 'car', 'time', 'from')$q$);

CALL pg_temp.loine_check('cgo_grids pedestrian 10 min',
       $q$SELECT COUNT(*) BETWEEN 60 AND 300 AND MAX(agg_cost) <= 10,
                 COUNT(*) || ' cells, max ' || MAX(agg_cost) || ' min'
          FROM pgr.cgo_grids(17.0832, -22.5594, 10, 'pedestrian', 'time', 'from')$q$);

CALL pg_temp.loine_check('cgo_segments car 10 min',
       $q$SELECT COUNT(*) BETWEEN 8000 AND 14000 AND MIN(agg_cost) >= 0 AND MAX(agg_cost) <= 10,
                 COUNT(*) || ' segments, max ' || MAX(agg_cost) || ' min'
          FROM pgr.cgo_segments(17.0832, -22.5594, 10, 'car', 'time', 'from')$q$);

-- Cost matrix ----------------------------------------------------------------------------------------------------------

CALL pg_temp.loine_check('cgo_costmatrix card time',
       $q$SELECT COUNT(*) = 25
                     AND COALESCE(MAX(agg_cost) FILTER (WHERE start_id = end_id), 0) = 0
                     AND MIN(agg_cost) FILTER (WHERE start_id <> end_id) >= 2
                     AND MAX(agg_cost) <= 25
                     AND ABS(MAX(agg_cost) FILTER (WHERE start_id = 'centre' AND end_id = 'katutura')
                         - (SELECT route_time FROM pgr.cgo_path(17.0832, -22.5594, 17.0500, -22.5280, 'card', 'time'))) <= 0.5,
                 COUNT(*) || ' pairs, ' || MIN(agg_cost) FILTER (WHERE start_id <> end_id) || '–' || MAX(agg_cost) || ' min'
          FROM pgr.cgo_costmatrix('pg_temp.loine_selftest_points', 'card', 'time')$q$);

CALL pg_temp.loine_check('cgo_costmatrix pedestrian time',
       $q$SELECT COUNT(*) = 25
                     AND ABS(MAX(agg_cost) FILTER (WHERE start_id = 'centre' AND end_id = 'katutura')
                         - (SELECT route_time FROM pgr.cgo_path(17.0832, -22.5594, 17.0500, -22.5280, 'pedestrian', 'time'))) <= 2,
                 'centre–katutura ' || MAX(agg_cost) FILTER (WHERE start_id = 'centre' AND end_id = 'katutura') || ' min'
          FROM pgr.cgo_costmatrix('pg_temp.loine_selftest_points', 'pedestrian', 'time')$q$);

CALL pg_temp.loine_check('cgo_costmatrix_snap_report',
       $q$SELECT COUNT(*) = 5 AND MAX(offset_m) < 500, 'max offset ' || MAX(offset_m) || ' m'
          FROM pgr.cgo_costmatrix_snap_report('pg_temp.loine_selftest_points', 'card')$q$);

-- Result ---------------------------------------------------------------------------------------------------------------

\pset footer off
SELECT nr, test, result, detail FROM loine_selftest ORDER BY nr;

SELECT (SELECT version FROM pgr.loine_info())                              AS loine,
       COUNT(*) FILTER (WHERE result = 'PASS') || ' of ' || COUNT(*) || ' passed' AS summary,
       CASE WHEN COUNT(*) FILTER (WHERE result = 'FAIL') = 0
                THEN 'Loine works with the sample data.'
            ELSE 'Some checks failed; please include this output in a bug report.' END AS conclusion
FROM loine_selftest;

-- psql ends with exit code 3 when a check failed, for use in scripts
SELECT COUNT(*) FILTER (WHERE result = 'FAIL') > 0 AS loine_failed FROM loine_selftest \gset
\if :loine_failed
DO $$ BEGIN RAISE EXCEPTION 'Loine self-test failed'; END $$;
\endif
