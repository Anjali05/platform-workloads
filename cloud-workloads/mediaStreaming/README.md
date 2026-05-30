
# Media Streaming - NGINX Video Streaming Workload

This workload implements a media streaming service using NGINX as the web server and a custom client for performance testing. It tests video streaming performance under different container runtimes (runc/runsc) and Firecracker microVMs.

**Note:** Large video files are automatically downloaded from CloudSuite during Docker build. The workload uses standalone mode where the same container contains both the NGINX server and the streaming client.

## Video Dataset

The workload uses video files from CloudSuite in multiple resolutions:
- **240p**: 9 videos (~20-30MB each)  
- **360p**: 9 videos (~30-70MB each)
- **480p**: 9 videos (~60-180MB each)
- **720p**: 9 videos (~80-370MB each)

**Total dataset size**: ~3-4GB (downloaded automatically during build)

## For Docker (runc/runsc)

Use the provided [Dockerfile](Dockerfile) to build the standalone media streaming image.

```bash
# Build the image (automatically downloads videos from CloudSuite)
docker build -t mymediastreaming .

# Start container (automatically starts NGINX server)
docker run -id --rm --name worker \
  --cpuset-cpus="0-3" \
  --memory="24g" \
  mymediastreaming
```

### Run Workload

**Main workload (as used in stress testing):**
```bash
docker exec worker /root/docker-entrypoint.sh 127.0.0.1
```

**With custom parameters:**
```bash
docker exec worker /root/docker-entrypoint.sh <server_ip> [num_clients] [num_sessions] [rate] [mode]
```

## For Firecracker (fc)

### Building the Firecracker Image

Resize the base image to **16GB**, then boot the VM and run:

```bash
# Install nginx, openssl, and build tools
bash fc/setup.sh
```

Copy the runtime files into the VM:

```bash
cp fc/entrypoint.sh /etc/server_entrypoint.sh
chmod +x /etc/server_entrypoint.sh
```

Copy the video dataset and client scripts out of the CloudSuite media-streaming containers and place the video files at `/videos/` and the client entrypoint at `/root/docker-entrypoint.sh`.

**Note:** IPv6 must be enabled on the host and microVM.

### 1. Network Requirements

**IPv6 must be enabled** on the host and microVM (requirement).

### 2. File Setup

Copy the Firecracker entrypoint:
```bash
cp fc/entrypoint.sh /etc/server_entrypoint.sh
```

### 3. Start NGINX Server

```bash
/etc/server_entrypoint.sh
```

**Wait for server startup**, then verify port 80 is available:
```bash
ss -ltnp | egrep ':(80|443)\s' || echo "Ports available"
```

### 4. Run Workload

```bash
/root/docker-entrypoint.sh 127.0.0.1
```

**Stop NGINX if needed:**
```bash
nginx -s stop
```

## Client Parameters

| Parameter | Description | Default | Example |
|-----------|-------------|---------|---------|
| `server_ip` | NGINX server IP address | Required | `127.0.0.1` |
| `num_clients` | Number of httperf clients | `4` | `8` |
| `num_sessions` | Total streaming sessions | `100` | `200` |
| `rate` | Sessions per second | `10` | `20` |
| `mode` | Communication mode | `TLS` | `PT` (plain text) |

## Example Commands

**Standard workload:**
```bash
/root/docker-entrypoint.sh 127.0.0.1
```

**High load test:**
```bash
/root/docker-entrypoint.sh 127.0.0.1 8 200 20 TLS
```

**Plain text test:**
```bash
/root/docker-entrypoint.sh 127.0.0.1 4 100 10 PT
```

## Performance Notes

- NGINX configured with 2000 worker connections
- Supports both HTTP and HTTPS/TLS streaming
- Videos served from `/videos` directory in container
- Client uses httperf-based performance measurement
- Self-signed SSL certificates for HTTPS testing

## Troubleshooting

**Check server status:**
```bash
ss -ltnp | egrep ':(80|443)\s'
```

**Restart NGINX:**
```bash
nginx -s stop
/etc/server_entrypoint.sh
```

**Check video files:**
```bash
ls -la /videos/  # Should contain MP4 files in resolution subdirectories
```

## Files

- **[Dockerfile](Dockerfile)** - Standalone container with NGINX and client tools
- **[server/](server/)** - NGINX server configuration and scripts
- **[client/](client/)** - HTTP performance testing client (videoperf)
- **[fc/](fc/)** - Firecracker-specific setup scripts
- **[videos/](videos/)** - Video content (downloaded from CloudSuite during build)
- **[dataset/](dataset/)** - Video download and generation scripts