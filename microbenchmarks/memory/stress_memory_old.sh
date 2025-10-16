#!/bin/bash

#clear PageCache, Dentries, and Inodes before starting 
sync; echo 3 > /proc/sys/vm/drop_caches

# Initial duration (in seconds)
initial_duration=4200 # 120 minutes
container_image="mem_micro"
runtime=$1
container_mem=$2

shift 2
test_params="$@"


# CPU pairs
# cpu_pairs=("2,3" "4,5" "6,7" "8,9" "10,11")
cpu_pairs=("1" "2" "3" "4" "5" "6" "7" "8" "9")

# Temporary file to hold container IDs
temp_file=$(mktemp)
echo "Created temporary file: $temp_file"

# Function to run a container and save logs
run_container() {
    duration=$1
    cpu_pair=$2
    # container_id=$(docker run -itd --name="trasher_"${cpu_pair} --memory=${container_mem} --runtime=${runtime} --cpuset-cpus=${cpu_pair} ${container_image} /usr/local/bin/memory.sh ${test_params} ${duration})
    container_id=$(docker run -itd --init --name="trasher_"${cpu_pair} --memory=${container_mem} --cpuset-cpus=${cpu_pair} --runtime=${runtime} ${container_image})
    sleep 10
    docker exec -itd "trasher_"${cpu_pair} /usr/local/bin/memory.sh ${test_params} ${duration} &


    echo "docker exec -itd "trasher_"${cpu_pair} /usr/local/bin/memory.sh ${test_params} ${duration} "
    # echo "docker run -itd --name="trasher_"${cpu_pair} --memory=${container_mem} --runtime=${runtime} --cpuset-cpus=${cpu_pair} /usr/local/bin/memory.sh ${test_params} ${duration}"
    echo "Running memory micro with runtime: $runtime, duration: $duration, test parameters: $test_params"

    echo "Started container ${container_id} with CPUs ${cpu_pair}"

    if [ $? -eq 0 ]; then
        echo "$container_id" >> "$temp_file"
        echo "Started container with ID: $container_id"
    else
        echo "Failed to start container"
    fi
}


# worker container
docker run -itd --init --name="worker" --runtime=runc --cpuset-cpus=0 --memory=${container_mem} ${container_image} &
# docker run -itd --init --name="worker" --runtime=runc  ${container_image} &

# wait for container to start
sleep 10
docker exec -itd worker /usr/local/bin/memory.sh ${test_params} $initial_duration &

echo "docker exec -itd worker /usr/local/bin/memory.sh ${test_params} $initial_duration &"

#initially wait for 15 minutes
echo "Waiting for 10 minutes before starting the first container..."
sleep 600

 # reduce initial time by 900 from the start and end time
initial_duration=$((initial_duration - 600))
initial_duration=$((initial_duration - 600))

# Launch 9 containers to stress worker container
for i in {0..4}; do

    duration=$initial_duration
    cpu_pair=${cpu_pairs[$i % ${#cpu_pairs[@]}]}
    run_container ${duration} ${cpu_pair} &
     if [ $i -lt 4 ]; then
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

# Sleep for 10 minutes (600 seconds) before stopping the containers
sleep 600


# Stop all the containers
# for container_id in "${container_ids[@]}"; do
#     docker stop "$container_id"
#     if [ $? -eq 0 ]; then
#         echo "Stopped container with ID: $container_id"
#     else
#         echo "Failed to stop container with ID: $container_id"
#     fi
# done

for j in {0..4}; do
    cpu_pair=${cpu_pairs[$j % ${#cpu_pairs[@]}]}
    container_name="trasher_${cpu_pair}"
    echo "Stopping container with name: $container_name"
    docker stop $container_name
    if [ $? -eq 0 ]; then
        echo "Stopped container with name: $container_name"
    else
        echo "Failed to stop container with name: $container_name"
    fi

done

echo "All thrasher containers stopped. Test completed."

#sleep for 10 mins 
sleep 600

# stop worker container
docker stop "worker"

# check if worker is stopped
if [ $? -eq 0 ]; then
    echo "Stopped worker container"
else
    echo "Failed to stop worker container"
fi


