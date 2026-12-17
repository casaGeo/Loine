# Sample data: Windhoek (Namibia)

A small Loine delivery to try out the functions without downloading a full country package.

| | |
|---|---|
| Area | Windhoek, Namibia: 3 × 3 clusters of 10 km (30 × 30 km) around the city centre |
| Data | OpenStreetMap, data version OSM 20261015, cut from the Namibia delivery `pgr_20261015` |
| Content | 159,126 edges (42,018 road segments), 199,735 grid rows, 1 tile |
| Projection | Lambert azimuthal equal-area Africa (SRID 990001, installed by `install/loine_admin.sql`) |
| File | `loine_pgr_20261015_osm_na_windhoek_sample.dump` (about 11 MB), checksum and manifest next to it |

## Installation

The sample is installed like a full delivery (see the [Quick start](../README.md#quick-start)):

```
psql -h localhost -U postgres -d mydb -f install/loine_admin.sql
pg_restore -h localhost -U postgres -d mydb --no-owner -j 4 sample/loine_pgr_20261015_osm_na_windhoek_sample.dump
perl -pe 's/\bpgr\./pgr_20261015./g' install/loine_functions.sql | psql -h localhost -U postgres -d mydb
```

```sql
SELECT * FROM loine_admin.check_installation('pgr_20261015');
CALL loine_admin.switch_installation('pgr_20261015');
```

Check that everything works with the self-test. It calls every function with the sample data and shows PASS or FAIL per check; it creates only temporary objects:

```
psql -h localhost -U postgres -d mydb -f sample/windhoek_test.sql
```

If a check fails, psql ends with exit code 3; please send the output with your bug report to info@casageo.de (see [SUPPORT.md](../SUPPORT.md#reporting-a-bug)). Then run the queries in [`windhoek_examples.sql`](windhoek_examples.sql).

## Limits

The sample ends 13 to 17 km from the city centre. Up to 10 minutes by car from the centre, routes, isolines and grid cells are identical to the full Namibia delivery. For longer travel times the edge of the sample cuts off the result along the main roads. For other areas or travel times, use the full Namibia package from [casageo.de](https://www.casageo.de/de/downloads.html).

## Licence

The data is made available under the [Open Database License (ODbL) 1.0](https://opendatacommons.org/licenses/odbl/1-0/), not under the AGPL of the Loine software. Keep the attribution in [`ATTRIBUTION.txt`](ATTRIBUTION.txt) (also stored in `pgr.loine_installed`) whenever you pass on the data, and credit "© OpenStreetMap contributors" in maps or reports made from it.
