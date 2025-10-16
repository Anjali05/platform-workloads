#!/bin/bash

# Check if the correct number of arguments are provided
if [ $# -lt 5 ]; then
    echo "Usage: $0 <initial_duration> <total_trasher_containers> <runtime> <container_mem> <output_dir> <test_params>"

    # example 
    echo "Example: $0 4200 5 10m 512m /tmp/ (21 13 3 2/14 20 3 2)"
    echo "Example: $0 6600 9 10m 512m /tmp/ test_params"
    exit 1
fi

# Drop caches
#sync; echo 3 > /proc/sys/vm/drop_caches

# Initial duration (in seconds)
initial_duration=$1 # 4200 for 5 trashers and 6600 for 9
total_trasher_containers=$2
echo "Total trasher containers: $total_trasher_containers"
container_image="mem_micro"
runtime=$3
container_mem=$4
output_dir=$5

shift 5
test_params="$@"

echo "Initial duration: $initial_duration"
echo "Runtime: $runtime"
echo "Container memory: $container_mem"
echo "Output directory: $output_dir"
echo "Test parameters: $test_params"

# check output directory
if [ ! -d "$output_dir" ]; then
    echo "Output directory does not exist. Creating output directory: $output_dir"
    mkdir -p "$output_dir"
fi

# CPU pairs
cpu_pairs=("1" "2" "3" "4" "5" "6" "7" "8" "9")

# Temporary file to hold container IDs
temp_file=$(mktemp)
echo "Created temporary file: $temp_file"

# Function to run a container and save logs
run_container() {
    duration=$1
    cpu_pair=$2
    container_id=$(docker run -itd --init --name="trasher_${cpu_pair}" --memory=${container_mem} --cpuset-cpus=${cpu_pair} --runtime=${runtime} ${container_image})
    sleep 10
    docker exec -itd "trasher_${cpu_pair}" /usr/local/bin/memory.sh --log ${test_params} ${duration} &

    echo "docker exec -itd trasher_${cpu_pair} /usr/local/bin/memory.sh --log ${test_params} ${duration}"
    echo "Running memory micro with runtime: $runtime, duration: $duration, test parameters: $test_params"

    if [ $? -eq 0 ]; then
        echo "$container_id" >> "$temp_file"
        echo "Started container with ID: $container_id"
    else
        echo "Failed to start container"
    fi
}

# Worker container
docker run -itd --init --name="worker" --runtime=${runtime} --cpuset-cpus=0 --memory=${container_mem} ${container_image} &
sleep 10
docker exec -itd worker /usr/local/bin/memory.sh --log ${test_params} $initial_duration &

echo "docker exec -itd worker /usr/local/bin/memory.sh --log ${test_params} $initial_duration &"

# Initially wait for 10 minutes
echo "Waiting for 10 minutes before starting the first container..."
sleep 600

# Reduce initial time by 600 seconds twice
initial_duration=$((initial_duration - 1200))

# Launch trasher containers
for i in $(seq 1 $total_trasher_containers); do
    run_container ${initial_duration} ${i} &
    if [ $i -lt $total_trasher_containers ]; then
        echo "Waiting for 10 minutes before starting the next container..."
        sleep 600
    fi
    initial_duration=$((initial_duration - 600))
done

# Wait for all background jobs to finish
wait

# Read container IDs from the temporary file into an array
mapfile -t container_ids < "$temp_file"

# Remove the temporary file
rm "$temp_file"

# Sleep for 10 minutes before stopping the containers
sleep 600

# Sleep another 10 minutes before stopping the worker container
sleep 600

# Copy logs from containers
for i in $(seq 1 $total_trasher_containers); do
    container_name="trasher_${i}"
    docker exec ${container_name} cat /app/mem_out.log > ${output_dir}/${container_name}.log
    docker stop $container_name
done

# copy from worker
docker exec worker cat /app/mem_out.log > ${output_dir}/worker.log


echo "All trasher containers stopped. Test completed."


# # Stop worker container
docker stop "worker"

# Check if worker is stopped
if [ $? -eq 0 ]; then
    echo "Stopped worker container"
else
    echo "Failed to stop worker container"
fi

# clean up docker containers
docker stop $(docker ps -a -q)
docker rm $(docker ps -a -f status=exited -q)
