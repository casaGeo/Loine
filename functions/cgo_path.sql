CREATE OR REPLACE FUNCTION pgr.cgo_path(
    start_lon DOUBLE PRECISION,
    start_lat DOUBLE PRECISION,
    end_lon DOUBLE PRECISION,
    end_lat DOUBLE PRECISION,
    mode_of_transport TEXT,
    calculation_type TEXT
)
    RETURNS TABLE
            (
                route_time     NUMERIC,
                route_distance BIGINT,
                route_traffic  NUMERIC,
                geom           geometry
            )
    LANGUAGE plpgsql
    PARALLEL SAFE
AS
$function$
    -- DESCRIPTION : Create path based on to segments
    --               pedestrian: walking speed 5 km/h (0.72 s per metre, as in the isolines) for time and
    --               traffic, every edge can be walked in both directions.
DECLARE
    choose_cost  VARCHAR;
    v_reverse    VARCHAR;
    v_time_expr  VARCHAR;
    v_traf_expr  VARCHAR;
    ctrycode     VARCHAR(2);
    inner_limit  INTEGER DEFAULT 10000;
    start_time   TIMESTAMP;
    end_time     TIMESTAMP;
    elapsed_time INTERVAL;
    start_point  GEOMETRY;
    end_point    GEOMETRY;
    v_start_lon  INTEGER;
    v_start_lat  INTEGER;
    v_end_lon    INTEGER;
    v_end_lat    INTEGER;
BEGIN
    RAISE INFO 'cgo_path – Loine % – %', (pgr.loine_info()).version, (pgr.loine_info()).website;
    start_time = CLOCK_TIMESTAMP();
    -----------------------------------------------------------------------------------------------------------------------------------
    -- Start --checking INPUT / identification of the network ------------------------------------------------------------------
    ----------------------------------------------------------------------------------------------------------------------------

    SELECT pgr._check_input_routes(start_lon, start_lat, end_lon, end_lat, mode_of_transport, calculation_type)
    INTO ctrycode;

    -----------------------------------------------------------------------------------------------------------------------------------
-- Start Selecting the streets
-----------------------------------------------------------------------------------------------------------------------------------

    SELECT CASE
               WHEN calculation_type = 'time' THEN 'cost_time'
               WHEN calculation_type = 'distance' THEN 'cost_distance'
               WHEN calculation_type = 'traffic' THEN 'cost_traffic'
               END AS choose_cost
    INTO choose_cost;

    -- Cost of the edges for pgr_astar and of the route output (seconds, metres)
    IF mode_of_transport = 'pedestrian' THEN
        IF calculation_type IN ('time', 'traffic') THEN
            choose_cost := '(cost_distance * 0.72)';
        END IF;
        v_reverse := choose_cost;
        v_time_expr := 'net.cost_distance * 0.72';
        v_traf_expr := 'net.cost_distance * 0.72';
    ELSE
        v_reverse := '-1';
        v_time_expr := 'net.cost_time';
        v_traf_expr := 'net.cost_traffic';
    END IF;

    start_point := st_transform(st_setsrid(st_makepoint(start_lon, start_lat), 4326), pgr._srid());
    end_point := st_transform(st_setsrid(st_makepoint(end_lon, end_lat), 4326), pgr._srid());

    v_start_lon := ROUND(st_x(start_point))::INTEGER;
    v_start_lat := ROUND(st_y(start_point))::INTEGER;
    v_end_lon := ROUND(st_x(end_point))::INTEGER;
    v_end_lat := ROUND(st_y(end_point))::INTEGER;
    -- End data preparation
------------------------------------------------------------------------------------------------------------------------------------
    IF
        ABS(start_lon - end_lon) < 0.001 AND ABS(start_lat - end_lat) < 0.001
    THEN
        RETURN QUERY
            SELECT 0::NUMERIC     AS route_time,
                   0::BIGINT      AS route_distance,
                   0::NUMERIC     AS route_traffic,
                   NULL::GEOMETRY AS geom;
    ELSIF mode_of_transport IN ('car', 'care', 'card', 'caro', 'carl', 'pedestrian')
    THEN
        -- Preselection only once: pgr_astar returns the nodes and edges of the route; costs and geometry then come
        -- from pgr.edges via the index on source, the start and end pieces again from _starting_segment /
        -- _ending_segment (virtual edges 1–5 and 10001–10005). No temporary table.
        -- DISTINCT ON (id): the preselection contains edges several times (buffer, rectangle and base network
        -- overlap); with duplicate edge ids pgr_astar returns wrong routes.
        -- pedestrian: an edge can be walked against its direction, then its source is the next node of the route
        -- (next_node); the join on source therefore uses both nodes.
        RETURN QUERY
            EXECUTE
            '
            WITH route AS (SELECT r.node, LEAD(r.node) OVER (ORDER BY r.seq) AS next_node, r.edge
                           FROM pgr_astar(
                                    ''SELECT DISTINCT ON (id) id, source::bigint, target::bigint, ' || choose_cost || '::double precision AS cost,
                                             ' || v_reverse || '::double precision AS reverse_cost, x1, y1, x2, y2
                                      FROM pgr._preselection_routes(' || v_start_lon || ',' || v_start_lat || ',' ||
            v_end_lon || ','
                || v_end_lat || ',''''' || mode_of_transport || ''''',' || inner_limit || ')'',
                                    1, 10001, true, 2) r),
                 net AS (SELECT e.id, e.cost_time, e.cost_distance, e.cost_traffic, e.geom
                         FROM (SELECT * FROM route WHERE edge > 0) r
                                  CROSS JOIN LATERAL (SELECT e.id, e.cost_time, e.cost_distance, e.cost_traffic, e.geom
                                                      FROM pgr.edges e
                                                      WHERE e.source IN (r.node, r.next_node) AND e.id = r.edge
                                                      LIMIT 1) e
                         UNION ALL
                         SELECT ss.id, ss.cost_time, ss.cost_distance, ss.cost_traffic, ss.geom
                         FROM pgr._starting_segment(' || v_start_lon || ',' || v_start_lat || ',''' ||
            mode_of_transport || ''') ss
                         WHERE ss.id IN (SELECT edge FROM route)
                         UNION ALL
                         SELECT es.id, es.cost_time, es.cost_distance, es.cost_traffic, es.geom
                         FROM pgr._ending_segment(' || v_end_lon || ',' || v_end_lat || ',''' || mode_of_transport || ''') es
                         WHERE es.id IN (SELECT edge FROM route))
            SELECT SUM(route_time)::NUMERIC(10,2)       AS route_time,
                   SUM(route_distance)::BIGINT          AS route_distance,
                   SUM(route_traffic)::NUMERIC(10,2)    AS route_traffic,
                   ST_Union(ST_Transform(geom, 4326))   AS geom
            FROM (SELECT DISTINCT ON (net.id)
                         ' || v_time_expr || ' / 60.0 AS route_time,
                         net.cost_distance       AS route_distance,
                         ' || v_traf_expr || ' / 60.0 AS route_traffic,
                         net.geom
                  FROM net
                  WHERE geometrytype(net.geom) = ''LINESTRING'') AS route_segments;';

    END IF;
    end_time = CLOCK_TIMESTAMP();
    elapsed_time = end_time - start_time;
    RAISE NOTICE 'Execution Time for cgo_path: %', elapsed_time;
END
    ;
$function$;
