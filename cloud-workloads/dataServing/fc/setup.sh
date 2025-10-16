#!/usr/bin/env bash
set -euo pipefail

apt update 
apt install -y --no-install-recommends python3-yaml
rm -rf /var/lib/apt/lists/*

# install java
apt-get update
apt-get install -y openjdk-11-jdk



# -----------------------------
# Config (override via env)
# -----------------------------
CASSANDRA_VERSION="${CASSANDRA_VERSION:-4.1.6}"
CASSANDRA_HOME="${CASSANDRA_HOME:-/opt/cassandra}"
CASSANDRA_CONFIG="${CASSANDRA_CONFIG:-/etc/cassandra}"

# Minimal locale to avoid warnings on apt postinst scripts
export LANG="${LANG:-C.UTF-8}"
export LC_ALL="${LC_ALL:-C.UTF-8}"

# Require a non-empty version
if [[ -z "${CASSANDRA_VERSION}" ]]; then
  echo "ERROR: CASSANDRA_VERSION is empty. Set it (e.g., 4.1.6 or 3.11.16)." >&2
  exit 1
fi

# -----------------------------
# Packages (non-interactive)
# -----------------------------
export DEBIAN_FRONTEND=noninteractive
apt-get update -y
# ca-certificates ensures TLS works for https downloads
apt-get install -y --no-install-recommends \
  ca-certificates procps python3 iproute2 numactl wget \
  && rm -rf /var/lib/apt/lists/*

# -----------------------------
# Download + verify tarball
# -----------------------------
BASE="https://archive.apache.org/dist/cassandra/${CASSANDRA_VERSION}"
TGZ="apache-cassandra-${CASSANDRA_VERSION}-bin.tar.gz"

# Fail if HTTP status is not 200
wget -q --https-only --show-progress --progress=bar:force \
  "${BASE}/${TGZ}" -O /tmp/cassandra.tar.gz

wget -q --https-only --show-progress --progress=bar:force \
  "${BASE}/${TGZ}.sha512" -O /tmp/cassandra.tar.gz.sha512

# Verify checksum
# Apache Cassandra .sha512 files typically contain only the hex digest (no filename)
if grep -Eq '^[0-9a-fA-F]{128}$' /tmp/cassandra.tar.gz.sha512; then
  # Convert to "hash  filename" format expected by sha512sum -c
  echo "$(cat /tmp/cassandra.tar.gz.sha512)  /tmp/cassandra.tar.gz" | sha512sum --check --strict
else
  # If the .sha512 is already in "hash  filename" format, use it directly
  sha512sum --check --strict /tmp/cassandra.tar.gz.sha512
fi

rm -f /tmp/cassandra.tar.gz.sha512

# -----------------------------
# Extract + layout
# -----------------------------
mkdir -p "${CASSANDRA_HOME}"
tar -xzf /tmp/cassandra.tar.gz -C "${CASSANDRA_HOME}" --strip-components 1
rm -f /tmp/cassandra.tar.gz

# Move bundled conf to your config directory and symlink back
# (If you mounted CASSANDRA_CONFIG from outside, mkdir -p is a no-op)
mkdir -p "${CASSANDRA_CONFIG}"
if [[ -d "${CASSANDRA_HOME}/conf" && ! -L "${CASSANDRA_HOME}/conf" ]]; then
  # If config dir is empty, seed it with the default conf
  if [ -z "$(ls -A "${CASSANDRA_CONFIG}")" ]; then
    mv "${CASSANDRA_HOME}/conf"/* "${CASSANDRA_CONFIG}/" || true
  fi
  rm -rf "${CASSANDRA_HOME}/conf"
fi
ln -sT "${CASSANDRA_CONFIG}" "${CASSANDRA_HOME}/conf"

# Data & logs locations + symlinks
mkdir -p /var/lib/cassandra /var/log/cassandra
ln -sfn /var/lib/cassandra "${CASSANDRA_HOME}/data"
ln -sfn /var/log/cassandra "${CASSANDRA_HOME}/logs"

echo "Cassandra ${CASSANDRA_VERSION} installed to ${CASSANDRA_HOME}"
echo "Config at ${CASSANDRA_CONFIG}; data at /var/lib/cassandra; logs at /var/log/cassandra"


wget -q --show-progress --progress=bar:force \
  https://github.com/brianfrankcooper/YCSB/releases/download/0.17.0/ycsb-0.17.0.tar.gz \
  -O /ycsb-0.17.0.tar.gz \
  && tar -xzf /ycsb-0.17.0.tar.gz \
  && rm /ycsb-0.17.0.tar.gz \
  && mv /ycsb-0.17.0 /ycsb

