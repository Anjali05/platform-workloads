# Data Caching - Memcached Workload

This workload tests memcached performance for data caching scenarios using both container runtimes (runc/runsc) and Firecracker microVMs.

## For Docker (runc/runsc)

### 1. Setup and Start Server

Create configuration and start the memcached server:

```bash
# Create configuration directory
mkdir -p ~/memcached_config
echo "127.0.0.1,11211" > ~/memcached_config/docker_servers.txt

# Start memcached server
docker run -d --name memcache-server \
  --net host \
  -v ~/memcached_config:/usr/src/memcached/memcached_client/docker_servers \
  -e MEMCACHED_THREADS=4 \
  -e MEMCACHED_MEMORY=10240 \
  data-caching
```

### 2. Prepare Dataset

Scale dataset and warm up server:
```bash
docker exec memcache-server /benchmark.sh --m="S&W" --S=28 --D=10240 --w=8 --T=1
```

Or warm up with existing scaled dataset:
```bash
docker exec memcache-server /benchmark.sh --m=W --S=28 --D=10240 --w=4 --T=1
```

### 3. Run Benchmarks

**Throughput test:**
```bash
docker exec memcache-server /benchmark.sh --m="TH" --S=28 --g=0.8 --c=200 --w=8 --T=1
```

**Latency test (use 90% of max throughput from above):**
```bash
docker exec memcache-server /benchmark.sh --m="RPS" --S=28 --g=0.8 --c=200 --w=8 --T=1 --r=9000
```

**RPS test with timeout:**
```bash
docker exec memcache-server timeout 20 /benchmark.sh --m="RPS" --S=28 --g=0.8 --c=200 --w=8 --T=1 --r=100000
```

## For Firecracker (fc)

### Building the Firecracker Image

Resize the base image to **16GB**, then boot the VM and follow steps 1–4 below to install the software. Copy the Twitter dataset out of the CloudSuite data-caching client container and place it at `/root/memcached-loadtester-4.0/twitter_dataset/`. Then copy the runtime files:

```bash
cp fc/start_server.sh /root/start_server.sh
cp fc/benchmark.sh /root/benchmark.sh
chmod +x /root/start_server.sh /root/benchmark.sh
```

### 1. Install Dependencies

Inside the Firecracker microVM:

```bash
# Install Memcached from source
wget https://memcached.org/files/memcached-1.6.15.tar.gz
tar -xzf memcached-1.6.15.tar.gz
cd memcached-1.6.15
./configure && make && make install
cd ..
rm -rf memcached-1.6.15*

# Download and build benchmark client
curl -L -O http://github.com/parsa-epfl/memcached-loadtester/archive/refs/tags/v4.0.tar.gz
tar xvf v4.0.tar.gz
cd memcached-loadtester-4.0/memcached_client
make
cd ../..
```

### 2. Start Memcached Server

**Default configuration:**
```bash
./start_server.sh
```

**Custom configuration:**
```bash
./start_server.sh -t 4 -m 10240 -n 500
```

### 3. Optimize Network Settings (Recommended)

```bash
# Increase connection limits
echo 65535 > /proc/sys/net/core/somaxconn
echo "net.ipv4.tcp_max_syn_backlog=65535" >> /etc/sysctl.conf
echo "net.core.netdev_max_backlog=65535" >> /etc/sysctl.conf
sysctl -p
```

### 4. Prepare Dataset

```bash
# Scale and warm up
./benchmark.sh --m="S&W" --S=28 --D=10240 --w=8 --T=1

# Or warm up only (with existing dataset)
./benchmark.sh --m=W --S=28 --D=10240 --w=8 --T=1
```

### 5. Run Benchmarks

**Throughput test:**
```bash
./benchmark.sh --m=TH --S=28 --g=0.8 --c=200 --w=8 --T=1
```

**RPS test:**
```bash
./benchmark.sh --m=RPS --S=28 --g=0.8 --c=200 --w=8 --T=1 --r=100000
```

**Optimized RPS test:**
```bash
timeout 60 ./benchmark.sh \
  --m="RPS" \
  --S=28 \
  --g=0.8 \
  --c=100 \
  --w=5 \
  --T=1 \
  --r=90000 \
  --disable_nagle=1
```

## Benchmark Parameters

| Parameter | Description |
|-----------|-------------|
| `--m` | Mode: S&W (Scale & Warm), W (Warm), TH (Throughput), RPS (Requests Per Second) |
| `--S` | Scaling factor (28 = ~1GB dataset) |
| `--D` | Dataset size in MB |
| `--g` | Get ratio (0.8 = 80% gets, 20% sets) |
| `--c` | Number of connections |
| `--w` | Number of worker threads |
| `--T` | Stats reporting interval |
| `--r` | Target requests per second |
| `--disable_nagle` | Disable Nagle's algorithm for lower latency |

## Monitoring

Check if server is running:
```bash
netstat -tulnp | grep 11212
```
