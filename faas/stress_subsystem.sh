#!/bin/bash

# Ensure the script exits if any command fails
set -e

runtime=$1
platform_mem=$2
output_dir=$3


if [ $# -lt 4 ]; then
    echo "Usage: $0 <runtime> <platform_mem> <output_dir> <container_image/workload>"
    exit 1
fi


# fc or host is the runtime, take workload as input
if [ "$runtime" == "fc" ] || [ "$runtime" == "host" ]; then
    workload=$4
fi

if [ "$runtime" == "runc" ] || [ "$runtime" == "runsc-kvm" ]; then
    container_image=$4
fi

# ssh key for firecracker microVM
# ssh_key="/mydisk/firecracker-setup/resources/rootfs.id_rsa"
# stressor_duration=600

# read ssh key from yaml
ssh_key=$(yq -r ".ssh_key" workloads.yaml)
stressor_duration=$(yq -r ".stressor_duration" workloads.yaml)


# list of stressors
declare -A trasher_map
idx=0
for stressor in $(yq -r '.trasher_sequence[].name' workloads.yaml); do
    trasher_map[$idx]=$stressor
    idx=$((idx + 1))
done

# print the stressor map
echo "Stressor map:"
for key in "${!trasher_map[@]}"; do
    echo "$key: ${trasher_map[$key]}"
done

# stressor command map
declare -A trasher_cmd_map
for key in $(yq -r '.trasher_sequence | to_entries | .[] | .key' workloads.yaml); do
    name=$(yq -r ".trasher_sequence[$key].name" workloads.yaml)
    # get the command for the stressor
    # if runtime is fc, get the command from fc_cmd
    if [ "$runtime" == "fc" ]; then
        cmd=$(yq -r ".trasher_sequence[$key].fc_cmd" workloads.yaml)
    else
        cmd=$(yq -r ".trasher_sequence[$key].cmd" workloads.yaml)
    fi
    trasher_cmd_map[$name]="$cmd"
done

# set the workload duration based on the number of stressors
initial_duration=$((idx * 600 + 1200))
echo "Initial duration: $initial_duration"


# make output directory
if [ ! -d $output_dir ]; then
    mkdir -p $output_dir
    echo "Created output directory: $output_dir"
else
    echo "Output directory already exists: $output_dir"
fi


start_container_trasher() {

    trasher_image=$1
    stressor=$2

    stressor_cmd=${trasher_cmd_map[$stressor]}
    echo "Stressor command: $stressor_cmd"

    cpu_pair="1-7"

    # if stresor is mem, set memory to 128 GB
    if [[ $stressor == "mem" ]]; then
        echo "Stressor is mem"
        mem_limit="128g"
        container_id=$(docker run -itd --rm --name="$stressor" --runtime=${runtime} --cpuset-cpus=${cpu_pair} --memory=${mem_limit} ${trasher_image})

    else
        container_id=$(docker run -itd --rm --name="$stressor" --runtime=${runtime} --cpuset-cpus=${cpu_pair} --memory=${platform_mem} ${trasher_image})
    fi

    # container_id=$(docker run -itd --rm --name="$stressor" --runtime=${runtime} --cpuset-cpus=${cpu_pair} --memory=${platform_mem} ${trasher_image})
    
    if [ $? -ne 0 ]; then
        echo "Failed to start trasher container"
        exit 1
    fi

    #combine the stressor command with duration
    stressor_cmd="${stressor_cmd} --timeout ${stressor_duration}s --metrics-brief"

    echo "Running stressor command in container: $stressor_cmd"
    echo "docker exec -it "$container_id" /bin/bash -c "$stressor_cmd""
    # run the stressor command in the background
    docker exec -itd "$container_id" /bin/bash -c "$stressor_cmd"

}

stress_containers(){

    trasher_image=$(yq -r ".trasher_container_image" workloads.yaml)

    echo "Trasher image: $trasher_image"

    # Start worker container on CPU 0
    docker run -itd --rm --init --name="worker" --runtime=${runtime} --cpuset-cpus=0 --memory=${platform_mem} ${container_image} &
    
    if [ $? -eq 0 ]; then
        sleep 10 
        docker exec -itd worker /app/run.sh $initial_duration 1 & # 1 indiacates saving results
    else
        echo "Failed to start worker container"
        exit 1
    fi

    # Initially wait for 10 minutes
    echo "Waiting for 10 minutes before starting the first container..."
    sleep 600

    # Reduce initial time by 1200 seconds (twice 600)
    initial_duration=$((initial_duration - 1200))

    # launch stressors one by one in 10 mins interval by iterating over the stressor sequence
    for key in "${!trasher_map[@]}"; do
        stressor=${trasher_map[$key]}

        echo "Starting  stressor ${stressor}"
        start_container_trasher $trasher_image $stressor 
        sleep 600
        # stop the current stressor container
        docker stop $stressor

        initial_duration=$((initial_duration - 600))
    done
    # Wait for all background jobs to finish
    wait

    # remaining time for the worker container
    echo "Remaining time for worker container: $initial_duration seconds"
    sleep 600


    # Copy log from worker container
    docker exec worker cat /app/test.log > ${output_dir}/worker.log

    # Clean up worker container
    docker stop worker

    echo "All containers stopped and logs copied."

}

start_firecracker_microVM() {

    # read the firecracker start script path from yaml
    pin_cpu=$(yq -r ".fc_workload_configs.$workload.pin_cpu" workloads.yaml)
    memory=$(yq -r ".fc_workload_configs.$workload.memory" workloads.yaml)
    vcpu_count=$(yq -r ".fc_workload_configs.$workload.vcpu_count" workloads.yaml)
    bandwidth=$(yq -r ".fc_workload_configs.$workload.bandwidth" workloads.yaml)

    # path to firecracker start script
    pushd /mydisk/firecracker-setup
    ./start-many.sh 0 1 $pin_cpu $memory $vcpu_count $bandwidth &
    popd
    # start firecracker microVM
    echo "Starting firecracker microVM"
}

start_fc_trasher(){

    stressor=$1

    mem_size_mib=$(yq -r ".fc_stressor_configs.$stressor.memory" workloads.yaml)
    vcpu_count=$(yq -r ".fc_stressor_configs.$stressor.vcpu_count" workloads.yaml)
    cpusets=$(yq -r ".fc_stressor_configs.$stressor.cpusets" workloads.yaml)
    pin_fc=$(yq -r ".fc_stressor_configs.$stressor.pin_cpu" workloads.yaml)
    bandwidth=$(yq -r ".fc_stressor_configs.$stressor.bandwidth" workloads.yaml)

    pushd /mydisk/firecracker-setup
    ./start-firecracker.sh 1 "$pin_fc" "$mem_size_mib" "$vcpu_count" "$cpusets" "$bandwidth" &
    popd

    # Wait for microVM SSH to become ready
    FC_IP="$(printf '169.254.%s.%s' $(((4 * 1 + 1) / 256)) $(((4 * 1 + 1) % 256)))"
    echo "Starting trasher microVM with IP: $FC_IP"
    for i in {1..10}; do
        ssh -o "StrictHostKeyChecking=no" -i "$ssh_key" -q root@$FC_IP "echo ready" && break
        sleep 5
    done

    echo "Starting trasher microVM with stressor: $stressor"
    stressor_cmd="${trasher_cmd_map[$stressor]} --timeout ${stressor_duration}s --metrics-brief"
    
    ssh -o "StrictHostKeyChecking=no" -i "$ssh_key" root@$FC_IP "$stressor_cmd" || echo "Failed to run stressor: $stressor" &

    sleep 600

    echo "Stopping trasher microVM with stressor: $stressor"
    ssh -i "$ssh_key" root@$FC_IP "reboot" || true
    sleep 30
    echo "Trasher microVM with stressor: $stressor stopped"
}

stress_fc (){
    # start firecracker microVM
    start_firecracker_microVM 

    # wait for 30 seconds to let microVMs start
    sleep 30

    # Start worker microVM on CPU 0
    FC_IP="$(printf '169.254.%s.%s' $(((4 * 0 + 1) / 256)) $(((4 * 0 + 1) % 256)))"
    echo "Worker FC_IP: $FC_IP"

    ssh -o "StrictHostKeyChecking=no" -i $ssh_key root@$FC_IP  "echo 'nameserver 8.8.8.8' > /etc/resolv.conf" &
    sleep 2

    
    ssh -o "StrictHostKeyChecking=no" -i $ssh_key root@$FC_IP /root/funcbench/${workload}/run.sh $initial_duration 1 & # 1 for saving results

    echo "Started worker microVM with duration: $initial_duration"

    # Initial wait before starting trasher containers
    echo "Waiting for 10 minutes before starting the first trasher container..."
    sleep 600

    # Adjust duration for subsequent runs
    initial_duration=$((initial_duration - 1200))
    
    for key in "${!trasher_map[@]}"; do
        
        stressor=${trasher_map[$key]}
        echo "Starting  fc stressor ${stressor}"
        start_fc_trasher $stressor 
        sleep 30 # grace period for the microVM to start
        initial_duration=$((initial_duration - 600))

    done

    sleep 600

    echo "All microVMs done" 


     # Collect results from the worker and delete test file
    FC_IP="$(printf '169.254.%s.%s' $(((4 * 0 + 1) / 256)) $(((4 * 0 + 1) % 256)))"
    echo "Worker FC_IP: $FC_IP"

    scp -i $ssh_key root@$FC_IP:/root/funcbench/${workload}/test.log $output_dir/worker.log

    # rm log file from the microVM
    ssh -i $ssh_key root@$FC_IP "rm /root/funcbench/${workload}/test.log"

    # stop all microVMs
    pgrep -f "firecracker" | xargs -r kill -9
    sleep 120

}

cleanup (){
        
    FUNCBENCH_FILES_DIR="/root/funcbench_test"
    # remove worker and trasher directories
    rm -rf $FUNCBENCH_FILES_DIR

}

stress_host (){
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

    # launch stressors one by one in 10 mins interval by iterating over the stressor sequence
    for key in "${!trasher_map[@]}"; do
        stressor=${trasher_map[$key]}

        echo "Starting  stressor ${stressor}"
        stressor_cmd=${trasher_cmd_map[$stressor]}
        echo "Stressor command: $stressor_cmd"
        # run the stressor command in the background

        taskset -c 1-7 bash -c "${stressor_cmd[@]}" --timeout ${stressor_duration}s --metrics-brief > "${output_dir}/${stressor}.log" 2>&1 &
        stressor_pid=$!
        sleep 600
        #stop the current stressor
        if ! ps -p $stressor_pid > /dev/null; then
            echo "Stressor $stressor exited early"
        else
            echo "Stopping stressor ${stressor}"
            kill $stressor_pid || true
            echo "Stopped stressor ${stressor}"
        fi
      
        initial_duration=$((initial_duration - 600))
    done

    sleep 600
    wait "$worker_pid"

    # move test.log from worker and trashers to output_dir
    mv $FUNCBENCH_FILES_DIR/worker/$workload/test.log $output_dir/worker.log
    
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
