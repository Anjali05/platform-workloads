# CPU Microbenchmark

CPU-intensive workloads for performance evaluation and stress testing.

## What it does

CPU microbenchmarks test processor performance using:
- **Sysbench CPU**: Prime number computation benchmark
- **Stress-ng**: Comprehensive CPU stress testing

## How to run

### Build the container

```bash
# Build sysbench container
docker build -t sysbench_micro .

# Build stress-ng container  
docker build -f Dockerfile_stressng -t stressng_micro .
```

### Individual container execution

```bash
# Run sysbench CPU test with prime number calculation
docker run -itd --name="worker" --runtime=runc --cpuset-cpus=0 --memory=512m sysbench_micro

# Execute the benchmark inside the container  
docker exec -itd worker /app/run_sysbench.sh 1 20000 1 300

# Copy results
docker exec worker cat /app/cpu.log > cpu_results.log
```

### Run Stress-ng tests

```bash
# Run stress-ng CPU test
docker run -itd --name="stressng_worker" --runtime=runc --cpuset-cpus=0 --memory=512m stressng_micro

# Execute stress-ng inside the container
docker exec -itd stressng_worker /usr/local/bin/run_stressng.sh --stressor cpu --workers 1 cpu_stress.csv 300 --log

# Copy results
docker exec stressng_worker cat /app/cpu_stress.csv > stressng_results.csv
```

### Parameters

**Sysbench parameters:**
- **threads**: Number of CPU threads (e.g., 1)
- **primes**: Maximum prime number for calculation (e.g., 20000)
- **duration**: Test duration in seconds (e.g., 300)

**Stress-ng parameters:**
- **stressor**: Type of stress test (cpu, fork, etc.)
- **workers**: Number of worker processes (e.g., 1)
- **duration**: Test duration in seconds (e.g., 300)
- **output_file**: CSV file for logging results

**Common parameters:**
- **runtime**: Container runtime (runc, runsc-kvm)  
- **container_mem**: Memory limit per container (e.g., 512m)

### Available scripts

- `run_sysbench.sh <threads> <primes> [output_file] <duration>` - Run sysbench CPU tests
- `run_stressng.sh --stressor <name> --workers <N> [output_csv] <duration> [--log]` - Run stress-ng tests