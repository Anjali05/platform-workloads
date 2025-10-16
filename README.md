# Platform Workloads

A collection of workloads for performance evaluation across different container runtimes and microVMs.

## Workload Categories

- **[Cloud Workloads](#cloud-workloads)** - Full-scale application workloads (Hadoop, Spark, Cassandra, NGINX, etc.)
- **[FaaS Workloads](#faas-workloads)** - Function-as-a-Service workloads

---

## Cloud Workloads

> **Note**: These workloads are adopted from [CloudSuite](https://www.cloudsuite.ch/) and converted to standalone mode for our experiments.

### Quick Start

Download pre-built Docker images:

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

### How to Run Individual Workloads

Each workload can be run independently:

```bash
# Example: Run data analytics workload
cd cloud-workloads/dataAnalytics
docker run -id --rm --name worker --cpuset-cpus="0-3" --memory="24g" mydataanalytics
docker exec worker /root/entrypoint.sh
```

See individual workload README files for specific parameters and instructions.

---

## FaaS Workloads

> **Note**: These workloads are adopted from [FunctionBench](https://github.com/ddps-lab/serverless-faas-workbench) and modified to run locally without external dependencies.

Function-as-a-Service workloads for serverless computing evaluation.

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

### How to Run Individual Workloads

Each FaaS workload can be run independently:

```bash
# Example: Run image processing workload
cd faas/image_processing
./run.sh
```

See individual workload directories for specific instructions.

---

## Repository Structure

```
platform-workloads/
├── cloud-workloads/           # Cloud application workloads
│   ├── docker_image_setup.sh  # Download pre-built images
│   ├── dataAnalytics/          # Hadoop + Mahout workload
│   ├── dataCaching/            # Memcached workload  
│   ├── dataServing/            # Cassandra + YCSB workload
│   ├── graphAnalytics/         # Spark graph processing workload
│   ├── inMemoryAnalytics/      # Spark MLlib workload
│   └── mediaStreaming/         # NGINX video streaming workload
└── faas/                      # Function-as-a-Service workloads
    ├── build_docker_containers.sh  # Build all FaaS containers
    ├── setup_datasets.sh       # Extract compressed datasets
    ├── image_processing/       # Image manipulation functions
    ├── model_training/         # ML model training functions
    ├── model_serving/          # ML model inference functions
    └── video_processing/       # Video processing functions
```

## Getting Started

1. Clone the repository
2. Choose your workload category:
   - For cloud workloads: `cd cloud-workloads`
   - For FaaS workloads: `cd faas`
3. Setup datasets:
   - Cloud workloads: `./docker_image_setup.sh`
   - FaaS workloads: `./setup_datasets.sh`
4. Build containers (FaaS only): `./build_docker_containers.sh`
5. Run individual workloads as described in their respective README files

Each workload has its own detailed README with setup instructions, parameters, and usage examples:

### 📊 [Data Analytics](cloud-workloads/dataAnalytics/README.md)
> 🐘 Hadoop-based data processing with Mahout machine learning on Wikipedia datasets.
- **Framework**: Hadoop 3.3.4, Mahout 0.13.0
- **Dataset**: 📰 Wikipedia text processing
- **Use Case**: Large-scale data processing and classification

### ⚡ [Data Caching](cloud-workloads/dataCaching/README.md) 
> 💾 Memcached-based in-memory caching performance testing.
- **Framework**: Memcached 1.6.15
- **Benchmark**: mcperf load testing
- **Use Case**: High-performance caching systems

### �️ [Data Serving](cloud-workloads/dataServing/README.md)
> 🔍 Cassandra NoSQL database serving with YCSB benchmarking.
- **Framework**: Cassandra 4.1.0
- **Benchmark**: YCSB (Yahoo! Cloud Serving Benchmark)
- **Use Case**: Distributed database performance

### 📈 [Graph Analytics](cloud-workloads/graphAnalytics/README.md)
> 🕸️ Spark-based graph processing on Twitter social network data.
- **Framework**: Apache Spark 3.3.2
- **Dataset**: 🐦 Twitter social graph (1.3GB edges)
- **Use Case**: Large-scale graph computation

### 🧠 [In-Memory Analytics](cloud-workloads/inMemoryAnalytics/README.md)
> 🎯 Spark MLlib collaborative filtering on MovieLens datasets.
- **Framework**: Apache Spark 3.3.2 with MLlib
- **Dataset**: 🍿 MovieLens movie rating data
- **Use Case**: Machine learning and recommendation systems

### 🎬 [Media Streaming](cloud-workloads/mediaStreaming/README.md)
> 📺 NGINX-based video streaming with performance testing.
- **Framework**: NGINX with HTTPS/TLS support
- **Dataset**: 🎥 Multi-resolution video content (240p-720p)
- **Use Case**: Video streaming and HTTP performance

### 🏗️ Platform Support

All cloud workloads support multiple deployment platforms:

#### 🐳 **Docker Containers**
- **runc**: Standard container runtime
- **runsc-kvm**: gVisor with KVM for enhanced isolation

#### 🔥 **Firecracker microVMs**
- Lightweight virtualization with minimal overhead
- IPv6 networking requirements
- Custom entrypoint scripts for each workload

### 📂 Cloud Workloads Structure

```
cloud-workloads/
├── 🚀 docker_image_setup.sh          # Download pre-built images
├── 🧪 stress_cloud_subsystems.sh     # Automated stress testing
├── 📊 trace_cloud_subsystems.sh      # Performance tracing
├── ⚙️ workloads.yaml                 # Workload configurations
├── 🧩 commons/                       # Shared base images and components
├── 📊 dataAnalytics/                 # Hadoop + Mahout workload
├── ⚡ dataCaching/                   # Memcached workload  
├── 🗄️ dataServing/                   # Cassandra + YCSB workload
├── 📈 graphAnalytics/                # Spark graph processing workload
├── 🧠 inMemoryAnalytics/             # Spark MLlib workload
└── 🎬 mediaStreaming/                # NGINX video streaming workload
```

### 🎯 Usage

#### 🎮 Individual Workload Execution

Each workload can be run independently. See the respective README files for detailed instructions:

```bash
# Example: Run data analytics workload
cd cloud-workloads/dataAnalytics
docker run -id --rm --name worker --cpuset-cpus="0-3" --memory="24g" mydataanalytics
docker exec worker /root/entrypoint.sh
```

#### 🧪 Stress Testing All Cloud Workloads

Execute the comprehensive testing script:

```bash
cd cloud-workloads
./stress_cloud_subsystems.sh
```

This script automatically:
- Starts containers with proper resource allocation
- Executes workload-specific benchmarks
- Collects performance metrics
- Supports both Docker and Firecracker platforms

---

## FaaS Workloads

Function-as-a-Service workloads designed for serverless computing evaluation and performance testing.

> **Note**: These workloads are adopted from [FunctionBench](https://github.com/ddps-lab/serverless-faas-workbench) and modified to run locally without downloading dependencies from external servers. This ensures reproducible benchmarking in isolated environments while maintaining the original serverless function characteristics.

### 🚀 Quick Start

#### Dataset Setup

Extract compressed dataset files and optionally download additional data:

```bash
# Extract compressed datasets included in repository
cd faas
./setup_datasets.sh

# Optional: Download additional datasets from GitHub Releases
curl -L -o dataset.zip https://github.com/Anjali05/platform-workloads/releases/download/faas-v1.0.0/dataset.zip
```

**Note**: Large files are compressed as .zip files in the repository. The setup script extracts them automatically.

#### Build Containers

Build all FaaS workload containers:

```bash
# Build all FaaS containers
./build_docker_containers.sh
```

#### Setup

```bash
# Setup host environment
./host_setup.sh
```
#### 🏗️ Setup

```bash
# Setup host environment
./host_setup.sh

# Build all FaaS containers
./build_docker_containers.sh
```

### 🔧 Available FaaS Workloads

#### 🖼️ [Image Processing](faas/image_processing/)
> 📸 Image manipulation and computer vision functions
- **Function**: Image filtering, transformations, and analysis
- **Use Case**: Serverless image processing pipelines
- **Dataset**: Sample images for processing

#### 🤖 [Model Training](faas/model_training/)
> 🧠 Machine learning model training on text data
- **Function**: Logistic regression training on review data
- **Dataset**: Amazon Fine Food Reviews (50MB, 100MB datasets)
- **Use Case**: Serverless ML training workflows

#### [Model Serving](faas/model_serving/)
> Pre-trained model inference serving
- **Models**: CNN (image classification), RNN (sequence processing), Face Detection
- **Function**: Real-time model inference
- **Use Case**: Serverless ML inference APIs
- **Containers**: `cnn`, `rnn`, `face_detection`

#### 🎬 [Video Processing](faas/video_processing/)
> 🎥 Video manipulation and encoding functions
- **Function**: Video format conversion, compression, analysis
- **Dataset**: Sample video files for processing
- **Use Case**: Serverless media processing pipelines

### 🏗️ Platform Support

FaaS workloads support:
- **🐳 Docker Containers** (runc/runsc-kvm)
- **🔥 Firecracker microVMs**
- **📊 Performance benchmarking** with stress testing scripts

### 🎯 Usage

#### Run All Functions
```bash
cd faas/image_processing
./run.sh
```

#### Run All FaaS Workloads
```bash
cd faas
./run_funcbench.sh
```

---

## 📁 Repository Structure

```
platform-workloads/
├── 📖 README.md                           # This file
├── cloud-workloads/                   # Cloud application workloads
│   ├── docker_image_setup.sh          # Download pre-built images
│   ├── stress_cloud_subsystems.sh     # Automated testing
│   ├── workloads.yaml                 # Workload configurations
│   ├── 🧩 commons/                       # Shared base images and components
│   ├── 📊 dataAnalytics/                 # Hadoop + Mahout workload
│   ├── ⚡ dataCaching/                   # Memcached workload  
│   ├── 🗄️ dataServing/                   # Cassandra + YCSB workload
│   ├── 📈 graphAnalytics/                # Spark graph processing workload
│   ├── 🧠 inMemoryAnalytics/             # Spark MLlib workload
│   └── 🎬 mediaStreaming/                # NGINX video streaming workload
├── faas/                              # Function-as-a-Service workloads
│   ├── build_docker_containers.sh      # Build all FaaS containers
│   ├── workloads.yaml                  # FaaS workload configurations
│   ├── image_processing/               # Image manipulation functions
│   ├── model_training/                 # ML model training functions
│   ├── model_serving/                  # ML model inference functions
│   │   ├── cnn/                        # CNN image classification
│   │   ├── rnn/                        # RNN sequence processing
│   │   └── face_detection/             # Face detection inference
│   ├── video_processing/               # Video processing functions
│   └── dataset/                        # Shared datasets (from GitHub Releases)
└── 🔬 microbenchmarks/                   # System microbenchmarks (coming soon)
```

## ⚙️ Requirements

- **🐳 Docker**: Container runtime with runc/runsc support
- **🔥 Firecracker** (optional): For microVM deployment
- **🌐 IPv6**: Required for Firecracker networking
- **💻 Resources**: Minimum 4 CPU cores, 24GB RAM recommended

## 🚀 Getting Started

1. **📥 Clone the repository**
2. **📁 Choose your workload category**:
   - For cloud workloads: `cd cloud-workloads`
   - For FaaS workloads: `cd faas`
   - For microbenchmarks: `cd microbenchmarks` *(🔜 coming soon)*
3. **Setup datasets**:
   - Cloud workloads: `./docker_image_setup.sh`
   - FaaS workloads: `./setup_datasets.sh` (extracts compressed files from repository)
4. **Build containers**:
   - Cloud workloads: Pre-built images (downloaded in step 3)
   - FaaS workloads: `./build_docker_containers.sh`
5. **Run tests**:
   - Cloud workloads: `./stress_cloud_subsystems.sh`
   - FaaS workloads: `./run_funcbench.sh`
5. **🔍 Explore individual workloads**: Check each workload's README for details

For detailed workload-specific instructions, parameters, and troubleshooting, refer to the individual README files in each workload directory.

---

