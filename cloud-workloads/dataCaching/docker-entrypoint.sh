#!/bin/bash

# Start memcached server with configured parameters
if [ "$1" = "server" ]; then
    echo "Starting memcached server with threads: $MEMCACHED_THREADS, memory: $MEMCACHED_MEMORY MB"
    exec memcached -t $MEMCACHED_THREADS -m $MEMCACHED_MEMORY -n $MEMCACHED_MIN_OBJ_SIZE -l 127.0.0.1 -p 11211
else
    exec "$@"
fi