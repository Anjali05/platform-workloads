# File Metadata Microbenchmark

File system metadata operations microbenchmarks using FileBench.

## What it does

File metadata microbenchmarks test file system performance through:
- **File creation**: Creating thousands of files with various sizes
- **File deletion**: Removing files and directories  
- **Directory listing**: Scanning directory contents
- **Metadata operations**: File system metadata intensive workloads

## How to run

### Build the container

```bash
docker build -t metadata .
```

### Individual container execution

```bash
# Run file creation benchmark
docker run -itd --name="worker_createfiles" --runtime=runc --cpuset-cpus=0 --memory=512m metadata

# Execute FileBench test inside container
docker exec -itd worker_createfiles /app/run_filebench.sh /app/createfiles createfiles.log 300

# Copy results
docker exec worker_createfiles cat /app/createfiles.log > createfiles_results.log
```

### Available workload configurations

- **createfiles.f**: Creates 50,000 files with 4KB size
- **deletefiles.f**: Deletes files from the file system
- **listdirs.f**: Lists directory contents repeatedly

### Parameters

- **runtime**: Container runtime (runc, runsc-kvm)
- **container_mem**: Memory limit per container (e.g., 512m)
- **duration**: Test duration in seconds (e.g., 300)

### Available scripts

- `run_filebench.sh <config-file> [output_file] [duration]` - Run FileBench with specific configuration
- `*_post_process.py` - Python scripts for processing test results

## FileBench configurations

The workload uses FileBench configuration files (.f) that define:
- File set parameters (number of files, sizes, directory structure)
- Operation patterns (create, delete, list operations)
- Thread and process configurations
- Test duration and workload characteristics