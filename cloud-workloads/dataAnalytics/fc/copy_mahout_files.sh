#!/usr/bin/env bash
set -e

MAHOUT_VERSION=14.1
MAHOUT_HOME=/mnt/opt/mahout-${MAHOUT_VERSION}

cp ../files/benchmark.sh /mnt/root/
cp ../files/docker-entrypoint.py /mnt/root/
cp ../files/mahout-examples-0.13.0-job.jar "${MAHOUT_HOME}/"
cp -r ../files/categories /mnt/user/
cp -r ../data/* /mnt/data/

chmod +x /mnt/root/benchmark.sh /mnt/root/docker-entrypoint.py
#ln -sf /mnt/root/benchmark.sh /mnt/bin/benchmark