# Security

## Supported versions

Security fixes are made for the latest Loine version only. Check your version with:

```sql
SELECT * FROM pgr.loine_info();
```

## Reporting a vulnerability

Please do **not** report security vulnerabilities in public, for example in GitHub issues or discussions.

Send a description to **info@casageo.de** with the subject "Loine security". Include the Loine version, the PostgreSQL, PostGIS and pgRouting versions, and the steps or SQL statements that show the problem.

We confirm receipt within five working days and inform you when a fix is available. Please give us reasonable time to publish a fix before you disclose the vulnerability.

## Scope

Loine runs inside your PostgreSQL database with the rights of the calling user. Securing the database server, users, roles and network access is the responsibility of the operator.
