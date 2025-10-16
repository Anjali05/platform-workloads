#!/bin/bash

# Default values if no arguments provided
THREADS=4
MEMORY_MB=10240  # 10GB default
MIN_OBJ_SIZE=550
PORT=11211

# Parse command-line arguments
while getopts "t:m:n:p:" opt; do
  case $opt in
    t) THREADS="$OPTARG" ;;
    m) MEMORY_MB="$OPTARG" ;;
    n) MIN_OBJ_SIZE="$OPTARG" ;;
    p) PORT="$OPTARG" ;;
    *) echo "Usage: $0 [-t threads] [-m memory_mb] [-n min_obj_size] [-p port]"
       exit 1
  esac
done

echo "Starting Memcached with:"
echo "Threads: $THREADS"
echo "Memory: $MEMORY_MB MB"
echo "Min Object Size: $MIN_OBJ_SIZE bytes"
echo "Port: $PORT"

# Start Memcached with configured parameters
memcached \
  -u root 
  -t $THREADS \
  -m $MEMORY_MB \
  -n $MIN_OBJ_SIZE \
  -l 127.0.0.1 \
  -p $PORT \
  -d