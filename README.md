# Loine

**Routing, isolines and cost matrices directly in your PostgreSQL database.**

Website: [www.casageo.de/en/loine.html](https://www.casageo.de/en/loine.html) – data preparation, support and commercial licenses

Loine delivers a ready-to-use road network for PostgreSQL/PostGIS together with a set of SQL functions for routing and reachability analysis. Install it in your own database and run routes, isolines, reachable grid cells and cost matrices with plain SQL – no external routing service, no API limits, no data leaving your infrastructure.

## Features

- **Routes** – fastest or shortest path between two points with travel time, distance and geometry
- **Isolines** – reachability polygons for one or several travel times or distances, from or to a location
- **Reachable segments** – every road segment within a budget, with its exact cost
- **Reachable grid cells** – 100 m grid cells within a budget, with their exact cost, for location and catchment analytics
- **Cost matrices** – travel time or distance between all pairs of an arbitrary set of points in a single call
- **Several modes of transport** – multiple car profiles, pedestrian and an unrestricted network mode
- **Realistic network** – one-way streets, turn restrictions and turn costs
- **Cross-border** – neighbouring countries are connected at their border crossings, so routes and isolines continue across borders

## How it works

The country data is delivered by casaGeo as a complete delivery: one PostgreSQL dump with all ordered countries in its own schema `pgr_YYYYMMDD`. Each country contains:

| Table | Content |
|---|---|
| `edges` | Directed, routable road network with length, travel time and street category |
| `grids` | 100 m grid cells linked to the road network |
| `cluster`, `kacheln`, `partition` | 10 km clusters and 100 km tiles for fast preselection |
| `meta` | Data source, release and build information |

The network is based on HERE or OpenStreetMap data. Within Europe the grid follows the INSPIRE grid (EPSG:3035); outside Europe Loine uses continental equal-area projections with the same grid structure (Africa, North America incl. Central America).

The SQL functions use pgRouting and select only the part of the network a request needs, so queries stay fast even on country-wide or multi-country networks.

### Road network tables

The Loine routing functions work on two tables: `pgr.edges` (road network) and `pgr.grids` (100 m grid cells linked to the road network). The tables can also be used without the Loine functions, for example directly with pgRouting or in QGIS.

Preparing the road networks is not part of the Loine software. casaGeo provides prepared networks for Loine per country. If you want to prepare your own network, see the requirements in [Preparing your own networks](docs/tables.md#preparing-your-own-networks).

## Requirements

- PostgreSQL 18 with PostGIS and pgRouting (4.1.0 or later recommended; older versions work, but are much slower)
- PostgreSQL client tools `psql` and `pg_restore`, version 18 or later

## Quick start

The software is in this repository. To try Loine, use the sample data for Windhoek, Namibia, in [`sample/`](sample/README.md) (about 11 MB); the commands below install it. Prepared networks of selected countries can be downloaded free of charge from the [casaGeo website](https://www.casageo.de/en/downloads.html); current networks, further countries and HERE networks are delivered by casaGeo (see [Contact](#contact)). For a country package, replace the file name and the schema `pgr_20261015` with those of the package.

A new delivery is installed next to the running installation `pgr`, tested and then switched to `pgr`, so applications keep working during the installation.

**Loine installer:** for Linux and Windows, casaGeo provides a graphical installer that guides you through these steps and loads the data into an existing PostgreSQL database. It can be downloaded from the [casaGeo website](https://www.casageo.de/en/downloads.html) and is free to use, but not open source; it is not covered by the AGPL of this repository. The steps below do the same with `psql` and `pg_restore`, for example for automated deployments.

Prepare the database (once, and again with every new Loine version):

```
psql -h localhost -U postgres -d mydb -f install/loine_admin.sql
```

Restore the delivery. This creates the schema `pgr_20261015` with data, indexes, statistics and the base network for routes:

```
pg_restore -h localhost -U postgres -d mydb --no-owner -j 4 sample/loine_pgr_20261015_osm_na_windhoek_sample.dump
```

Install the functions into the schema of the delivery: `install/loine_functions.sql` with every `pgr.` replaced by `pgr_20261015.`, for example with Perl (Linux, macOS):

```
perl -pe 's/\bpgr\./pgr_20261015./g' install/loine_functions.sql | psql -h localhost -U postgres -d mydb
```

Check the delivery and switch it to `pgr`:

```sql
SELECT * FROM loine_admin.check_installation('pgr_20261015');
CALL loine_admin.switch_installation('pgr_20261015');                    -- previous installation is kept as pgr_<date>
CALL loine_admin.switch_installation('pgr_20261015', p_old => 'drop');   -- or: previous installation is dropped
```

Other administration commands:

```sql
SELECT * FROM loine_admin.installations();                 -- all installations in the database
CALL loine_admin.switch_installation('pgr_20250510');      -- switch back to an earlier installation
CALL loine_admin.drop_installation('pgr_20250510');        -- drop an inactive installation
CALL loine_admin.drop_installation('pgr', p_active => TRUE); -- drop the active installation, if there is no space for two
```

After switching, applications should reconnect to the database.

With the sample data, the self-test checks every function and shows PASS or FAIL per check:

```
psql -h localhost -U postgres -d mydb -f sample/windhoek_test.sql
```

Check the installed version:

```sql
SELECT * FROM pgr.loine_info();
```

### Updating the software

A new Loine version without new country data only replaces the functions of the running installation:

```
psql -h localhost -U postgres -d mydb -f install/loine_admin.sql
psql -h localhost -U postgres -d mydb -f install/loine_functions.sql
```

The [changelog](CHANGELOG.md) says if a new version needs new country data (file `DATA_FORMATS`).

## Usage

All coordinates are WGS84 longitude/latitude. The examples use the sample data for Windhoek; the location is the city centre (Independence Avenue).

```sql
-- Route by travel time from the city centre to Katutura
SELECT * FROM pgr.cgo_path(17.0832, -22.5594, 17.0500, -22.5280, 'car', 'time');

-- 10-minute isoline from a location
SELECT pgr.cgo_isoline(17.0832, -22.5594, 10, 'car', 'time', 'from');

-- 5 and 10-minute isolines in one call
SELECT * FROM pgr.cgo_multiisolines(17.0832, -22.5594, '5,10', 'car', 'time', 'from');

-- 100 m grid cells reachable within 10 minutes
SELECT * FROM pgr.cgo_grids(17.0832, -22.5594, 10, 'car', 'time', 'from');

-- Travel time matrix between all points of a table (columns node_id, x, y)
SELECT * FROM pgr.cgo_costmatrix('public.windhoek_locations', 'card', 'time');
```

The table `public.windhoek_locations` and further queries are in [`sample/windhoek_examples.sql`](sample/windhoek_examples.sql). The sample data covers 30 × 30 km around the city centre; for travel times above 10 minutes, the edge of the sample cuts off the results.

### Functions

| Function | Returns |
|---|---|
| `pgr.cgo_path(start_lon, start_lat, end_lon, end_lat, mode, calc)` | Route time, distance, traffic cost and geometry |
| `pgr.cgo_isoline(lon, lat, value, mode, calc, direction)` | Isoline polygon |
| `pgr.cgo_multiisolines(lon, lat, 'v1,v2,…', mode, calc, direction)` | One isoline per value |
| `pgr.cgo_isoline_static(lon, lat, value, mode, calc, direction)` | Isoline polygon, static catchment variant |
| `pgr.cgo_segments(lon, lat, value, mode, calc, direction)` | Reachable road segments with cost |
| `pgr.cgo_grids(lon, lat, value, mode, calc, direction)` | Reachable 100 m grid cells with cost |
| `pgr.cgo_costmatrix(input_table, mode, calc)` | Cost between all point pairs (N×N) |
| `pgr.cgo_costmatrix_snap_report(input_table, mode)` | Distance between input points and their position on the network |

### Parameters

| Parameter | Values |
|---|---|
| `mode` – routes | `car`, `card`, `caro`, `care`, `carl`, `pedestrian` |
| `mode` – isolines, segments, grid cells | `car`, `card`, `caro`, `care`, `pedestrian`, `no_mode` |
| `mode` – cost matrices | `card`, `caro`, `care`, `pedestrian`, `no_mode` |
| `calc` | `time` (minutes), `distance` (metres), `traffic` (minutes; not for cost matrices) |
| `direction` | `from` (outbound from the location), `to` (inbound to the location) |

## Repository layout

| Path | Content |
|---|---|
| `install/loine_install.sql` | Schema `pgr` with empty target tables and `loine_finalize`, for your own networks (see `docs/tables.md`); not needed for a delivery |
| `install/loine_functions.sql` | All functions in one file, generated from `install/upgrade_drops.sql` and `functions/` |
| `install/upgrade_drops.sql` | Removes functions whose signature changed compared to earlier versions |
| `install/loine_admin.sql` | Schema `loine_admin`: switch between complete deliveries (schema `pgr_YYYYMMDD` → `pgr`) and drop old ones |
| `functions/` | One file per function or procedure |
| `docs/tables.md` | Structure of the tables `pgr.edges` and `pgr.grids` and requirements for your own networks |
| `sample/` | Sample data for Windhoek, Namibia (OpenStreetMap, ODbL 1.0), with checksum, manifest, attribution, example queries and self-test |
| `VERSION` | Version of this release, also returned by `pgr.loine_info()` |
| `DATA_FORMATS` | Data formats of the country data this release can read, also returned by `pgr._data_formats()` |

All objects are created in the schema `pgr`, except the administration of complete deliveries in `loine_admin`. Names starting with `cgo_` are the query functions, names starting with `loine_` are administration routines you call directly, and names starting with `_` are internal helpers that are not meant to be called directly.

## Typical applications

- Catchment areas and drive-time zones for retail, healthcare and public services
- Location planning and site comparison
- Population and potential analysis on 100 m grid cells
- Accessibility studies and coverage analysis
- Distance and travel time matrices for logistics and planning

## Documentation

- This README: installation, functions and parameters
- [docs/tables.md](docs/tables.md): structure of the tables `pgr.edges` and `pgr.grids` and requirements for your own networks
- [sample/README.md](sample/README.md): sample data for Windhoek, installation, self-test, limits and licence
- [CHANGELOG.md](CHANGELOG.md): changes per version
- `functions/`: one file per function; the comments in the files describe what each function does
- [Loine website](https://www.casageo.de/en/loine.html): data preparation, support and commercial licenses

## Contributions

Loine is developed exclusively by casaGeo Data + Services GmbH and does not accept external contributions; pull requests are closed without review. Please send bug reports and security vulnerabilities by email to info@casageo.de (see [SUPPORT.md](SUPPORT.md) and [SECURITY.md](SECURITY.md)). For new functions, adapted versions, data and support, see [SUPPORT.md](SUPPORT.md) and [CONTRIBUTING.md](CONTRIBUTING.md).

## Use of AI

Parts of the source code and documentation of Loine were written with the help of AI assistants. casaGeo reviews, tests and edits all AI-assisted content before it is released and is responsible for it.

## License

Loine is developed and maintained by **casaGeo Data + Services GmbH**.

Copyright © 2026 casaGeo Data + Services GmbH.

Loine is available under a **dual licensing model**:

### Open Source License — AGPL-3.0-only

Loine is licensed under the GNU Affero General Public License version 3 only (AGPL-3.0-only).

You are free to use, modify, and redistribute Loine under the terms of this license.

The AGPL-3.0 requires compliance with its copyleft obligations, including applicable source code disclosure requirements when distributing modified versions or providing modified software over a network.

See the [LICENSE](LICENSE) file for the complete license terms.

### Commercial License

For organizations that wish to use or integrate Loine without being subject to the obligations of the AGPL-3.0, a separate commercial license is available.

Commercial licensing terms are provided by casaGeo Data + Services GmbH upon request.

### Road network data

Apart from the sample data in [`sample/`](sample/README.md), this repository contains software only, no road network data. The AGPL does not apply to the data. Networks prepared from OpenStreetMap, including the sample data, are licensed under the [Open Database License (ODbL) 1.0](https://opendatacommons.org/licenses/odbl/1-0/) (© OpenStreetMap contributors); networks prepared from HERE data are subject to the HERE license terms.

### Copyright and Attribution

All applicable copyright and license notices must be preserved in accordance with the AGPL-3.0.

Loine and casaGeo are names associated with casaGeo Data + Services GmbH. No trademark rights are granted by the open-source license.

## Contact

Loine is developed by casaGeo Data + Services GmbH. For coverage, data sources and licensing, please get in touch.

E: info@casageo.de  
W: https://www.casageo.de/
