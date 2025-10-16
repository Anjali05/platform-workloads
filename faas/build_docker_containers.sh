#!/bin/bash
set -euo pipefail

# FaaS Workloads Docker Build Script
# Builds all FaaS workload containers for performance testing

echo "🚀 Building FaaS Workload Containers..."
echo "======================================"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Function to build a Docker image
build_image() {
    local workload_dir=$1
    local image_name=$2
    
    echo -e "\n${YELLOW}Building ${image_name}...${NC}"
    echo "Directory: ${workload_dir}"
    
    if [ ! -f "${workload_dir}/Dockerfile" ]; then
        echo -e "${RED}❌ No Dockerfile found in ${workload_dir}${NC}"
        return 1
    fi
    
    cd "${workload_dir}"
    if docker build -t "${image_name}" .; then
        echo -e "${GREEN}✅ Successfully built ${image_name}${NC}"
        cd - > /dev/null
        return 0
    else
        echo -e "${RED}❌ Failed to build ${image_name}${NC}"
        cd - > /dev/null
        return 1
    fi
}

# Track build results
successful_builds=()
failed_builds=()

# Build Image Processing workload
echo -e "\n📸 Building Image Processing workload..."
if build_image "image_processing" "image_processing"; then
    successful_builds+=("image_processing")
else
    failed_builds+=("image_processing")
fi

# Build Model Training workload
echo -e "\n🤖 Building Model Training workload..."
if build_image "model_training" "model_training"; then
    successful_builds+=("model_training")
else
    failed_builds+=("model_training")
fi

# Build Video Processing workload
echo -e "\n🎬 Building Video Processing workload..."
if build_image "video_processing" "video_processing"; then
    successful_builds+=("video_processing")
else
    failed_builds+=("video_processing")
fi

# Build Model Serving workloads (CNN, RNN, Face Detection)
echo -e "\n🎯 Building Model Serving workloads..."

# CNN Model Serving
if build_image "model_serving/cnn" "cnn"; then
    successful_builds+=("cnn")
else
    failed_builds+=("cnn")
fi

# RNN Model Serving
if build_image "model_serving/rnn" "rnn"; then
    successful_builds+=("rnn")
else
    failed_builds+=("rnn")
fi

# Face Detection Model Serving
if build_image "model_serving/face_detection" "face_detection"; then
    successful_builds+=("face_detection")
else
    failed_builds+=("face_detection")
fi

# Summary
echo -e "\n🏁 Build Summary"
echo "================"

if [ ${#successful_builds[@]} -gt 0 ]; then
    echo -e "${GREEN}✅ Successfully built (${#successful_builds[@]} images):${NC}"
    for image in "${successful_builds[@]}"; do
        echo "   - $image"
    done
fi

if [ ${#failed_builds[@]} -gt 0 ]; then
    echo -e "\n${RED}❌ Failed builds (${#failed_builds[@]} images):${NC}"
    for image in "${failed_builds[@]}"; do
        echo "   - $image"
    done
    echo -e "\n${YELLOW}Check individual build logs above for error details.${NC}"
    exit 1
fi

echo -e "\n🎉 All FaaS workload containers built successfully!${NC}"
echo -e "\nBuilt images:"
docker images | grep -E "^(image_processing|model_training|video_processing|cnn|rnn|face_detection)" | sort

echo -e "\n📋 Next Steps:"
echo "   1. Download datasets: curl -L -o dataset.zip https://github.com/Anjali05/platform-workloads/releases/download/faas-v1.0.0/dataset.zip && unzip dataset.zip"
echo "   2. Run individual workloads: cd <workload_dir> && ./run.sh"
echo "   3. Run stress tests: ./stress_subsystem.sh"
echo "   4. Run performance tracing: ./trace_subsystem.sh"