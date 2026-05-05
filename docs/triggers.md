# Triggers

| Name | Severity | Condition |
|------|----------|-----------|
| PostgreSQL: ping fails | High | `pgsql.ping = 0` |
| PostgreSQL: replication lag is high | Average | `pgsql.replication.lag_seconds > {$ZBX.PG.LAG.HIGH}` |
| PostgreSQL: cache hit-rate is low | Warning | `pgsql.cache.hitrate < {$ZBX.PG.HITRATE.LOW}` |
| PostgreSQL: too many long-running queries | Warning | `pgsql.long_running_queries[secs] > {$ZBX.PG.LONG_QUERY.MAX}` |
| PostgreSQL: too many idle-in-transaction sessions | Warning | `pgsql.connections.idle_in_transaction > {$ZBX.PG.IDLE_IN_TX.MAX}` |

## Read-only role

```sql
CREATE ROLE zbx_monitor WITH LOGIN PASSWORD 'STRONG';
GRANT pg_monitor TO zbx_monitor;
GRANT CONNECT ON DATABASE postgres TO zbx_monitor;
```

`pg_monitor` (PostgreSQL 10+) is the magic grant that lets the role read
`pg_stat_*`, `pg_replication_slots`, and `pg_stat_activity` without owning
the queries.

## Macros

| Macro | Default |
|-------|---------|
| `{$ZBX.PG.LAG.HIGH}` | 60 |
| `{$ZBX.PG.HITRATE.LOW}` | 90 |
| `{$ZBX.PG.LONG_QUERY.SECS}` | 300 |
| `{$ZBX.PG.LONG_QUERY.MAX}` | 10 |
| `{$ZBX.PG.IDLE_IN_TX.MAX}` | 30 |
