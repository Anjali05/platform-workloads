#!/bin/bash

# Usage function
usage() {
    echo "Usage: $0 <res_folder> <total_instances> <initial_duration>"
    exit 1
}

# Check for the correct number of arguments
if [ $# -lt 3 ] || [ $# -gt 4 ]; then
    usage
fi

res_folder=$1
total_instances=$2
initial_duration=$3
# clear_caches=true

# Check if the clear caches option is set
# if [ $# -eq 4 ] && [ "$4" == "--clear-caches" ]; then
#     clear_caches=true
# fi

metadata_configs=("listdirs" "createfiles" "deletefiles")

cur_dir=$(pwd)

# Function to run fio in a loop with different configurations for the specified duration and on specified cores
start_loop() {
    metadata_config_file=$1
    duration=$2
    output_file=$3
    cpu=$4

    # Loop until the specified duration has passed
    start_time=$(date +%s)
    while true; do
        # Current time
        current_time=$(date +%s)
        
        # Calculate elapsed time
        elapsed_time=$((current_time - start_time))
        
        # Check if the specified duration has passed
        if [ "$elapsed_time" -ge "$duration" ]; then
            break
        fi
        
        # Run Filebench
        echo "Running Filebench iteration on CPU $cpu..."
        taskset -c ${cpu} ./filebench -f ${metadata_config_file} >> $output_file 
    
        rm -f ${test_file}
    done
}

setup() {
    metadata_config_file=$1
    
    ./setup.sh $metadata_config_file $total_instances
}

cleanup() {
    ./cleanup.sh $total_instances
}

echo 0 > /proc/sys/kernel/randomize_va_space

# Iterate through metadata configs
for metadata_config in "${metadata_configs[@]}"; do
    echo "Running metadata test: $metadata_config"

    metadata_config_file="${metadata_config}.f"
    
    # Run setup script
    setup $metadata_config_file 

    # Clear PageCache, Dentries, and Inodes if requested
    if [ "$clear_caches" = true ]; then
        echo "Clearing caches before running $metadata_config..."
        # sync; echo 3 > /proc/sys/vm/drop_caches
    fi

    duration=$initial_duration
    test_name=$metadata_config
    output_dir=$res_folder/$metadata_config/perf/${total_instances}_trashers

    # Create output directory if it doesn't exist
    if [ ! -d "$output_dir" ]; then
        mkdir -p "$output_dir"
        echo "Created directory $output_dir"
    fi

    # Start worker running Filebench with the test name on CPU 0
    start_loop "${cur_dir}/worker.f" "$duration" "$output_dir/worker.log" 0 &
    worker_pid=$!
    echo "Started worker with time $duration"

    # Adjust duration and wait before starting the trashers
    duration=$((duration - 1200))
    sleep 600

    # Start trasher processes to stress worker on CPU 1 to total_instances
    for i in $(seq 1 $total_instances); do
        start_loop "${cur_dir}/trasher_$i.f" "$duration" "$output_dir/trasher_${i}.log" $i &
        echo "Started trasher on core $i with time $duration"
        sleep 600
        duration=$((duration - 600))
    done

    sleep 600
    wait $worker_pid

    # Run cleanup script
    cleanup
done

echo 2 > /proc/sys/kernel/randomize_va_space

