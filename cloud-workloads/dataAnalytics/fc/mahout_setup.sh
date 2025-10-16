#!/usr/bin/env bash
set -e

MAHOUT_VERSION=14.1
MAHOUT_HOME=/opt/mahout-${MAHOUT_VERSION}

mkdir -p "${MAHOUT_HOME}" /user /data

URL="https://downloads.apache.org/mahout/${MAHOUT_VERSION}/apache-mahout-distribution-${MAHOUT_VERSION}.tar.gz"
curl -fsSL "${URL}" | tar -xz -C "${MAHOUT_HOME}"

cp files/benchmark.sh /root/
cp files/docker-entrypoint.py /root/
cp files/mahout-examples-0.13.0-job.jar "${MAHOUT_HOME}/"
cp -r files/categories /user/
cp -r data/* /data/

chmod +x /root/benchmark.sh /root/docker-entrypoint.py
ln -sf /root/benchmark.sh /bin/benchmark



# Put on PATH for current shell (and optionally persist to system-wide profile)
export PATH="${MAHOUT_HOME}/bin:${PATH}" # add to ~/.bashrc

# Optional: system-wide symlink if scripts call /bin/mahout
ln -sf "${MAHOUT_HOME}/bin/mahout" /bin/mahout