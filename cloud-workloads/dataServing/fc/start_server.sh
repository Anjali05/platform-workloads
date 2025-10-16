#!/bin/bash
set -euo pipefail

export CASSANDRA_HOME=/opt/cassandra
export CASSANDRA_CONFIG=/etc/cassandra
export PATH="$CASSANDRA_HOME/bin:$PATH"

/root/server-entrypoint.py --listen-ip 127.0.0.1