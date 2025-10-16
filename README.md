# 🚀 Platform Workloads

A collection of workloads for performance evaluation across different container runtimes and microVMs.

## 📁 Workload Categories

- **[☁️ Cloud Workloads](#cloud-workloads)** - Full-scale application workloads (Hadoop, Spark, Cassandra, NGINX, etc.)
- **[⚡ FaaS Workloads](#faas-workloads)** - Function-as-a-Service workloads

---

## ☁️ Cloud Workloads

> **📚 Note**: These workloads are adopted from [CloudSuite](https://www.cloudsuite.ch/) and converted to standalone mode for our experiments.

### 🚀 Quick Start

Download pre-built Docker images:

```bash
./cloud-workloads/docker_image_setup.sh
```

### 🔧 Available Workloads

#### 📊 [Data Analytics](cloud-workloads/dataAnalytics/README.md)
Hadoop-based data processing with Mahout machine learning on Wikipedia datasets.

#### ⚡ [Data Caching](cloud-workloads/dataCaching/README.md) 
Memcached-based in-memory caching performance testing.

#### 🗄️ [Data Serving](cloud-workloads/dataServing/README.md)
Cassandra NoSQL database serving with YCSB benchmarking.

#### 📈 [Graph Analytics](cloud-workloads/graphAnalytics/README.md)
Spark-based graph processing on Twitter social network data.

#### 🧠 [In-Memory Analytics](cloud-workloads/inMemoryAnalytics/README.md)
Spark MLlib collaborative filtering on MovieLens datasets.

#### 🎬 [Media Streaming](cloud-workloads/mediaStreaming/README.md)
NGINX-based video streaming with performance testing.

### 🎯 How to Run Individual Workloads

Each workload can be run independently:

```bash
# Example: Run data analytics workload
cd cloud-workloads/dataAnalytics
docker run -id --rm --name worker --cpuset-cpus="0-3" --memory="24g" mydataanalytics
docker exec worker /root/entrypoint.sh
```

See individual workload README files for specific parameters and instructions.

---

## ⚡ FaaS Workloads

> **📚 Note**: These workloads are adopted from [FunctionBench](https://github.com/ddps-lab/serverless-faas-workbench) and modified to run locally without external dependencies.

Function-as-a-Service workloads for serverless computing evaluation.

### 🚀 Quick Start

Extract datasets and build containers:

```bash
cd faas
./setup_datasets.sh
./build_docker_containers.sh
```

### 🔧 Available Workloads

#### 🖼️ [Image Processing](faas/image_processing/)
Image manipulation and computer vision functions.

#### 🤖 [Model Training](faas/model_training/)
Machine learning model training on text data.

#### 🧠 [Model Serving](faas/model_serving/)
Pre-trained model inference serving (CNN, RNN, Face Detection).

#### 🎬 [Video Processing](faas/video_processing/)
Video manipulation and encoding functions.

### 🎯 How to Run Individual Workloads

Each FaaS workload can be run independently:

```bash
# Example: Run image processing workload
cd faas/image_processing
./run.sh
```

See individual workload directories for specific instructions.

---

## 📁 Repository Structure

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

## 🎯 Getting Started

1. 📥 Clone the repository
2. 📁 Choose your workload category:
   - For cloud workloads: `cd cloud-workloads`
   - For FaaS workloads: `cd faas`
3. ⚙️ Setup datasets:
   - Cloud workloads: `./docker_image_setup.sh`
   - FaaS workloads: `./setup_datasets.sh`
4. 🔨 Build containers (FaaS only): `./build_docker_containers.sh`
5. 🚀 Run individual workloads as described in their respective README files