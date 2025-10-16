#!/bin/bash

# Initial duration (in seconds)
initial_duration=$1
runtime=$2
total_instances=$3
container_mem=$4
prime_nums=$5
output_dir=$6
container_image="sysbench_micro"

# usage
if [ -z "$1" ] || [ -z "$2" ] || [ -z "$3" ] || [ -z "$4" ] || [ -z "$5" ] || [ -z "$6" ]; then
    echo "Usage: $0 <initial_duration> <runtime> <total_instances> <container_mem> <prime_nums> <output_dir>"
    exit 1
fi

# make output directory
if [ ! -d $output_dir ]; then
    mkdir -p $output_dir
fi


# Temporary file to hold container IDs
temp_file=$(mktemp)
echo "Created temporary file: $temp_file"

# Function to run a container and save logs
run_container() {
    duration=$1
    cpu_pair=$2

    container_id=$(docker run -itd --name="trasher_${cpu_pair}" --runtime=${runtime} --cpuset-cpus=${cpu_pair} --memory=${container_mem} ${container_image})
    if [ $? -eq 0 ]; then
        sleep 10 
        docker exec -itd trasher_${cpu_pair} /app/run_sysbench.sh 1 ${prime_nums} 1 $duration &

        echo "Started container ${container_id} with CPUs ${cpu_pair}"
        echo "$container_id" >> "$temp_file"
    else
        echo "Failed to start container with CPUs ${cpu_pair}"
    fi
}

# Start worker container
docker run -itd --init --name="worker" --runtime=${runtime} --cpuset-cpus=0 --memory=${container_mem} ${container_image} &
if [ $? -eq 0 ]; then
    sleep 10 
 
    docker exec -itd worker /app/run_sysbench.sh 1 ${prime_nums} 1 $initial_duration &
else
    echo "Failed to start worker container"
    exit 1
fi

# Initially wait for 10 minutes
echo "Waiting for 10 minutes before starting the first container..."
sleep 600

# Reduce initial time by 1200 seconds (twice 600)
initial_duration=$((initial_duration - 1200))

# Launch containers with decreasing durations at 10-minute intervals
for i in $(seq 1 $total_instances); do
    echo "Starting container on cpu $i with duration $initial_duration seconds..."
    run_container ${initial_duration} ${i} &
    if [ $i -lt $total_instances ]; then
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

# Sleep for 20 minutes (1200 seconds) before stopping the containers
sleep 1200

# Copy logs from containers to host and stop containers
for j in $(seq 1 $total_instances); do
    container_name="trasher_${j}"
    docker exec ${container_name} cat /app/cpu.log > ${output_dir}/${container_name}.log
    docker stop $container_name
    docker rm $container_name
done

# Copy log from worker container
docker exec worker cat /app/cpu.log > ${output_dir}/worker.log

# Clean up worker container
docker stop worker
docker rm worker

echo "All containers stopped and logs copied."
