# Stress-ng Microbenchmark

Comprehensive stress testing tool for various system components and kernel interfaces.

## What it does

Stress-ng is a comprehensive stress testing tool that can stress test various system components:
- **CPU stress**: Prime number computation, mathematical operations
- **Memory stress**: Memory allocation and access patterns
- **I/O stress**: File system and disk operations
- **Process stress**: Fork, exec, and process management
- **Network stress**: Socket and network interface testing
- **System call stress**: Kernel interface testing

## How to run

### Build the container

```bash
docker build -f Dockerfile_stressng -t stressng_micro .
```

### Individual container execution

```bash
# Run stress-ng CPU test
docker run -itd --name="stressng_worker" --runtime=runc --cpuset-cpus=0 --memory=512m stressng_micro

# Execute stress-ng inside the container
docker exec -itd stressng_worker /usr/local/bin/run_stressng.sh --stressor cpu --workers 1 cpu_stress.csv 300 --log

# Copy results
docker exec stressng_worker cat /app/cpu_stress.csv > stressng_results.csv
```

### Common stress test examples

```bash
# CPU stress test
docker exec -itd worker /usr/local/bin/run_stressng.sh --stressor cpu --workers 4 cpu.csv 300 --log

# Memory stress test  
docker exec -itd worker /usr/local/bin/run_stressng.sh --stressor vm --workers 2 memory.csv 300 --log

# Fork stress test
docker exec -itd worker /usr/local/bin/run_fork.sh 300
```

### Parameters

- **stressor**: Type of stress test (cpu, vm, fork, etc.)
- **workers**: Number of worker processes (e.g., 1, 4)
- **duration**: Test duration in seconds (e.g., 300)
- **output_file**: CSV file for logging results
- **runtime**: Container runtime (runc, runsc-kvm)
- **container_mem**: Memory limit per container (e.g., 512m)

### Available scripts

- `run_stressng.sh --stressor <name> --workers <N> [output_csv] <duration> [--log]` - Run stress-ng tests
- `run_fork.sh <duration>` - Specialized fork stress test

### Available stressors

Common stress-ng stressors include:
- **cpu**: CPU computation stress
- **vm**: Virtual memory stress
- **fork**: Process fork stress
- **io**: I/O stress testing
- **hdd**: Hard disk drive stress
- **sock**: Socket stress testing
- **pipe**: Pipe stress testing