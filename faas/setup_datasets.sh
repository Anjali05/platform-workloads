#!/bin/bash
set -euo pipefail

# FaaS Workloads Dataset Setup Script
# Extracts compressed dataset files after repository clone

echo "🚀 Setting up FaaS Workload Datasets..."
echo "====================================="

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Function to extract a zip file
extract_file() {
    local zip_file=$1
    local target_dir=$2
    local description=$3
    
    if [ -f "$zip_file" ]; then
        echo -e "\n${YELLOW}Extracting ${description}...${NC}"
        echo "From: $zip_file"
        echo "To: $target_dir"
        
        # Create target directory if it doesn't exist
        mkdir -p "$(dirname "$target_dir")"
        
        # Extract the file
        if unzip -o "$zip_file" -d "$(dirname "$target_dir")"; then
            echo -e "${GREEN}✅ Successfully extracted ${description}${NC}"
            return 0
        else
            echo -e "${RED}❌ Failed to extract ${description}${NC}"
            return 1
        fi
    else
        echo -e "${RED}❌ File not found: $zip_file${NC}"
        return 1
    fi
}

# Track extraction results
successful_extractions=()
failed_extractions=()

echo -e "\n📦 Extracting compressed dataset files..."

# Extract model training dataset
if extract_file "model_training/reviews100mb.zip" "model_training/reviews100mb.csv" "Model Training Dataset (100MB)"; then
    successful_extractions+=("model_training/reviews100mb.csv")
else
    failed_extractions+=("model_training/reviews100mb.csv")
fi

# Check if dataset.zip from GitHub Releases exists and offer to extract
if [ -f "dataset.zip" ]; then
    echo -e "\n${YELLOW}Found dataset.zip from GitHub Releases${NC}"
    read -p "Do you want to extract it? (y/n): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        if unzip -o "dataset.zip"; then
            echo -e "${GREEN}✅ Successfully extracted GitHub Releases dataset${NC}"
            successful_extractions+=("GitHub Releases dataset")
        else
            echo -e "${RED}❌ Failed to extract GitHub Releases dataset${NC}"
            failed_extractions+=("GitHub Releases dataset")
        fi
    fi
else
    echo -e "\n${YELLOW}💡 Tip: Download additional datasets from GitHub Releases:${NC}"
    echo "curl -L -o dataset.zip https://github.com/Anjali05/platform-workloads/releases/download/faas-v1.0.0/dataset.zip"
fi

# Summary
echo -e "\n🏁 Setup Summary"
echo "================"

if [ ${#successful_extractions[@]} -gt 0 ]; then
    echo -e "${GREEN}✅ Successfully extracted (${#successful_extractions[@]} items):${NC}"
    for item in "${successful_extractions[@]}"; do
        echo "   - $item"
    done
fi

if [ ${#failed_extractions[@]} -gt 0 ]; then
    echo -e "\n${RED}❌ Failed extractions (${#failed_extractions[@]} items):${NC}"
    for item in "${failed_extractions[@]}"; do
        echo "   - $item"
    done
    echo -e "\n${YELLOW}Please check the files and run this script again if needed.${NC}"
    exit 1
fi

echo -e "\n${GREEN}🎉 Dataset setup complete!${NC}"
echo -e "\n📋 Next Steps:"
echo "   1. Build containers: ./build_docker_containers.sh"
echo "   2. Setup environment: ./host_setup.sh"
echo "   3. Run workloads: cd <workload_dir> && ./run.sh"
echo "   4. Run stress tests: ./stress_subsystem.sh"