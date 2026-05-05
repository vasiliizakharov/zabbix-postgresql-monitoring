# zabbix-postgresql-monitoring

Zabbix 7.0 template for PostgreSQL using `psql` + `.pgpass`. No extensions
required; works against managed databases (RDS, Cloud SQL) too if the
read-only role can be created.

## What it monitors

- Availability (`SELECT 1` ping), server version
- Connections: active / idle / idle-in-transaction / max
- Transactions: commits, rollbacks, deadlocks, conflicts
- Cache hit rate (`pg_stat_database`)
- Streaming replication: lag bytes, lag seconds
- Replication slots LLD + per-slot lag bytes
- Long-running queries (configurable threshold)
- LLD of user databases

## Requirements

- PostgreSQL 10+ (uses the `pg_monitor` role)
- `psql` client on the agent host
- Read-only role (see [docs/triggers.md](docs/triggers.md) for SQL)

### Credentials

`/var/lib/zabbix/.pgpass` (chmod 600, owned by zabbix):

```
127.0.0.1:5432:*:zbx_monitor:STRONG_PASSWORD
```

## Install

```sh
sudo ./install.sh
```

The installer creates a placeholder `.pgpass` if missing. Edit the password
before triggers start firing. Then import `template/template.yaml` in the
Zabbix UI.

## Items

See `userparameter_postgresql.conf`. Highlights:

- `pgsql.ping`, `pgsql.version`
- `pgsql.connections.{active,idle,idle_in_transaction,max}`
- `pgsql.transactions.{commit,rollback}`, `pgsql.{deadlocks,conflicts}`
- `pgsql.cache.hitrate`
- `pgsql.replication.{lag_bytes,lag_seconds}`
- `pgsql.replication.slot.{discovery,lag[slot]}`
- `pgsql.long_running_queries[secs]`
- `pgsql.databases.discovery`

## Triggers

See [docs/triggers.md](docs/triggers.md).

## Macros

| Macro | Default |
|-------|---------|
| `{$ZBX.PG.LAG.HIGH}` | 60 |
| `{$ZBX.PG.HITRATE.LOW}` | 90 |
| `{$ZBX.PG.LONG_QUERY.SECS}` | 300 |
| `{$ZBX.PG.LONG_QUERY.MAX}` | 10 |
| `{$ZBX.PG.IDLE_IN_TX.MAX}` | 30 |

## Troubleshooting

- All items return empty: check `sudo -u zabbix psql -c "SELECT 1"`. The
  `.pgpass` file must be owned by `zabbix:zabbix` with mode `0600`.
- `pgsql.replication.lag_seconds` is `0` on the primary: the query uses
  `pg_last_xact_replay_timestamp()` which only updates on a replica. That
  is expected.
- `cache.hitrate` returns `0` on a fresh cluster: too few queries to draw
  a ratio. Wait for traffic.

## License

MIT — see [LICENSE](LICENSE).
