# Changelog

All changes to the Loine functions. The Loine version changes only when the functions change; the data formats the functions can read are listed in `DATA_FORMATS`.

## Unreleased

- `install/loine_admin.sql`: `loine_admin.terminate_sessions()` disconnected all client sessions of the server, including its own and those of other databases, because PostgreSQL could evaluate `pg_terminate_backend()` before the other conditions. It now selects the other sessions of the current database first and disconnects only those. The functions are unchanged; the Loine version stays 3.0.5.
- Bug reports go by email to info@casageo.de instead of GitHub issues (README, SUPPORT.md, CONTRIBUTING.md, sample, issue template removed).
- Links to the casaGeo website point to the English pages `/en/downloads.html` and `/en/loine.html` (README, SUPPORT.md, sample).

## 3.0.5 – 2026-12-04

- `cgo_path` with `pedestrian` returned no route. Routes on foot are now calculated at walking speed (5 km/h, as in the isolines), and every road can be walked in both directions.
- `cgo_costmatrix` with `pedestrian` and `time` returned travel times by car. It now uses walking speed as well.
- Self-test for the sample data (`sample/windhoek_test.sql`).
- `install/loine_admin.sql`: `drop_installation` can drop the active installation with `p_active => TRUE`, for databases without space for two installations. `switch_installation` takes over the privileges on `pgr` before the previous installation is dropped (`p_old => 'drop'`).
- `install/loine_install.sql`: `pgr.loine_installed` gets the columns `prepared_year`, `attribution_de` and `attribution_en` (attribution of the data sources); country codes are `VARCHAR`.

Data format: 1 (unchanged).

## 3.0.4 – 2026-12-04

- `cgo_costmatrix_snap_report`: `x_used`, `y_used` and `offset_m` were wrong in all regions, because the snapped position was read in 100 m units as metres. They are now converted correctly; accuracy about 50 m.
- Sample data for Windhoek, Namibia, in `sample/`, with example queries.

Data format: 1 (unchanged).

## 3.0.3 – 2026-11-25

- `cgo_grids` and the grid cells of the isolines: the neighbouring cells added in 3.0.2 are removed again. The rule also added cells along roads that were not reached and doubled the run time for large areas. The result is the same as in 3.0.1.
- Known limitation: cells crossed only by ways outside the road categories of the mode of transport (for example footways for `card`) are not included.

Data format: 1.

## 3.0.2 – 2026-11-24

- `cgo_grids`: neighbouring cells (north, south, east, west) of every reached road cell are added (removed again in 3.0.3).
- `_data_formats()`: data formats of the country data the functions can read, also in the file `DATA_FORMATS`.
- `install/loine_admin.sql`: installation of complete deliveries in a schema `pgr_YYYYMMDD`, quick check, switching to `pgr` and dropping old installations.

Data format: 1.

## 3.0.1 – 2026-11-24

- `_srid`: returned 3035 when the functions were installed in a delivery schema `pgr_YYYYMMDD`, which was wrong for Africa and North America.

## 3.0.0 – 2026-11-03

First public release under AGPL-3.0-only.

- Routes, isolines, reachable segments and grid cells, cost matrices
- Preselection of routes over a base network (`net_level`)
- Regional projections for Europe (EPSG:3035), Africa and North America
