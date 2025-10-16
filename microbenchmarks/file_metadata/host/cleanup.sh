#!/bin/bash

BASE_DIR="/root/filebench_test"
TOTAL_TRASHERS=$1

# remove the worker directory
if [ -d "$BASE_DIR/worker" ]; then
  rm -rf "$BASE_DIR/worker"
fi

# remove the filebench file for worker
rm worker.f

# remove the trasher directories
for i in $(seq 1 $TOTAL_TRASHERS)
do
  if [ -d "$BASE_DIR/trasher_$i" ]; then
    rm -rf "$BASE_DIR/trasher_$i"
  fi

    # remove the filebench file for trasher
    rm "trasher_$i.f"
done

