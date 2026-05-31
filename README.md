# Platform Workloads 🚀

A collection of workloads to run across different isolation platforms (linux containers, gVisor and firecracker microVMs).

## Workload Categories

- **[Microbenchmarks 🔬](#microbenchmarks)** - Low-level system performance microbenchmarks
- **[FaaS Workloads ⚡](#faas-workloads)** - Function-as-a-Service workloads
- **[Cloud Workloads ☁️](#cloud-workloads)** - Full-scale application workloads (Hadoop, Spark, Cassandra, NGINX, etc.)

---

## Microbenchmarks

### Quick Start

Build and run individual microbenchmarks for linux containers and gVisor:

```bash
cd microbenchmarks/<benchmark_name>
docker build -t <benchmark_name>_micro .
```

### Available Microbenchmarks

#### [CPU](microbenchmarks/cpu/README.md)
CPU-intensive workloads using Sysbench prime number computation.

#### [Stress-ng](microbenchmarks/stress_ng/README.md)
Comprehensive stress testing tool for CPU, memory, I/O, and system components.

#### [Memory](microbenchmarks/memory/README.md)
Memory allocation and access pattern benchmarks with configurable allocation patterns.

#### [File Metadata](microbenchmarks/file_metadata/README.md)
File system metadata operations using FileBench (create, delete, list operations).

### How to Run

Each microbenchmark can be run independently on runc or gVisor(runsc):

```bash
# Example: Run CPU microbenchmark
cd microbenchmarks/cpu
docker run -itd --name="worker" --runtime=runc --cpuset-cpus=0 --memory=512m sysbench_micro
docker exec -itd worker /app/run_sysbench.sh 1 20000 1 300

# Example: Run stress-ng microbenchmark
cd microbenchmarks/stress_ng
docker run -itd --name="stressng_worker" --runtime=runc --cpuset-cpus=0 --memory=512m stressng_micro
docker exec -itd stressng_worker /usr/local/bin/run_stressng.sh --stressor cpu --workers 1 cpu.csv 300 --log

# Example: Run memory microbenchmark
cd microbenchmarks/memory
docker run -itd --name="worker" --runtime=runc --cpuset-cpus=0 --memory=512m mem_micro
docker exec -itd worker /usr/local/bin/memory.sh --log 21 13 3 2 300
```

See individual microbenchmark README files for detailed parameters and usage patterns.
For Firecracker microVMs, you will need to copy appropriate binaries and scripts to the microVM and run them directly inside the microVM environment.

---

## FaaS Workloads

> **Note**: These workloads are adopted from [FunctionBench](https://github.com/ddps-lab/serverless-faas-workbench) and modified to run locally without external dependencies.

### Quick Start

Extract datasets and build containers:

```bash
cd faas
./setup_datasets.sh
./build_docker_containers.sh
```

### Available Workloads

#### [Image Processing](faas/image_processing/)
Image manipulation and computer vision functions.

#### [Model Training](faas/model_training/)
Machine learning model training on text data.

#### [Model Serving](faas/model_serving/)
Pre-trained model inference serving (CNN, RNN, Face Detection).

#### [Video Processing](faas/video_processing/)
Video manipulation and encoding functions.

See individual workload directories for run instructions and parameters.

---

## Cloud Workloads

> **Note**: These workloads are adopted from [CloudSuite](https://www.cloudsuite.ch/) and converted to standalone mode for our experiments.

We provide pre-built Docker images for all cloud workloads (for use with `runc` and `runsc-kvm`). For Firecracker (`fc`), see the [Firecracker Image Setup](#firecracker-image-setup) section below.

### Quick Start

Download pre-built Docker images (`runc` / `runsc-kvm`):

```bash
./cloud-workloads/docker_image_setup.sh
```

### Available Workloads

#### [Data Analytics](cloud-workloads/dataAnalytics/README.md)
Hadoop-based data processing with Mahout machine learning on Wikipedia datasets.

#### [Data Caching](cloud-workloads/dataCaching/README.md)
Memcached-based in-memory caching performance testing.

#### [Data Serving](cloud-workloads/dataServing/README.md)
Cassandra NoSQL database serving with YCSB benchmarking.

#### [Graph Analytics](cloud-workloads/graphAnalytics/README.md)
Spark-based graph processing on Twitter social network data.

#### [In-Memory Analytics](cloud-workloads/inMemoryAnalytics/README.md)
Spark MLlib collaborative filtering on MovieLens datasets.

#### [Media Streaming](cloud-workloads/mediaStreaming/README.md)
NGINX-based video streaming with performance testing.

### How to Run

Each workload can be run independently:

```bash
# Example: Run data analytics workload
cd cloud-workloads/dataAnalytics
docker run -id --rm --name worker --cpuset-cpus="0-3" --memory="24g" mydataanalytics
docker exec worker /root/entrypoint.sh
```

See individual workload README files for specific parameters and instructions.

---

## Datasets

Large datasets for cloud and FaaS workloads are available as GitHub Release assets:

- **[GitHub Releases](https://github.com/Anjali05/platform-workloads/releases)** — pre-packaged datasets for each workload (wiki data, Twitter graph, MovieLens, video files, FaaS datasets, etc.)

Alternatively, datasets can be obtained directly from the sources:

- **Cloud workloads**: [CloudSuite](https://www.cloudsuite.ch/) / [parsa-epfl/cloudsuite](https://github.com/parsa-epfl/cloudsuite)
- **FaaS workloads**: [FunctionBench](https://github.com/ddps-lab/serverless-faas-workbench)

---

## Firecracker Image Setup

Firecracker (fc) experiments require a pre-built ext4 root filesystem for each workload. The [firecracker-setup](https://github.com/Anjali05/firecracker-setup) repository contains scripts for booting Firecracker VMs, resizing images, and using chroot to populate images without booting a VM. Follow the common steps below, then refer to each workload's README for the workload-specific installation steps.

### 1. Get a Base Image

Download a base Ubuntu root filesystem and kernel following the [Firecracker getting-started guide](https://github.com/firecracker-microvm/firecracker/blob/main/docs/getting-started.md).

### 2. Resize the Image

Each workload specifies its required image size. See [firecracker-setup](https://github.com/Anjali05/firecracker-setup) for resize scripts.


### 3. Boot and SSH In

Boot the VM using the scripts in [firecracker-setup](https://github.com/Anjali05/firecracker-setup), or use chroot to populate the image directly without booting. 

### 4. Install Workload Software

- **Cloud workloads**: Follow the **Building the Firecracker Image** section in each workload's README. The [`cloud-workloads/commons/`](cloud-workloads/commons/) directory contains Dockerfiles and install scripts that mirror what is installed inside each image (Java, Hadoop, Cassandra, Spark, Memcached).
- **Microbenchmarks**: The Dockerfiles and scripts under [`microbenchmarks/`](microbenchmarks/) can be used as a reference to install the required binaries (sysbench, stress-ng, filebench, etc.) inside the microVM.
- **FaaS workloads**: The Dockerfiles and `requirements.txt` files under [`faas/`](faas/) describe the Python dependencies and model files needed to run each function inside the microVM.

---

## Repository Structure

```
platform-workloads/
├── cloud-workloads/                # Cloud application workloads
│   ├── docker_image_setup.sh       # Download and tag pre-built Docker images
│   ├── stress_cloud_subsystems.sh  # Performance stress testing driver
│   ├── trace_cloud_subsystems.sh   # Lock tracing driver (LIMA)
│   ├── workloads.yaml              # Central configuration for all workloads
│   ├── commons/                    # Shared Dockerfiles and install scripts
│   ├── dataAnalytics/              # Hadoop + Mahout workload
│   ├── dataCaching/                # Memcached workload
│   ├── dataServing/                # Cassandra + YCSB workload
│   ├── graphAnalytics/             # Spark graph processing workload
│   ├── inMemoryAnalytics/          # Spark MLlib workload
│   └── mediaStreaming/             # NGINX video streaming workload
├── faas/                           # Function-as-a-Service workloads
│   ├── build_docker_containers.sh  # Build all FaaS containers
│   ├── setup_datasets.sh           # Extract compressed datasets
│   ├── image_processing/           # Image manipulation functions
│   ├── model_training/             # ML model training functions
│   ├── model_serving/              # ML model inference functions
│   └── video_processing/           # Video processing functions
└── microbenchmarks/                # System performance microbenchmarks
    ├── cpu/                        # CPU Sysbench benchmarks
    ├── stress_ng/                  # Stress-ng comprehensive testing
    ├── memory/                     # Memory allocation benchmarks
    └── file_metadata/              # File system metadata benchmarks
```
