
# Data Serving - Cassandra Database Workload

This workload tests Cassandra database performance for data serving scenarios using both container runtimes (runc/runsc) and Firecracker microVMs.

**Note:** This workload uses standalone mode where the same container image contains both the Cassandra server and client load testing tools.

## For Docker (runc/runsc)

Use the provided [Dockerfile](Dockerfile) to build the standalone data serving image.

```bash
# Build the image
docker build -t mydataserving .

# Start container (this automatically starts Cassandra server)
docker run -id --rm --name worker \
  --cpuset-cpus="0-3" \
  --memory="24g" \
  mydataserving
```

**Wait 60 seconds for Cassandra server startup**

### Run Workload

**Load test (runs for 15 minutes):**
```bash
docker exec worker ./load.sh 127.0.0.1 10000000 5000 4 4500000
```

**With warmup (if needed):**
```bash
# First run warmup
docker exec worker ./load.sh 127.0.0.1 10000000 5000 4 4500000

# Then run actual workload  
docker exec worker ./load.sh 127.0.0.1 10000000 5000 4 4500000
```

## For Firecracker (fc)

Copy [fc/hosts](fc/hosts) to `/etc/hosts` in the microVM.

### 1. Environment Setup

Set required environment variables:
```bash
export CASSANDRA_HOME=/opt/cassandra
export CASSANDRA_CONFIG=/etc/cassandra
export PATH="$CASSANDRA_HOME/bin:$PATH"
```

### 2. Network Configuration

Update hostname resolution:
```bash
# Comment out default localhost entry
sed -i "s/^127\.0\.1\.1.*/# &/" /etc/hosts

# Add microVM hostname resolution
echo "169.254.0.1 $(hostname)" >> /etc/hosts
```

### 3. Start Cassandra Server

```bash
/root/start_server.sh
```

**Wait 60 seconds for server startup**

### 4. Run Workload

**Load test:**
```bash
./load.sh 127.0.0.1 10000000 5000 4 4500000
```

**With warmup (if needed):**
```bash
# First run warmup
./load.sh 127.0.0.1 10000000 5000 4 4500000

# Then run actual workload
./load.sh 127.0.0.1 10000000 5000 4 4500000
```

**Cleanup logs:**
```bash
/root/cleanup.sh
```

## Load Test Parameters

| Parameter | Description | Example |
|-----------|-------------|---------|
| Server IP | Cassandra server address | `127.0.0.1` |
| Record Count | Number of records to insert/query | `10000000` (10M) |
| Target Load | Operations per second | `5000` |
| Threads | Number of worker threads | `4` |
| Operation Count | Total operations to perform | `4500000` (5000 * 900s) |

## Command Reference

Based on the stress testing script, the workload runs for 15 minutes (900 seconds) at 5000 ops/sec, totaling 4.5M operations.

**Standard load test:**
```bash
./load.sh 127.0.0.1 10000000 5000 4 4500000
```

## Files

- **[Dockerfile](Dockerfile)** - Standalone container with server and client
- **[server/](server/)** - Server-specific configurations
- **[client/](client/)** - Client load testing tools
- **[fc/](fc/)** - Firecracker-specific setup scripts
- **[fc/hosts](fc/hosts)** - Host file for microVM networking

