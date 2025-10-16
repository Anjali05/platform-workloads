#!/bin/bash

ARGS=()
MODE="TH"
SCALE=30
WORKERS=4
SERVER_MEMORY=4096
INTERVAL=1
GET_RATIO=0.8
CONNECTION=200
RPS=10000
NEGATIVE_EXPONENTIAL=false

# Parse arguments
while (( ${#@} )); do
  case ${1} in
    --m=*)       MODE=${1#*=} ;;
    --S=*)       SCALE=${1#*=} ;;
    --w=*)       WORKERS=${1#*=} ;;
    --D=*)       SERVER_MEMORY=${1#*=} ;;
    --T=*)       INTERVAL=${1#*=} ;;
    --g=*)       GET_RATIO=${1#*=} ;;
    --c=*)       CONNECTION=${1#*=} ;;
    --r=*)       RPS=${1#*=} ;;
    --ne)        NEGATIVE_EXPONENTIAL=true ;;       
    *)           ARGS+=(${1}) ;;
  esac
  shift
done

# Create server config file pointing to localhost
# Handle different modes
case $MODE in
    'S&W')
        echo "scale and warmup"
        /usr/src/memcached/memcached_client/loader \
            -a /usr/src/memcached/twitter_dataset/twitter_dataset_unscaled \
            -o /usr/src/memcached/twitter_dataset/twitter_dataset_${SCALE}x \
            -s /usr/src/memcached/memcached_client/docker_servers/docker_servers.txt \
            -w ${WORKERS} -S ${SCALE} -D ${SERVER_MEMORY} -j -T ${INTERVAL}
        ;;
    'W')
        echo "warmup"
        /usr/src/memcached/memcached_client/loader \
            -a /usr/src/memcached/twitter_dataset/twitter_dataset_${SCALE}x \
            -s /usr/src/memcached/memcached_client/docker_servers/docker_servers.txt \
            -w ${WORKERS} -S 1 -D ${SERVER_MEMORY} -j -T ${INTERVAL}
        ;;
    'TH')
        echo "max throughput"
        /usr/src/memcached/memcached_client/loader \
            -a /usr/src/memcached/twitter_dataset/twitter_dataset_${SCALE}x \
            -s /usr/src/memcached/memcached_client/docker_servers/docker_servers.txt \
            -g ${GET_RATIO} -w ${WORKERS} -c ${CONNECTION} -T ${INTERVAL}
        ;;
    'RPS')
        echo "RPS"
        if [ "$NEGATIVE_EXPONENTIAL" = true ]; then
            ADDITIONAL_OPTION="-e"
        fi
        /usr/src/memcached/memcached_client/loader \
            -a /usr/src/memcached/twitter_dataset/twitter_dataset_${SCALE}x \
            -s /usr/src/memcached/memcached_client/docker_servers/docker_servers.txt \
            -g ${GET_RATIO} -w ${WORKERS} -c ${CONNECTION} -T ${INTERVAL} $ADDITIONAL_OPTION -r ${RPS}
        ;;
    *)
        echo "Unknown mode: $MODE"
        exit 1
        ;;
esac