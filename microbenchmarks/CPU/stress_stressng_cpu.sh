#!/bin/bash

# Check if the correct number of arguments are provided

if [ $# -lt 7 ]; then
    echo "Usage: $0 <initial_duration> <total_trashers> <runtime> <container_mem> <stressor> <workers> <output_dir> <test_params>"
    echo "Example: $0 4200 5 10m 512m futex 50 /tmp/ (100)"
    echo "Example: $0 6600 9 10m 512m fork  50 /tmp/ test_params"
    exit 1
fi

# Input parameters
initial_duration=$1
total_trashers=$2
runtime=$3
container_mem=$4
stressor=$5
workers=$6
output_dir=$7

shift 7
test_params="$@"

container_image="stress-ng"   # image must contain /usr/local/bin/run_stressng.sh
echo "Total trasher containers: $total_trashers"
echo "Initial duration: $initial_duration"
echo "Runtime: $runtime"
echo "Container memory: $container_mem"
echo "Stressor: $stressor"
echo "Workers: $workers"
echo "Output directory: $output_dir"
echo "Test parameters: $test_params"

# Check/create output directory
if [ ! -d "$output_dir" ]; then
    echo "Output directory does not exist. Creating output directory: $output_dir"
    mkdir -p "$output_dir"
fi

# ssh key for firecracker microVM
ssh_key="/mydisk/firecracker-setup/resources/rootfs.id_rsa"


# Function to run trasher containers
start_container_trasher() {
    duration=$1
    cpu_pair=$2
    container_name="trasher_${cpu_pair}"

    container_id=$(docker run -itd --init --name="$container_name" --memory="$container_mem" --cpuset-cpus="$cpu_pair" --runtime="$runtime" "$container_image")
    sleep 10

    echo "Running trasher container $container_name with run_stressng.sh --stressor $stressor --workers $workers stressng_out.csv $duration --log"
    docker exec -itd "$container_name" /usr/local/bin/run_stressng.sh --stressor $stressor --workers $workers stressng_out.csv $duration --log

    if [ $? -eq 0 ]; then
        echo "Started container with ID: $container_id"
    else
        echo "Failed to start container"
    fi
}

stress_containers(){
    # Start the worker container
    worker_container="worker"
    docker run -itd --init --name="$worker_container" --runtime="$runtime" --cpuset-cpus=0 --memory="$container_mem" "$container_image"
    sleep 10
    echo "Running worker container $worker_container with run_stressng.sh --stressor $stressor --workers $workers stressng_out.csv $initial_duration --log"
    docker exec -itd "$worker_container" /usr/local/bin/run_stressng.sh --stressor $stressor --workers $workers stressng_out.csv $initial_duration --log

    # Wait 10 minutes before starting the first trasher
    echo "Waiting for 10 minutes before starting first trasher container..."
    sleep 600

    # Adjust initial duration after first 10 minutes
    initial_duration=$((initial_duration - 1200))

    # Launch trasher containers
    for i in $(seq 1 $total_trashers); do
        start_container_trasher "$initial_duration" "$i" &
        if [ "$i" -lt "$total_trashers" ]; then
            echo "Waiting for 10 minutes before starting next trasher container..."
            sleep 600
        fi
        initial_duration=$((initial_duration - 600))
    done

    # Wait for all background container launches to finish
    wait

    # Sleep 20 min before stopping trasher containers
    sleep 1200
   

    # Copy logs from trasher containers
    for i in $(seq 1 $total_trashers); do
        container_name="trasher_${i}"
        docker exec "$container_name" cat /stressng_out.csv > "${output_dir}/${container_name}.csv"
        docker stop "$container_name"
    done

    # Copy log from worker container
    docker exec "$worker_container" cat /stressng_out.csv > "${output_dir}/${worker_container}.csv"

    echo "All trasher containers and worker container logs collected."

    # Stop worker container
    docker stop "$worker_container"

    # Check if worker stopped cleanly
    if [ $? -eq 0 ]; then
        echo "Stopped worker container"
    else
        echo "Failed to stop worker container"
    fi

    # Clean up exited containers
    # docker stop $(docker ps -a -q)
    # docker rm $(docker ps -a -f status=exited -q)
    docker ps -aq --filter status=exited | xargs -r docker rm

    echo "Fork stress test completed."
}


stress_host (){

    taskset -c 0 ./run_stressng.sh --stressor $stressor --workers $workers "${output_dir}/worker.csv" $initial_duration --log &
    #get pid of worker
    worker_pid=$!

    #wait 10 mins 
    sleep 600

    # remove the first and last 10 mins from the total duration
    initial_duration=$(($initial_duration - 1200))

    for i in $(seq 1 $total_trashers); do
        duration=$initial_duration
        trasher_name="trasher_${i}"
        echo "Starting trasher on core $i with time $duration"
        taskset -c $i ./run_stressng.sh --stressor $stressor --workers $workers "${output_dir}/${trasher_name}.csv" $initial_duration --log &
        echo "Started trasher on core $i with time $duration"
        initial_duration=$(($initial_duration - 600))
        sleep 600
    done

    sleep 600

    # wait for worker to finish 
    wait $worker_pid
    echo "Worker finished"
    
}

start_firecracker_microVM() {

    # add 1 to account for the worker microVM to total_trashers
    num_microVMs=$((total_trashers + 1))

    # path to firecracker start script
    pushd /mydisk/firecracker-setup
    ./start-many.sh 0 $num_microVMs 1 1024 1 0 & # total_instance cpu_pin mem vcpu bandwidth_rate_set
    popd
    # start firecracker microVM
    echo "Starting firecracker microVM"
}


stress_fc (){
    # start firecracker microVM
    start_firecracker_microVM 

    # wait for 60 seconds to let microVMs start
    sleep 60

    # Start worker microVM on CPU 0
    FC_IP="$(printf '169.254.%s.%s' $(((4 * 0 + 1) / 256)) $(((4 * 0 + 1) % 256)))"
    echo "Worker FC_IP: $FC_IP"

    
    ssh -o "StrictHostKeyChecking=no" -i $ssh_key root@$FC_IP /root/stress-ng/run_stressng.sh --stressor $stressor --workers $workers stressng_out.csv $initial_duration --log & 

    echo "Started worker microVM with duration: $initial_duration"

    # Initial wait before starting trasher containers
    echo "Waiting for 10 minutes before starting the first trasher container..."
    sleep 600

    # Adjust duration for subsequent runs
    initial_duration=$((initial_duration - 1200))

    for (( j=1; j<=total_trashers; j++ )); 
    do
        echo "Starting microVM cpu: $j}"
        FC_IP="$(printf '169.254.%s.%s' $(((4 * j + 1) / 256)) $(((4 * j + 1) % 256)))"
        echo "FC_IP: $FC_IP"
        # cpu_id=${cpu_pairs[j]}
        # echo "cpu_id: $cpu_id"

        # FC_IP="$(printf '169.254.%s.%s' $(((4 * j + 1) / 256)) $(((4 * j + 1) % 256)))"
        # echo "FC_IP: $FC_IP"
        ssh -o "StrictHostKeyChecking=no" -i $ssh_key root@$FC_IP  "echo 'nameserver 8.8.8.8' > /etc/resolv.conf" &
        ssh -o "StrictHostKeyChecking no" -i $ssh_key root@$FC_IP /root/stress-ng/run_stressng.sh --stressor $stressor --workers $workers stressng_out.csv $initial_duration --log &
        echo "Started microVM with initial duration: $initial_duration"
        echo "Waiting for 10 minutes before starting the next microVM..."
        initial_duration=$((initial_duration - 600))
        sleep 600
    done

    sleep 1200

    echo "All microVMs done" 

     # Collect results
    for (( j=1; j<=total_trashers; j++ )); do
        FC_IP="$(printf '169.254.%s.%s' $(((4 * j + 1) / 256)) $(((4 * j + 1) % 256)))"
        echo "Copying results from $FC_IP"
        scp -i $ssh_key root@$FC_IP:/root/stressng_out.csv $output_dir/trasher_${j}.csv

        echo "removing log file from $FC_IP"
        
        # remove log file from the microVM
        ssh -i $ssh_key root@$FC_IP "rm /root/stressng_out.csv"
    done

     # Collect results from the worker and delete test file
    FC_IP="$(printf '169.254.%s.%s' $(((4 * 0 + 1) / 256)) $(((4 * 0 + 1) % 256)))"
    echo "Worker FC_IP: $FC_IP"

    scp -i $ssh_key root@$FC_IP:/root/stressng_out.csv $output_dir/worker.csv

    echo "removing log file from $FC_IP"
    # rm log file from the microVM
    ssh -i $ssh_key root@$FC_IP "rm /root/stressng_out.csv"

    sleep 60
    # stop all microVMs
    pgrep -f "firecracker" | xargs -r kill -9

}

main() {
  case "$runtime" in
    runc|runsc-kvm) stress_containers ;;
    host)           stress_host ;;
    fc)             stress_fc ;;
    *) echo "[ERROR] Unknown mode: $mode"; exit 1 ;;
  esac
}


main
