#!/bin/bash

# Ensure the script exits if any command fails
set -e

runtime=$1
warmup=$2
platform_mem=$3
base_output_dir=$4


if [ $# -lt 5 ]; then
    echo "Usage: $0 <runtime> <warmup (0/1)> <platform_mem> <base_output_dir> <container_image/workload>"
    exit 1
fi


# fc or host is the runtime, take workload as input
if [ "$runtime" == "fc" ] || [ "$runtime" == "host" ]; then
    workload=$5
fi

if [ "$runtime" == "runc" ] || [ "$runtime" == "runsc-kvm" ]; then
    container_image=$5
fi

# ssh key for firecracker microVM
# ssh_key="/mydisk/firecracker-setup/resources/rootfs.id_rsa"
# stressor_duration=600

# read ssh key from yaml
ssh_key=$(yq -r ".ssh_key" workloads.yaml)
stressor_duration=$(yq -r ".stressor_duration" workloads.yaml)
tracer_time=$(yq -r ".tracer_time" workloads.yaml)
workload_duration=$(yq -r ".workload_duration" workloads.yaml)
tracer_path=$(yq -r ".tracer_path" workloads.yaml)

# if warmup is enable, add 120 seconds to the workload duration and stressor duration
if [ "$warmup" == "1" ]; then
    workload_duration=$((workload_duration + 120))
    stressor_duration=$((stressor_duration + 120))
    echo "Warmup enabled, increasing workload duration to $workload_duration seconds and stressor duration to $stressor_duration seconds"
fi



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


# make output directory
if [ ! -d $base_output_dir ]; then
    mkdir -p $base_output_dir
    echo "Created output directory: $base_output_dir"
else
    echo "Output directory already exists: $base_output_dir"
fi


trace_containers(){
    lock=$1
    stressor_cmd=$2
    stressor=$3
    output_dir=$4
    runtime=$5

    lock_name=$(echo $lock | sed 's/struct //g')

    trasher_image=$(yq -r ".trasher_container_image" workloads.yaml)

    echo "Trasher image: $trasher_image"

    # Start worker container on CPU 0
    docker run -itd --rm --init --name="worker" --runtime=${runtime} --cpuset-cpus=0 --memory=${platform_mem} ${container_image} &
    
    # start stressor container

    cpu_pair="1-7"

    # if stresor is mem, set memory to 128 GB
    if [[ $stressor == "mem" ]]; then
        echo "Stressor is mem"
        mem_limit="128g"
        docker run -itd --rm --name="$stressor" --runtime=${runtime} --cpuset-cpus=${cpu_pair} --memory=${mem_limit} ${trasher_image}

    else
        docker run -itd --rm --name="$stressor" --runtime=${runtime} --cpuset-cpus=${cpu_pair} --memory=${platform_mem} ${trasher_image}
    fi

    sleep 10 # wait for containers to start

    # if warmup is enabled, run the stressor command for 120 seconds
    if [ "$warmup" == "1" ]; then
        echo "Warmup enabled, running stressor command for 120 seconds"
        # start both worker and trasher containers
        echo "Starting worker container with command: $stressor_cmd"
        docker exec -itd worker /app/run.sh $workload_duration &

        echo "Starting trasher container with command: $stressor_cmd"
        docker exec -itd "$stressor" /bin/bash -c "$stressor_cmd" &

        sleep 120 # wait for warmup to finish
        echo "Warmup finished, starting tracing"

        # start eBPF tracer
        python3 $tracer_path/klocktracer.py --time $tracer_time --runtime "${runtime}" --res-dir "${output_dir}" --lock-type "${lock}" &
        tracer_pid=$!   
        echo "Tracer PID: $tracer_pid"
    else
        echo "Warmup not enabled, starting tracing immediately"


        # start eBPF tracer
        python3 $tracer_path/klocktracer.py --time $tracer_time --runtime "${runtime}" --res-dir "${output_dir}" --lock-type "${lock}" & 
        tracer_pid=$!

        echo "Tracer PID: $tracer_pid"

        sleep 10

        # start both worker and trasher containers
        echo "Starting worker container with command: $stressor_cmd"
        docker exec -itd worker /app/run.sh $workload_duration &

        echo "Starting trasher container with command: $stressor_cmd"
        docker exec -itd "$stressor" /bin/bash -c "$stressor_cmd" &
    fi


    # log the container IDs
    worker_container_id=$(docker ps -qf "name=worker")
    stressor_container_id=$(docker ps -qf "name=${stressor}")

    worker_sandbox_pid=$(docker inspect "$worker_container_id" | grep Pid | head -n 1 | awk '{print $2}' | tr -d ',')

    stressor_sandbox_pid=$(docker inspect "$stressor_container_id" | grep Pid | head -n 1 | awk '{print $2}' | tr -d ',')

    echo $worker_sandbox_pid > "$output_dir/sandbox_worker_${lock_name}_${worker_container_id}.txt"
    echo $stressor_sandbox_pid > "$output_dir/sandbox_stressor_${lock_name}_${stressor_container_id}.txt"

    echo "Worker container ID: $worker_container_id"
    echo "Stressor container ID: $stressor_container_id"

    # if runtime is runsc-kvm, log gofer PIDs
    if [ "$runtime" == "runsc-kvm" ]; then
        worker_gofer_pid=$(ps aux | grep "runsc-gofer" | grep "$worker_container_id" | awk '{print $2}')
        stressor_gofer_pid=$(ps aux | grep "runsc-gofer" | grep "$stressor_container_id" | awk '{print $2}')
        echo $worker_gofer_pid > "$output_dir/gofer_worker_${lock_name}_${worker_container_id}.txt"
        echo $stressor_gofer_pid > "$output_dir/gofer_stressor_${lock_name}_${stressor_container_id}.txt"
    fi


    while ps -p $tracer_pid > /dev/null 2>&1; do
        sleep 1
    done

    # stop worker and stressor containers
    echo "Stopping worker container with ID: $worker_container_id"
    docker stop "$worker_container_id" || true
    echo "Stopping stressor container with ID: $stressor_container_id"
    docker stop "$stressor_container_id" || true

}

start_fc_worker() {

    # read the firecracker start script path from yaml
    pin_cpu=$(yq -r ".fc_workload_configs.$workload.pin_cpu" workloads.yaml)
    memory=$(yq -r ".fc_workload_configs.$workload.memory" workloads.yaml)
    vcpu_count=$(yq -r ".fc_workload_configs.$workload.vcpu_count" workloads.yaml)
    bandwidth=$(yq -r ".fc_workload_configs.$workload.bandwidth" workloads.yaml)

    # path to firecracker start script
    pushd /mydisk/firecracker-setup
    ./start-many.sh 0 1 $pin_cpu $memory $vcpu_count $bandwidth &
    popd

    # Wait for microVM SSH to become ready
    WORKER_IP="$(printf '169.254.%s.%s' $(((4 * 0 + 1) / 256)) $(((4 * 0 + 1) % 256)))"
    echo "Starting worker microVM with IP: $WORKER_IP"
    for i in {1..10}; do
        ssh -o "StrictHostKeyChecking=no" -i "$ssh_key" -q root@$WORKER_IP "echo ready" && break
        sleep 5
    done    
}

start_fc_stressor(){

    stressor=$1

    echo "Starting stressor microVM: $stressor"

    mem_size_mib=$(yq -r ".fc_stressor_configs.$stressor.memory" workloads.yaml)
    vcpu_count=$(yq -r ".fc_stressor_configs.$stressor.vcpu_count" workloads.yaml)
    cpusets=$(yq -r ".fc_stressor_configs.$stressor.cpusets" workloads.yaml)
    pin_fc=$(yq -r ".fc_stressor_configs.$stressor.pin_cpu" workloads.yaml)
    bandwidth=$(yq -r ".fc_stressor_configs.$stressor.bandwidth" workloads.yaml)

    
    pushd /mydisk/firecracker-setup
    echo "./start-firecracker.sh 1 "$pin_fc" "$mem_size_mib" "$vcpu_count" "$cpusets" "$bandwidth" &"
    ./start-firecracker.sh 1 "$pin_fc" "$mem_size_mib" "$vcpu_count" "$cpusets" "$bandwidth" &
    popd

    # Wait for microVM SSH to become ready
    STRESSOR_IP="$(printf '169.254.%s.%s' $(((4 * 1 + 1) / 256)) $(((4 * 1 + 1) % 256)))"
    echo "Starting trasher microVM with IP: $STRESSOR_IP"
    for i in {1..10}; do
        ssh -o "StrictHostKeyChecking=no" -i "$ssh_key" -q root@$STRESSOR_IP "echo ready" && break
        sleep 5
    done
}

trace_fc (){
    lock=$1
    stressor_cmd=$2
    stressor=$3
    output_dir=$4

    lock_name=$(echo $lock | sed 's/struct //g')

    # start worker microVM
    start_fc_worker 
    echo "Worker microVM started"

    # Start worker microVM on CPU 0
    WORKER_IP="$(printf '169.254.%s.%s' $(((4 * 0 + 1) / 256)) $(((4 * 0 + 1) % 256)))"
    echo "Worker FC_IP: $WORKER_IP"

    ssh -o "StrictHostKeyChecking=no" -i $ssh_key root@$WORKER_IP  "echo 'nameserver 8.8.8.8' > /etc/resolv.conf" &
    
    sleep 2

    #start stressor microVM

    start_fc_stressor $stressor
    STRESSOR_IP="$(printf '169.254.%s.%s' $(((4 * 1 + 1) / 256)) $(((4 * 1 + 1) % 256)))"

    echo "Stressor microVM started"

    # if warmup is enabled, run the worker and stressor for 120 seconds
    if [ "$warmup" == "1" ]; then
        echo "Warmup enabled, running worker and stressor for 120 seconds"
        # start both worker and stressor microVMs
        ssh -o "StrictHostKeyChecking=no" -i $ssh_key root@$WORKER_IP /root/funcbench/${workload}/run.sh $workload_duration &

        ssh -o "StrictHostKeyChecking=no" -i $ssh_key root@$STRESSOR_IP "$stressor_cmd --timeout ${stressor_duration}s --quiet" &

        sleep 120 # wait for warmup to finish
        echo "Warmup finished, starting tracing"

        # start eBPF tracer
        python3 $tracer_path/klocktracer.py --time $tracer_time --runtime "fc" --res-dir "${output_dir}" --lock-type "${lock}" &
        tracer_pid=$!
        echo "Tracer PID: $tracer_pid"

    else
        echo "Warmup not enabled, starting tracing immediately"
         # start eBPF tracer
        python3 $tracer_path/klocktracer.py --time $tracer_time --runtime "fc" --res-dir "${output_dir}" --lock-type "${lock}" &
        tracer_pid=$!
        echo "Tracer PID: $tracer_pid"

        sleep 10

        # start worker microVM
        ssh -o "StrictHostKeyChecking=no" -i $ssh_key root@$WORKER_IP /root/funcbench/${workload}/run.sh $workload_duration &

        # start stressor microVM
        ssh -o "StrictHostKeyChecking=no" -i $ssh_key root@$STRESSOR_IP "$stressor_cmd"  &
    fi

    # get the firecracker microVM pid on the host
    worker_pid=$(pgrep -f "firecracker.*firecracker-sb0.socket")
    echo "$worker_pid" > "${output_dir}/worker_fc_pid_${lock_name}.txt"
    stressor_pid=$(pgrep -f "firecracker.*firecracker-sb1.socket")
    echo "$stressor_pid" > "${output_dir}/stressor_fc_pid_${lock_name}.txt"
    
    
    while ps -p $tracer_pid > /dev/null 2>&1; do
        # Tracer is still running
        sleep 1
    done

    # stop all microVMs
    pgrep -f "firecracker" | xargs -r kill -9

    sleep 120

}

cleanup (){
        
    FUNCBENCH_FILES_DIR="/root/funcbench_test"
    # remove worker and trasher directories
    rm -rf $FUNCBENCH_FILES_DIR

}

trace_host (){
    lock=$1
    stressor_cmd=$2
    stressor=$3
    output_dir=$4

    lock_name=$(echo $lock | sed 's/struct //g')

    FUNCBENCH_FILES_DIR="/root/funcbench_test"

    # if trace warmup is enabled, run the worker and stressor command for 120 seconds
    if [ "$warmup" == "1" ]; then
        echo "Warmup enabled, running worker and stressor command for 120 seconds"
          # start worker
        if [ "$workload" == "model_training" ]; then
            taskset -c 0 python3 "$FUNCBENCH_FILES_DIR/worker/$workload/function.py" --duration "$workload_duration" --save-results 0 --out-path "$FUNCBENCH_FILES_DIR/worker/$workload" --dataset-path "$FUNCBENCH_FILES_DIR/worker/$workload/reviews20mb.csv" &
        else
            taskset -c 0 python3 "$FUNCBENCH_FILES_DIR/worker/$workload/function.py" --duration "$workload_duration" --save-results 0 --out-path "$FUNCBENCH_FILES_DIR/worker/$workload" &
        fi
        worker_pid=$!


        taskset -c 1-7 bash -c "$stressor_cmd" &
        local main_stressor_pid=$!

        # sleep for 120 seconds
        sleep 120 # wait for warmup to finish
        echo "Warmup finished, starting tracing"
        
        python3 $tracer_path/klocktracer.py --time $tracer_time --runtime "host" --res-dir "${output_dir}" --lock-type "${lock}" &
        tracer_pid=$!
        echo "Tracer PID: $tracer_pid"
    else

        # start eBPF tracer
        python3 $tracer_path/klocktracer.py --time $tracer_time --runtime "host" --res-dir "${output_dir}" --lock-type "${lock}" &
        tracer_pid=$!
        echo "Tracer PID: $tracer_pid"
        sleep 10 # wait for tracer to start


        # start worker
        if [ "$workload" == "model_training" ]; then
            taskset -c 0 python3 "$FUNCBENCH_FILES_DIR/worker/$workload/function.py" --duration "$workload_duration" --save-results 0 --out-path "$FUNCBENCH_FILES_DIR/worker/$workload" --dataset-path "$FUNCBENCH_FILES_DIR/worker/$workload/reviews20mb.csv" &
        else
            taskset -c 0 python3 "$FUNCBENCH_FILES_DIR/worker/$workload/function.py" --duration "$workload_duration" --save-results 0 --out-path "$FUNCBENCH_FILES_DIR/worker/$workload" &
        fi
        worker_pid=$!


        taskset -c 1-7 bash -c "$stressor_cmd" &
        local main_stressor_pid=$!

    fi
    
    # write the worker pid to a file
    echo $worker_pid > "${output_dir}/worker_host_pid_${lock_name}.txt"
    # write the stressor pid to a file

    if [ "$stressor" == "fork" ]; then
        # recursively run pgrep to get all child processes of the stressor
          # Recursively collect all child PIDs
        get_pid_tree() {
            local parent=$1
            echo "$parent"
                for child in $(pgrep --parent "$parent"); do
                    get_pid_tree "$child"
                done
        }

        {
          get_pid_tree "$main_stressor_pid"
        } | sort -n | uniq > "${output_dir}/stressor_host_pid_${lock_name}.txt"

    else
        stressor_pids=$(pgrep -f "stress-ng")
        echo $stressor_pids > "${output_dir}/stressor_host_pid_${lock_name}.txt"
    fi

    # wait for the tracer to finish
    while ps -p $tracer_pid > /dev/null 2>&1; do
        sleep 1
    done

}

main() {

    #locks=("raw_spinlock_t" "rwlock_t" "struct mutex" "struct rt_mutex" "struct rw_semaphore")
    locks=("raw_spinlock_t" "rwlock_t" "struct mutex" "struct rw_semaphore")


    if [ "$runtime" == "runc" ] || [ "$runtime" == "runsc-kvm" ]; then
        echo "Starting docker daemon..."
        sudo systemctl start docker
    else
        echo "Stopping docker daemon..."
        sudo systemctl stop docker
        echo "Stopping containerd..."
        sudo systemctl stop containerd
    fi

    # iterate over stressors and start them one by one
    for key in "${!trasher_map[@]}"; do
        stressor=${trasher_map[$key]}
        echo "Stressor: $stressor"
        stressor_cmd=${trasher_cmd_map[$stressor]}
        stressor_cmd="${trasher_cmd_map[$stressor]} --timeout ${stressor_duration}s --quiet"

        # output_dir="${base_output_dir}/${stressor}"
        # echo "Output directory: $output_dir"
        # # make output directory
        # if [ ! -d $output_dir ]; then
        #     mkdir -p $output_dir
        #     echo "Created output directory: $output_dir"
        # else
        #     echo "Output directory already exists: $output_dir"
        # fi
        
        for round in {1..3}; do
            # clean trace output directory
            # trace_output_dir="${output_dir}/traces_run_${round}"
            if [ "$warmup" == "1" ]; then
                trace_output_dir="${base_output_dir}/${stressor}/traces_without_warmup_run_${round}"

            else
                # append round number to the output directory
                trace_output_dir="${base_output_dir}/${stressor}/traces_with_warmup_run_${round}"
            fi

            # make trace output directory
            if [ ! -d $trace_output_dir ]; then
                mkdir -p $trace_output_dir
                echo "Created trace output directory: $trace_output_dir"
            else
                echo "Trace output directory already exists: $trace_output_dir"
            fi
            
            for lock in "${locks[@]}"; do 
                # iterate over three runs
                if [ "$runtime" == "runc" ] || [ "$runtime" == "runsc-kvm" ]; then
                    trace_containers "$lock" "$stressor_cmd" "$stressor" "$trace_output_dir" "$runtime"
                elif [ "$runtime" == "host" ]; then
                    trace_host "$lock" "$stressor_cmd" "$stressor" "$trace_output_dir"
                elif [ "$runtime" == "fc" ]; then
                    trace_fc "$lock" "$stressor_cmd" "$stressor" "$trace_output_dir"
                fi
            done 
        done


    done

}

main
