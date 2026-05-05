#!/usr/bin/env bash
# PostgreSQL metrics for Zabbix.
# Author: Vasilii Zakharov <vasiliiazakharov@gmail.com>

set -euo pipefail

export PGHOST="${PGHOST:-127.0.0.1}"
export PGPORT="${PGPORT:-5432}"
export PGUSER="${PGUSER:-zbx_monitor}"
export PGDATABASE="${PGDATABASE:-postgres}"
export PGPASSFILE="${PGPASSFILE:-/var/lib/zabbix/.pgpass}"
export PGCONNECT_TIMEOUT=3

q() {
  psql -tA -c "$1" 2>/dev/null
}

mode="${1:-}"
sub="${2:-}"
arg="${3:-}"

case "$mode" in
  ping)
    if q "SELECT 1" | grep -q 1; then echo 1; else echo 0; fi
    ;;
  version)
    q "SHOW server_version" | head -1
    ;;
  connections)
    case "$sub" in
      active)                 q "SELECT count(*) FROM pg_stat_activity WHERE state='active'" ;;
      idle)                   q "SELECT count(*) FROM pg_stat_activity WHERE state='idle'" ;;
      idle_in_transaction)    q "SELECT count(*) FROM pg_stat_activity WHERE state LIKE 'idle in transaction%'" ;;
      max)                    q "SHOW max_connections" ;;
      *) echo 0 ;;
    esac
    ;;
  xact)
    case "$sub" in
      commit)     q "SELECT COALESCE(sum(xact_commit),0) FROM pg_stat_database" ;;
      rollback)   q "SELECT COALESCE(sum(xact_rollback),0) FROM pg_stat_database" ;;
      deadlocks)  q "SELECT COALESCE(sum(deadlocks),0) FROM pg_stat_database" ;;
      conflicts)  q "SELECT COALESCE(sum(conflicts),0) FROM pg_stat_database" ;;
      *) echo 0 ;;
    esac
    ;;
  hitrate)
    q "SELECT round(100.0 * sum(blks_hit) / NULLIF(sum(blks_hit)+sum(blks_read),0), 4) FROM pg_stat_database" \
      | awk '{print ($1==""?0:$1)}'
    ;;
  repl)
    case "$sub" in
      lag_bytes)
        q "SELECT COALESCE(MAX(pg_wal_lsn_diff(pg_current_wal_lsn(), replay_lsn)),0) FROM pg_stat_replication"
        ;;
      lag_seconds)
        q "SELECT COALESCE(MAX(EXTRACT(EPOCH FROM (now() - pg_last_xact_replay_timestamp())))::int,0)"
        ;;
      slot_discovery)
        first=1
        printf '{"data":['
        while IFS= read -r slot; do
          [[ -z "$slot" ]] && continue
          if [[ $first -eq 1 ]]; then first=0; else printf ','; fi
          printf '{"{#SLOT}":"%s"}' "$slot"
        done < <(q "SELECT slot_name FROM pg_replication_slots")
        printf ']}\n'
        ;;
      slot_lag)
        q "SELECT COALESCE(pg_wal_lsn_diff(pg_current_wal_lsn(), restart_lsn),0) FROM pg_replication_slots WHERE slot_name='${arg}'"
        ;;
      *) echo 0 ;;
    esac
    ;;
  long_queries)
    secs="${sub:-300}"
    q "SELECT count(*) FROM pg_stat_activity WHERE state='active' AND now() - query_start > interval '${secs} seconds' AND backend_type='client backend'"
    ;;
  db_discovery)
    first=1
    printf '{"data":['
    while IFS= read -r db; do
      [[ -z "$db" ]] && continue
      if [[ $first -eq 1 ]]; then first=0; else printf ','; fi
      printf '{"{#DBNAME}":"%s"}' "$db"
    done < <(q "SELECT datname FROM pg_database WHERE datistemplate=false AND datname<>'postgres'")
    printf ']}\n'
    ;;
  *)
    echo "usage: $0 <mode> [args]" >&2
    exit 2
    ;;
esac
