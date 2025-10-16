FROM cloudsuite/memcached:1.6.15

# Ensure we're running as root for package installation
USER root

# Create memcache user if not exists
RUN if ! id memcache >/dev/null 2>&1; then \
    groupadd -r memcache && \
    useradd -r -g memcache memcache ; \
    fi


# Install client dependencies
RUN apt-get update && \
    DEBIAN_FRONTEND=noninteractive apt-get install -y \
    curl gcc libc6-dev make libevent-dev vim python3 python3-pip \
    && rm -rf /var/lib/apt/lists/*

# Download and build client
RUN curl -k -L --remote-name http://github.com/parsa-epfl/memcached-loadtester/archive/refs/tags/v4.0.tar.gz \
    && mkdir -p /usr/src/memcached \
    && tar xvf v4.0.tar.gz -C /usr/src/memcached --strip-components=1 \
    && rm v4.0.tar.gz \
    && cd /usr/src/memcached/memcached_client \
    && make -j $(nproc) \
    && chown -R memcache:memcache /usr/src/memcached

# Create directories
RUN mkdir -p /usr/src/memcached/memcached_client/docker_servers

# Copy entrypoint and benchmark script
COPY docker-entrypoint.sh /entrypoint.sh
COPY benchmark.sh /benchmark.sh
COPY warmup_run.sh /warmup_run.sh
RUN chmod +x /entrypoint.sh /benchmark.sh /warmup_run.sh

# Default server arguments (can be overridden)
ENV MEMCACHED_THREADS=2
ENV MEMCACHED_MEMORY=2048
ENV MEMCACHED_MIN_OBJ_SIZE=550

USER memcache

ENTRYPOINT ["/entrypoint.sh"]
CMD ["server"]