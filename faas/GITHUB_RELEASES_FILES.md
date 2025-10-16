# FaaS Workload Files Management

## Dataset Distribution Strategy

### ✅ GitHub Releases (Large Files)
**Release**: `faas-v1.0.0`  
**File**: `dataset.zip`  
**URL**: https://github.com/Anjali05/platform-workloads/releases/download/faas-v1.0.0/dataset.zip

Contains large datasets and files that exceed Git's size limits.

### ✅ Git Repository (Medium Files ~49MB)
Files close to 49MB are committed directly to the git repository:
- `model_training/reviews50mb.csv` (~49MB)
- `dataset/amzn_fine_food_reviews/reviews50mb.csv` (~49MB)
- Other workload-specific files under 50MB

## Setup Instructions

### 1. Clone Repository
```bash
git clone https://github.com/Anjali05/platform-workloads.git
cd platform-workloads/faas
```

### 2. Download Large Dataset
```bash
# Download additional large datasets from GitHub Releases
curl -L -o dataset.zip https://github.com/Anjali05/platform-workloads/releases/download/faas-v1.0.0/dataset.zip
unzip dataset.zip
```

### 3. Build and Run
```bash
# Build all containers
./build_docker_containers.sh

# Setup environment
./host_setup.sh

# Run stress tests
./stress_subsystem.sh
```

## File Distribution

### In Git Repository (committed files):
- All source code and Dockerfiles
- Configuration files (YAML, scripts)
- Medium-sized datasets (~49MB)
- Documentation and README files

### In GitHub Releases (dataset.zip):
- Large datasets (>50MB)
- Bulk data files
- Model files and training data
- Video/image samples for processing

## Benefits of This Approach

✅ **Git Repository**: Fast cloning, version control for code and medium files  
✅ **GitHub Releases**: Efficient distribution of large datasets  
✅ **Hybrid Strategy**: Optimal balance between accessibility and performance  

## Status
- ✅ Large dataset uploaded to GitHub Releases as `dataset.zip`
- ✅ Medium files (~49MB) committed to git repository
- ✅ Build scripts and documentation updated
- ✅ .gitignore configured for appropriate file exclusions