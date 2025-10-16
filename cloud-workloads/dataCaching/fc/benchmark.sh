#!/bin/bash

# Default parameters
MODE="TH"
SCALE=30
WORKERS=4
SERVER_MEMORY=10240
INTERVAL=1
GET_RATIO=0.8
CONNECTION=200
RPS=10000
NEGATIVE_EXPONENTIAL=false

# Parse arguments
while [[ $# -gt 0 ]]; do
  case "$1" in
    --m=*) MODE="${1#*=}" ;;
    --S=*) SCALE="${1#*=}" ;;
    --w=*) WORKERS="${1#*=}" ;;
    --D=*) SERVER_MEMORY="${1#*=}" ;;
    --T=*) INTERVAL="${1#*=}" ;;
    --g=*) GET_RATIO="${1#*=}" ;;
    --c=*) CONNECTION="${1#*=}" ;;
    --r=*) RPS="${1#*=}" ;;
    --ne) NEGATIVE_EXPONENTIAL=true ;;
  esac
  shift
done

# Create server config
echo "127.0.0.1,11211" > /root/memcached_benchmark/docker_servers/docker_servers.txt

# Run benchmark
cd /root/memcached-loadtester-4.0/memcached_client

case $MODE in
  'S&W')
    echo "Scale and warmup"
    ./loader -a ../twitter_dataset/twitter_dataset_unscaled \
             -o ../twitter_dataset/twitter_dataset_${SCALE}x \
             -s /root/memcached_benchmark/docker_servers/docker_servers.txt \
             -w $WORKERS -S $SCALE -D $SERVER_MEMORY -j -T $INTERVAL
    ;;
  'W')
    echo "Warmup"
    ./loader -a ../twitter_dataset/twitter_dataset_${SCALE}x \
             -s /root/memcached_benchmark/docker_servers/docker_servers.txt \
             -w $WORKERS -S 1 -D $SERVER_MEMORY -j -T $INTERVAL
    ;;
  'TH')
    echo "Throughput test"
    ./loader -a ../twitter_dataset/twitter_dataset_${SCALE}x \
             -s /root/memcached_benchmark/docker_servers/docker_servers.txt \
             -g $GET_RATIO -w $WORKERS -c $CONNECTION -T $INTERVAL
    ;;
  'RPS')
    echo "RPS test"
    OPTIONS=""
    [ "$NEGATIVE_EXPONENTIAL" = true ] && OPTIONS="-e"
    ./loader -a ../twitter_dataset/twitter_dataset_${SCALE}x \
             -s /root/memcached_benchmark/docker_servers/docker_servers.txt \
             -g $GET_RATIO -w $WORKERS -c $CONNECTION -T $INTERVAL $OPTIONS -r $RPS
    ;;
  *)
    echo "Unknown mode: $MODE"
    exit 1
    ;;
esac