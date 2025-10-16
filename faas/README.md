# ⚡ FaaS Workloads

Function-as-a-Service workloads designed for serverless computing evaluation and performance testing.

## Quick Start

### 1. Clone Repository

```bash
git clone https://github.com/Anjali05/platform-workloads.git
cd platform-workloads/faas
```

### 2. Download Additional Datasets

Download large datasets from GitHub Releases:

```bash
# Download and extract additional large datasets
curl -L -o dataset.zip https://github.com/Anjali05/platform-workloads/releases/download/faas-v1.0.0/dataset.zip
unzip dataset.zip
```

**Note**: Medium-sized files (~49MB) are already included in the git repository. The dataset.zip contains additional large files needed for some workloads.

### 3. Build All Containers

Use the automated build script to build all FaaS workload containers:

```bash
# Build all FaaS workload containers
./build_docker_containers.sh
```

This script builds:
- **image_processing** - Image manipulation functions
- **model_training** - ML model training functions  
- **video_processing** - Video processing functions
- **cnn** - CNN model inference
- **rnn** - RNN model inference
- **face_detection** - Face detection inference

### 4. Setup Host Environment

```bash
# Setup host packages and environment
./host_setup.sh
```

## Available Workloads

### 📸 Image Processing
> Image manipulation and computer vision functions

**Location**: `image_processing/`
**Container**: `image_processing`
**Function**: Image filtering, transformations, and analysis
**Use Case**: Serverless image processing pipelines

```bash
cd image_processing
./run.sh
```

### 🤖 Model Training
> Machine learning model training on text data

**Location**: `model_training/`
**Container**: `model_training`
**Function**: Logistic regression training on review data
**Dataset**: Amazon Fine Food Reviews datasets
**Use Case**: Serverless ML training workflows

```bash
cd model_training
./run.sh
```

### 🎬 Video Processing
> Video manipulation and encoding functions

**Location**: `video_processing/`
**Container**: `video_processing`
**Function**: Video format conversion, compression, analysis
**Use Case**: Serverless media processing pipelines

```bash
cd video_processing
./run.sh
```

### 🎯 Model Serving
> Pre-trained model inference serving

Model serving includes three specialized inference workloads:

#### CNN Model Serving
**Location**: `model_serving/cnn/`
**Container**: `faas-model-serving-cnn`
**Function**: Convolutional Neural Network image classification
**Models**: SqueezeNet for image recognition

```bash
cd model_serving/cnn
./run.sh
```

#### RNN Model Serving
**Location**: `model_serving/rnn/`
**Container**: `faas-model-serving-rnn`
**Function**: Recurrent Neural Network sequence processing
**Models**: Text generation and sequence prediction

```bash
cd model_serving/rnn
./run.sh
```

#### Face Detection
**Location**: `model_serving/face_detection/`
**Container**: `faas-model-serving-face-detection`
**Function**: Real-time face detection and recognition
**Models**: OpenCV-based face detection algorithms

```bash
cd model_serving/face_detection
./run.sh
```

## Platform Support

All FaaS workloads support:
- **🐳 Docker Containers** (runc/runsc-kvm)
- **🔥 Firecracker microVMs**
- **📊 Performance benchmarking** with automated stress testing

## Stress Testing & Performance

### Run All Workloads (Stress Testing)
```bash
# Execute comprehensive stress testing across all FaaS workloads
./stress_subsystem.sh
```

### Performance Tracing
```bash
# Detailed performance analysis and tracing
./trace_subsystem.sh
```

### Individual Workload Testing
```bash
# Test specific workload category
cd <workload_directory>
./run.sh
```

## Troubleshooting

### Check Built Images
```bash
docker images | grep -E "^(image_processing|model_training|video_processing|cnn|rnn|face_detection)"
```

### Rebuild Specific Workload
```bash
cd <workload_directory>
docker build -t <image_name> .
```

### Verify Dataset Files
```bash
ls -la dataset/
```

The dataset should contain:
- `amzn_fine_food_reviews/` - Review datasets for model training
- `file/` - Test files for various workloads
- Other workload-specific data files

## Files Structure

```
faas/
├── build_docker_containers.sh      # Build all containers (run this first)
├── host_setup.sh                   # Host environment setup
├── stress_subsystem.sh             # Stress testing script
├── trace_subsystem.sh              # Performance tracing
├── workloads.yaml                  # Workload configurations
├── dataset/                        # Downloaded from GitHub Releases
├── image_processing/               # Image manipulation workload
│   ├── Dockerfile
│   └── run.sh
├── model_training/                 # ML training workload
│   ├── Dockerfile
│   └── run.sh
├── video_processing/               # Video processing workload
│   ├── Dockerfile
│   └── run.sh
└── model_serving/                  # Model inference workloads
    ├── cnn/                        # CNN inference
    │   ├── Dockerfile
    │   └── run.sh
    ├── rnn/                        # RNN inference
    │   ├── Dockerfile
    │   └── run.sh
    └── face_detection/             # Face detection
        ├── Dockerfile
        └── run.sh
```

For detailed platform-specific instructions and performance evaluation, see the main [platform-workloads README](../README.md).