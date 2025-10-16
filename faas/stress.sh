#!/bin/bash

# Ensure the script exits if any command fails
set -e

initial_duration=$1
runtime=$2
total_instances=$3
platform_mem=$4
output_dir=$5
# container_image=$6

# fc or host is the runtime, take workload as input
if [ "$runtime" == "fc" ] || [ "$runtime" == "host" ]; then
    workload=$6
fi

if [ "$runtime" == "runc" ] || [ "$runtime" == "runsc-kvm" ]; then
    container_image=$6
fi

# ssh key for firecracker microVM
ssh_key="/mydisk/firecracker-setup/resources/rootfs.id_rsa"


# Usage validation
if [ -z "$1" ] || [ -z "$2" ] || [ -z "$3" ] || [ -z "$4" ] || [ -z "$5" ] || [ -z "$6" ]; then
    echo "Usage: $0 <initial_duration> <runtime> <total_instances> <platform_mem> <output_dir> <container_image/workload>"
    exit 1
fi

# Validate numeric inputs
if ! [[ $initial_duration =~ ^[0-9]+$ ]] || ! [[ $total_instances =~ ^[0-9]+$ ]] ; then
    echo "Error: initial_duration, total_instances must be numeric values."
    exit 1
fi

# make output directory
if [ ! -d $output_dir ]; then
    mkdir -p $output_dir
fi

# Dynamically determine CPU pairs with worker on CPU 0 and trashers on CPUs 1 to 9
# cpu_pairs=("1" "2" "3" "4" "5" "6" "7" "8" "9")
# echo "Determined CPU pairs: ${cpu_pairs[@]}"

# Temporary file to hold platform instance IDs
temp_file=$(mktemp)
echo "Created temporary file: $temp_file"

start_container_trasher() {

    duration=$1
    cpu_pair=$2

    container_id=$(docker run -itd --rm --name="trasher_${cpu_pair}" --runtime=${runtime} --cpuset-cpus=${cpu_pair} --memory=${platform_mem} ${container_image})
    if [ $? -eq 0 ]; then
        sleep 10 
        docker exec -itd trasher_${cpu_pair} /app/run.sh $duration 1 & # 1 is the flag to indicate saving results

        echo "Started container ${container_id} with CPUs ${cpu_pair}"
        echo "$container_id" >> "$temp_file"
    else
        echo "Failed to start container with CPUs ${cpu_pair}"
    fi
}

stress_containers(){
    # Start worker container on CPU 0
    docker run -itd --rm --init --name="worker" --runtime=${runtime} --cpuset-cpus=0 --memory=${platform_mem} ${container_image} &
    if [ $? -eq 0 ]; then
        sleep 10 
        docker exec -itd worker /app/run.sh $initial_duration 1 &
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
        start_container_trasher ${initial_duration} ${i} &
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
    sleep 600

    # copy logs and stop containers
    for j in $(seq 1 $total_instances); 
    do
        container_name="trasher_${j}"
        
        # if output_dir/${container_name}.log exists, remove it
        if [ -f ${output_dir}/${container_name}.log ]; then
            rm ${output_dir}/${container_name}.log
        fi
        echo "Copying logs from container ${container_name}..."

        docker exec ${container_name} cat /app/test.log > ${output_dir}/${container_name}.log
        docker stop $container_name
        # docker rm $container_name
    done

    sleep 600

    # Copy log from worker container, overwrite if exists
    if [ -f ${output_dir}/worker.log ]; then
        rm ${output_dir}/worker.log
    fi
    echo "Copying logs from worker container..."
    docker exec worker cat /app/test.log > ${output_dir}/worker.log

    # Clean up worker container
    docker stop worker
    # docker rm worker

    echo "All containers stopped and logs copied."

}

start_firecracker_microVM() {

    # add 1 to account for the worker microVM to total_instances
    num_microVMs=$((total_instances + 1))

    # path to firecracker start script
    pushd /mydisk/firecracker-setup
    ./start-many.sh 0 $num_microVMs 1 1024 1 0 & # total_instance cpu_pin mem vcpu bandwidth_rate_set
    popd
    # start firecracker microVM
    echo "Starting firecracker microVM"
}

stress_fc (){
    # start firecracker microVM
    start_firecracker_microVM $total_instances

    # wait for 120 seconds to let microVMs start
    sleep 120

    # Start worker microVM on CPU 0
    FC_IP="$(printf '169.254.%s.%s' $(((4 * 0 + 1) / 256)) $(((4 * 0 + 1) % 256)))"
    echo "Worker FC_IP: $FC_IP"

    ssh -o "StrictHostKeyChecking=no" -i $ssh_key root@$FC_IP  "echo 'nameserver 8.8.8.8' > /etc/resolv.conf" &
    sleep 10
    
    ssh -o "StrictHostKeyChecking=no" -i $ssh_key root@$FC_IP /root/funcbench/${workload}/run.sh $initial_duration 1 & # 1 for saving results

    echo "Started worker microVM with duration: $initial_duration"

    # Initial wait before starting trasher containers
    echo "Waiting for 10 minutes before starting the first trasher container..."
    sleep 600

    # Adjust duration for subsequent runs
    initial_duration=$((initial_duration - 1200))

    for (( j=1; j<=total_instances; j++ )); 
    do
    echo "Starting microVM cpu: $j}"
    FC_IP="$(printf '169.254.%s.%s' $(((4 * j + 1) / 256)) $(((4 * j + 1) % 256)))"
    echo "FC_IP: $FC_IP"
    # cpu_id=${cpu_pairs[j]}
    # echo "cpu_id: $cpu_id"

    # FC_IP="$(printf '169.254.%s.%s' $(((4 * j + 1) / 256)) $(((4 * j + 1) % 256)))"
    # echo "FC_IP: $FC_IP"
    ssh -o "StrictHostKeyChecking=no" -i $ssh_key root@$FC_IP  "echo 'nameserver 8.8.8.8' > /etc/resolv.conf" &
    ssh -o "StrictHostKeyChecking no" -i $ssh_key root@$FC_IP /root/funcbench/${workload}/run.sh $initial_duration 1 &
    echo "Started microVM with initial duration: $initial_duration"
    echo "Waiting for 10 minutes before starting the next microVM..."
    initial_duration=$((initial_duration - 600))
    sleep 600
    done

    sleep 600

    echo "All microVMs done" 

     # Collect results
    for (( j=1; j<=total_instances; j++ )); do
        FC_IP="$(printf '169.254.%s.%s' $(((4 * j + 1) / 256)) $(((4 * j + 1) % 256)))"
        echo "Copying results from $FC_IP"

        # if output_dir/trasher_${j}.log exists, remove it
        if [ -f ${output_dir}/trasher_${j}.log ]; then
            rm ${output_dir}/trasher_${j}.log
        fi
        echo "Copying logs from trasher ${j} microVM..."
        scp -i $ssh_key root@$FC_IP:/root/funcbench/${workload}/test.log $output_dir/trasher_${j}.log
        
        # remove log file from the microVM
        ssh -i $ssh_key root@$FC_IP "rm /root/funcbench/${workload}/test.log"
    done

     # Collect results from the worker and delete test file
    FC_IP="$(printf '169.254.%s.%s' $(((4 * 0 + 1) / 256)) $(((4 * 0 + 1) % 256)))"
    echo "Worker FC_IP: $FC_IP"

    # if output_dir/worker.log exists, remove it
    if [ -f ${output_dir}/worker.log ]; then
        rm ${output_dir}/worker.log
    fi
    echo "Copying logs from worker microVM..."
    scp -i $ssh_key root@$FC_IP:/root/funcbench/${workload}/test.log $output_dir/worker.log

    # rm log file from the microVM
    ssh -i $ssh_key root@$FC_IP "rm /root/funcbench/${workload}/test.log"

    # stop all microVMs
    pgrep -f "firecracker" | xargs -r kill -9

}

cleanup (){
        
    FUNCBENCH_FILES_DIR="/root/funcbench_test"
    # remove worker and trasher directories
    rm -rf $FUNCBENCH_FILES_DIR

}

stress_host (){
    echo "Not implemented yet"
    FUNCBENCH_FILES_DIR="/root/funcbench_test"


    # start worker

    if [ "$workload" == "model_training" ]; then
        taskset -c 0 python3 "$FUNCBENCH_FILES_DIR/worker/$workload/function.py" --duration "$initial_duration" --save-results 1 --out-path "$FUNCBENCH_FILES_DIR/worker/$workload" --dataset-path "$FUNCBENCH_FILES_DIR/worker/$workload/reviews20mb.csv" &
    else
        taskset -c 0 python3 "$FUNCBENCH_FILES_DIR/worker/$workload/function.py" --duration "$initial_duration" --save-results 1 --out-path "$FUNCBENCH_FILES_DIR/worker/$workload" &
    fi
    worker_pid=$!

    # adjust initial duration for trashers
    initial_duration=$((initial_duration - 1200))
    sleep 600

    # start trashers
    for i in $(seq 1 "$total_instances"); do
        if [ "$workload" == "model_training" ]; then
            taskset -c $i python3 "$FUNCBENCH_FILES_DIR/trasher_$i/$workload/function.py" --duration "$initial_duration" --save-results 1 --out-path "$FUNCBENCH_FILES_DIR/trasher_$i/$workload" --dataset-path "$FUNCBENCH_FILES_DIR/trasher_$i/$workload/reviews20mb.csv" &
        else
            taskset -c $i python3 "$FUNCBENCH_FILES_DIR/trasher_$i/$workload/function.py" --duration "$initial_duration" --save-results 1 --out-path "$FUNCBENCH_FILES_DIR/trasher_$i/$workload" &
        fi

        sleep 600
        initial_duration=$((initial_duration - 600))
    done

    sleep $initial_duration
    wait "$worker_pid"

    # worker.log exists, remove it
    if [ -f ${output_dir}/worker.log ]; then
        rm ${output_dir}/worker.log
    fi
    echo "Copying logs from worker process..."
    
    mv $FUNCBENCH_FILES_DIR/worker/$workload/test.log $output_dir/worker.log
    
    for i in $(seq 1 $total_instances); do
        # if output_dir/trasher_$i.log exists, remove it
        if [ -f ${output_dir}/trasher_$i.log ]; then
            rm ${output_dir}/trasher_$i.log
        fi
        echo "Copying logs from trasher $i process..."
        mv $FUNCBENCH_FILES_DIR/trasher_$i/$workload/test.log $output_dir/trasher_$i.log
    done
}

main() {

    if [ "$runtime" == "runc" ] || [ "$runtime" == "runsc-kvm" ]; then
        stress_containers
    elif [ "$runtime" == "host" ]; then
        stress_host
    elif [ "$runtime" == "fc" ]; then
        stress_fc
    fi
    
}

main
