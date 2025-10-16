#!/bin/bash
# cleanup.sh
# Usage:
#   ./cleanup.sh <server_ip[,ip2,ip3,...]> [--drop | --truncate] [--keyspace ycsb] [--table usertable]
#
# Examples:
#   ./cleanup.sh 127.0.0.1 --drop                  # drop the whole keyspace (default: ycsb)
#   ./cleanup.sh 127.0.0.1 --truncate              # truncate only usertable in ycsb
#   ./cleanup.sh 10.0.0.2,10.0.0.3 --drop --keyspace bench --table kv

set -euo pipefail

if [ $# -lt 1 ]; then
  echo "usage: $0 <server_ip[,ip2,...]> [--drop | --truncate] [--keyspace NAME] [--table NAME]"
  exit 1
fi

HOSTS="$1"
shift || true

# Defaults match YCSB Cassandra-CQL binding
ACTION="drop"              # default action: drop keyspace
KEYSPACE="ycsb"
TABLE="usertable"

while (( "$#" )); do
  case "$1" in
    --drop) ACTION="drop"; shift ;;
    --truncate) ACTION="truncate"; shift ;;
    --keyspace) KEYSPACE="$2"; shift 2 ;;
    --table) TABLE="$2"; shift 2 ;;
    *) echo "Unknown option: $1"; exit 1 ;;
  esac
done

echo '======================================================'
echo "Cleanup target: $ACTION"
echo "Keyspace: $KEYSPACE"
[ "$ACTION" = "truncate" ] && echo "Table: $TABLE"
echo '======================================================'

# Use the first host as the cqlsh contact point
FIRST_SERVER=$(cut -d',' -f1 <<< "$HOSTS")

echo '[*] Checking Cassandra availability...'
until cqlsh -e "DESCRIBE KEYSPACES;" "$FIRST_SERVER" >/dev/null 2>&1; do
  echo '    Cannot connect yet. Retrying in 5s...'
  sleep 5
done
echo '    Cassandra is reachable.'

if [ "$ACTION" = "drop" ]; then
  echo '======================================================'
  echo "Dropping keyspace $KEYSPACE (this deletes all tables/data in it)"
  echo '======================================================'
  cqlsh -e "DROP KEYSPACE IF EXISTS $KEYSPACE;" "$FIRST_SERVER"
  echo "[OK] Keyspace $KEYSPACE dropped."
else
  echo '======================================================'
  echo "Truncating $KEYSPACE.$TABLE (keep schema; delete rows)"
  echo '======================================================'
  # Ensure keyspace/table exist (fail gracefully if not)
  if cqlsh -e "DESCRIBE KEYSPACE $KEYSPACE;" "$FIRST_SERVER" >/dev/null 2>&1; then
    cqlsh -e "TRUNCATE $KEYSPACE.$TABLE;" "$FIRST_SERVER"
    echo "[OK] Truncated $KEYSPACE.$TABLE."
  else
    echo "[WARN] Keyspace $KEYSPACE not found. Nothing to truncate."
  fi
fi

echo '======================================================'
echo 'Cleanup complete.'
echo '======================================================'
