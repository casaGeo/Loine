-- Loine sample queries for the Windhoek sample data (sample/README.md)
-- All coordinates are WGS84 longitude/latitude. Results are in minutes (time) or metres (distance).

-- Route by travel time: city centre (Independence Avenue) to Katutura
SELECT route_time, route_distance, geom
FROM pgr.cgo_path(17.0832, -22.5594, 17.0500, -22.5280, 'car', 'time');

-- 10-minute isoline from the city centre
SELECT pgr.cgo_isoline(17.0832, -22.5594, 10, 'car', 'time', 'from') AS geom;

-- 5 and 10-minute isolines in one call
SELECT buffer_value, isolines AS geom
FROM pgr.cgo_multiisolines(17.0832, -22.5594, '5,10', 'car', 'time', 'from');

-- 100 m grid cells reachable within 10 minutes, with their travel time
SELECT gitter_id_, agg_cost, geom
FROM pgr.cgo_grids(17.0832, -22.5594, 10, 'car', 'time', 'from');

-- Road segments reachable within 10 minutes
SELECT id, agg_cost, geom
FROM pgr.cgo_segments(17.0832, -22.5594, 10, 'car', 'time', 'from');

-- Travel time matrix between five locations
CREATE TABLE public.windhoek_locations
(
    node_id TEXT,
    x       DOUBLE PRECISION,
    y       DOUBLE PRECISION
);
INSERT INTO public.windhoek_locations
VALUES ('centre', 17.0832, -22.5594),
       ('katutura', 17.0500, -22.5280),
       ('klein_windhoek', 17.1050, -22.5700),
       ('eros_airport', 17.0790, -22.6100),
       ('olympia', 17.0900, -22.5950);

SELECT *
FROM pgr.cgo_costmatrix('public.windhoek_locations', 'card', 'time')
ORDER BY start_id, end_id;
