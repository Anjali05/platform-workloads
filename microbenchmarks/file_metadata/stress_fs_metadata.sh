#!/bin/bash

# Check for the correct number of arguments
if [ $# -ne 6 ]; then
    echo "Usage: $0 <runtime> <container_mem> <total_trashers> <initial_duration> <stop_containers(0/1)> <base_output_dir>"
    exit 1
fi

# Initializing variables
container_image="metadata"
runtime=$1
container_mem=$2
total_trashers=$3
initial_duration=$4
stop_containers=$5
base_output_dir=$6

metadata_configs=("listdirs" "createfiles" "deletefiles")

# Function to run a container and save logs
run_container() {
    local duration=$1
    local cpu_pair=$2
    local metadata_config=$3
    local test_name=$4
    local fio_output="$test_name.log"

    echo "Running container: trasher_${cpu_pair}_${test_name} with config: $metadata_config for duration: $duration on CPUs: $cpu_pair"
    echo "Logging to: $fio_output"

    container_id=$(docker run -itd --init --name="trasher_${cpu_pair}_${test_name}" --memory=${container_mem} --cpuset-cpus=${cpu_pair} --runtime=${runtime} ${container_image})
    sleep 10
    docker exec -itd "trasher_${cpu_pair}_${test_name}" /app/run_filebench.sh /app/$metadata_config $fio_output $duration

    if [ $? -eq 0 ]; then
        echo "Started container with ID: $container_id"
    else
        echo "Failed to start container"
    fi
}

# Function to run the FIO test
run_metadata_test() {
    local metadata_config="$1.f"
    local test_name=$1
    local initial_duration=$2
    local output_dir=$3

    # Worker container
    docker run -itd --init --name="worker_$test_name" --memory=${container_mem} --cpuset-cpus=0 --runtime=${runtime} ${container_image}
    sleep 10
    docker exec -itd "worker_$test_name" /app/run_filebench.sh /app/$metadata_config $test_name".log" $initial_duration

    # Wait for 10 minutes before starting trasher containers
    echo "Waiting for 10 minutes before starting the first trasher container..."
    sleep 600

    # Adjust initial duration
    initial_duration=$((initial_duration - 600))

    # Launch trasher containers to stress worker container
    for i in $(seq 1 $total_trashers); do
        run_container $initial_duration $i $metadata_config $test_name

        if [ $i -lt $total_trashers ]; then
            echo "Waiting for 10 minutes before starting the next container..."
            sleep 600
        fi
        initial_duration=$((initial_duration - 600))
    done

    # Wait for all background jobs to finish
    wait

    # Stop all the containers if requested
    if [ $stop_containers -eq 1 ]; then 
        # Sleep for 15 minutes before stopping the containers
        sleep 900

        # Copy logs to the output directory
        for i in $(seq 1 $total_trashers); do
            local container_name="trasher_${i}_${test_name}"
            docker exec -it $container_name cat /app/$test_name.log > $output_dir/trasher_$i.log
            echo "Copied log from trasher_${i}_${test_name} to $output_dir/trasher_$i.log"

            # Stop and remove the container
            docker stop $container_name
            docker rm $container_name
        done

        echo "All trasher containers stopped. Test completed."

        # Sleep for 10 minutes before stopping the worker container
        sleep 600

        # Copy worker logs to the output directory
        docker exec -it "worker_$test_name" cat /app/$test_name.log > $output_dir/worker.log

        # Stop and remove worker container
        docker stop "worker_$test_name"
        docker rm "worker_$test_name"

        if [ $? -eq 0 ]; then
            echo "Stopped worker container for FIO test: $test_name"
        else
            echo "Failed to stop worker container for FIO test: $test_name"
        fi
    fi
}

echo 0 > /proc/sys/kernel/randomize_va_space

# Iterate over the metadata configs
for metadata_config in "${metadata_configs[@]}"; do
    # Clear PageCache, Dentries, and Inodes before starting
    #sync; echo 3 > /proc/sys/vm/drop_caches

    output_dir=$base_output_dir/$metadata_config/perf/${total_trashers}_trashers
    # Create output directory if it does not exist
    if [ ! -d $output_dir ]; then
        mkdir -p $output_dir
        echo "Created directory $output_dir"
    fi

    # Run FIO with the specified configuration
    run_metadata_test $metadata_config $initial_duration $output_dir
done

echo 2 > /proc/sys/kernel/randomize_va_space

echo "All tests completed."
