#!/bin/bash

# Usage: script.sh <total_microVMs> <ssh_key> <initial_duration> <base_output_dir>

# Arguments
total_microVMs=$1
ssh_key=$2
initial_duration=$3 
base_output_dir=$4

# Validate input arguments
if [ -z "$total_microVMs" ] || [ -z "$ssh_key" ] || [ -z "$initial_duration" ] || [ -z "$base_output_dir" ]; then
    echo "Usage: $0 <total_microVMs> <ssh_key> <initial_duration> <base_output_dir>"
    exit 1
fi

# Metadata configuration files
metadata_configs=("listdirs" "createfiles" "deletefiles")

# Function to run the Metadata test
run_filebench_test() {
    local metadata_config="$1.f"
    local test_name=$1
    local duration=$2
    local output_dir=$3

    # start Firecracker VMs
    # path to firecracker start script
    pushd /root/firecracker-setup
    ./start-many.sh 0 $((total_microVMs + 1)) 1 1024 1 0 &
    popd
    # start firecracker microVM
    echo "Starting firecracker microVM"

    sleep 120

    echo "Running Metadata test with config: $metadata_config"
    echo "Test name: $test_name"
    echo "Duration: $duration"
    echo "Output directory: $output_dir"

    # Worker microVM
    FC_IP="$(printf '169.254.%s.%s' $(((4 * 0 + 1) / 256)) $(((4 * 0 + 1) % 256)))"
    echo "Worker FC_IP: $FC_IP"

    # disable address randomization
    ssh -o "StrictHostKeyChecking=no" -i $ssh_key root@$FC_IP "echo 0 > /proc/sys/kernel/randomize_va_space"
    ssh -o "StrictHostKeyChecking=no" -i $ssh_key root@$FC_IP /root/filebench/run_filebench.sh /root/filebench/$metadata_config /root/filebench/$test_name.log $duration &

    echo "Started worker microVM with duration: $duration"

    # Initial wait before starting trasher containers
    echo "Waiting for 10 minutes before starting the first trasher container..."
    sleep 600

    # Adjust duration for subsequent runs
    duration=$((duration - 1200))

    # Launch trasher microVMs
    for (( j=1; j<=total_microVMs; j++ )); do
        FC_IP="$(printf '169.254.%s.%s' $(((4 * j + 1) / 256)) $(((4 * j + 1) % 256)))"
        echo "Trasher FC_IP: $FC_IP"

        # disable address randomization
        ssh -o "StrictHostKeyChecking=no" -i $ssh_key root@$FC_IP "echo 0 > /proc/sys/kernel/randomize_va_space"
        ssh -o "StrictHostKeyChecking=no" -i $ssh_key root@$FC_IP /root/filebench/run_filebench.sh /root/filebench/$metadata_config /root/filebench/$test_name.log $duration &

        echo "Started microVM $j with adjusted duration: $duration"
        echo "Waiting for 10 minutes before starting the next microVM..."
        duration=$((duration - 600))
        sleep 600
    done

    # Wait for all microVMs to finish
    sleep 600
    echo "All microVMs done"

    # Collect results
    for (( j=1; j<=total_microVMs; j++ )); do
        FC_IP="$(printf '169.254.%s.%s' $(((4 * j + 1) / 256)) $(((4 * j + 1) % 256)))"
        echo "Copying results from $FC_IP"
        scp -i $ssh_key root@$FC_IP:/root/filebench/$test_name.log $output_dir/trasher_${j}.log
        
        # remove log file from the microVM
        ssh -i $ssh_key root@$FC_IP "rm /root/filebench/$test_name.log"

        # Delete test file
        ssh -i $ssh_key root@$FC_IP "rm -rf /root/filebench_test"
    done

    # Collect results from the worker and delete test file
    FC_IP="$(printf '169.254.%s.%s' $(((4 * 0 + 1) / 256)) $(((4 * 0 + 1) % 256)))"
    echo "Worker FC_IP: $FC_IP"

    scp -i $ssh_key root@$FC_IP:/root/filebench/$test_name.log $output_dir/worker.log
    # rm log file from the microVM
    ssh -i $ssh_key root@$FC_IP "rm /root/filebench/$test_name.log"
    ssh -i $ssh_key root@$FC_IP "rm -rf /root/filebench_test"
 
    sleep 120
    # stop all microVMs
    killall -9 firecracker

    # for graceful shutdown
    sleep 120
}

# Iterate over the Metadata configurations
for metadata_config in "${metadata_configs[@]}"; do
    echo "Initial duration: $initial_duration"
    echo "Metadata config: $metadata_config"

    output_dir=$base_output_dir/$metadata_config/perf/${total_microVMs}_trashers
    # Create output directory if it does not exist
    if [ ! -d "$output_dir" ]; then
        mkdir -p "$output_dir"
        echo "Created directory $output_dir"
    fi

    # Run Metadata with the specified configuration
    run_filebench_test $metadata_config $initial_duration $output_dir
done
