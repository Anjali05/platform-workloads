#!/bin/bash

# Ensure the script exits if any command fails
set -e

# Usage message
if [ "$#" -lt 7 ]; then
    echo "Usage: $0 <base_output_dir> <container_image> <container_mem> <tracer_time> <num_parallel_workloads> <runtime: host, runc, runsc-kvm, fc> <workload (optional for runc and runsc)> [test_params]"
    echo "Example: ./trace.sh /mydata/serverless-lock-analysis/results/ image_processing 1g 609 2 runsc <image_processing,model_serving/{cnn,rnn,face_detection},video_processing,model_training><optional parameter>"
    exit 1
fi

# Input arguments
warmup=$1
base_output_dir=$2
container_image=$3
container_mem=$4
tracer_time=$5
num_parallel_workloads=$6
runtime=$7
workload=$8
shift 8
test_params="${@:-}"

micrbench_base_dir=$(cd ../../ && pwd)/microbenchmarks
ssh_key="/mydisk/firecracker-setup/resources/rootfs.id_rsa"
tracer_path="/root/serverless-lock-analysis/scripts/eBPF"

total_duration=600  # Total duration for each workload run

# add 120 to total_duration if warmup is enabled
if [ "$warmup" == "1" ]; then
    total_duration=$((total_duration + 120))
fi



# Ensure the output directory exists
mkdir -p "$base_output_dir"

# Function to get workload execution file
get_workload_file() {
    case "$1" in
        runc) echo "/app/run.sh" ;;
        runsc-kvm) echo "/app/run.sh" ;;
        fc) echo "/root/funcbench/${workload}/run.sh" ;;
        host) echo "/root/serverless-lock-analysis/funcbench/${workload}/function.py" ;;

        # custom) echo "/path/to/custom/workload.sh" ;; # Adjust path as needed
        *) echo "Unknown runtime: $1"; exit 1 ;;
    esac
}


workload_file=$(get_workload_file "$runtime")

trace_containers() {
    lock=$1
    output_dir=$2
    runtime=$3
    tracer_time=$4
    container_mem=$5
    num_containers=$6

    lock_name=$(echo $lock | sed 's/struct //g')
    echo "Lock name: $lock_name"

    #total_duration=600

    container_ids=()
    for i in $(seq 1 $num_containers); do
        container_ids+=($(docker run -itd --rm --init --name="container${i}" --cpuset-cpus=${i} --runtime=$runtime --memory=$container_mem ${container_image}))
    done

    sleep 10

    # if warmup is 1, run wokload for 120 seconds, then start tracer
    if [ "$warmup" == "1" ]; then
        for container_id in "${container_ids[@]}"; do
            docker exec -itd "$container_id" "$workload_file" $total_duration ${test_params} &
        done

        sleep 120
        echo "Warmup completed, starting tracer..."

        # start tracer after warmup
        python3 $tracer_path/klocktracer.py --time $tracer_time --runtime "${runtime}" --res-dir "${output_dir}" --lock-type "${lock}" &
        tracer_pid=$!
        sleep 10
    else
        python3 $tracer_path/klocktracer.py --time $tracer_time --runtime "${runtime}" --res-dir "${output_dir}" --lock-type "${lock}" & 
        tracer_pid=$!
        sleep 10

        for container_id in "${container_ids[@]}"; do
            docker exec -itd "$container_id" "$workload_file" $total_duration ${test_params} &
        done
    fi

    echo "Tracer PID: $tracer_pid"
    # Write sandbox and gofer PIDs to file
    for container_id in "${container_ids[@]}"
    do
        printf "Container ID: %s\n" "$container_id"
        # Get PID of the container
        sandbox_pid=$(docker inspect "$container_id" | grep Pid | head -n 1 | awk '{print $2}' | tr -d ',')
    
        # Write sandbox PID to file
    
        echo $sandbox_pid > "$output_dir/sandbox_${lock_name}_${container_id}.txt"
        # Write gofer PID to file
        
        if [ "$runtime" == "runsc-kvm" ]; then
            echo "KVM runtime"
            # Get PID of the gofer process
            gofer_pid=$(ps aux | grep "runsc-gofer" | grep "$container_id" | awk '{print $2}')
            echo $gofer_pid > "$output_dir/gofer_${lock_name}_${container_id}.txt"
        fi
        
    done

    while ps -p $tracer_pid > /dev/null 2>&1; do
        sleep 1
    done

    for container_id in "${container_ids[@]}"; do
        docker stop "$container_id"
    done
}

start_firecracker_microVM() {
    num_microVMs=$1

    # path to firecracker start script
    pushd /mydisk/firecracker-setup
    ./start-many.sh 0 $num_microVMs 1 1024 1 0 &
    popd
    # start firecracker microVM
    echo "Starting firecracker microVM"
}

trace_microVM() {
    lock=$1
    output_dir=$2
    runtime=$3
    tracer_time=$4
    num_parallel_workloads=$5

    #total_duration=600
    start_firecracker_microVM $num_parallel_workloads
    sleep 60

    lock_name=$(echo $lock | sed 's/struct //g')
    echo "Lock name: $lock_name"

    pgrep -f "firecracker" > $output_dir/${lock_name}_fc_pids.txt
    fc_pids=($(cat $output_dir/${lock_name}_fc_pids.txt))

    # if warmup is 1, run workload for 120 seconds, then start tracer
    if [ "$warmup" == "1" ]; then

        for ((j = 0; j < num_parallel_workloads; j++)); do
            FC_IP="$(printf '169.254.%s.%s' $(((4 * j + 1) / 256)) $(((4 * j + 1) % 256)))"
            ssh -o "StrictHostKeyChecking no" -i $ssh_key root@$FC_IP "$workload_file" $total_duration ${test_params} &
        done
        sleep 120

        echo "Warmup completed, starting tracer..."
        python3 $tracer_path/klocktracer.py --time $tracer_time --runtime "${runtime}" --res-dir "${output_dir}" --lock-type "${lock}" &
        tracer_pid=$!
        echo "Tracer PID: $tracer_pid"

    else

        python3 $tracer_path/klocktracer.py --time $tracer_time --runtime "${runtime}" --res-dir "${output_dir}" --lock-type "${lock}" &
        tracer_pid=$!
        echo "Tracer PID: $tracer_pid"

        sleep 10

        for ((j = 0; j < num_parallel_workloads; j++)); do
            FC_IP="$(printf '169.254.%s.%s' $(((4 * j + 1) / 256)) $(((4 * j + 1) % 256)))"
            ssh -o "StrictHostKeyChecking no" -i $ssh_key root@$FC_IP "$workload_file" $total_duration ${test_params} &
        done
    fi

    

    sleep 10

    sleep $total_duration

     while ps -p $tracer_pid > /dev/null 2>&1; do
        # Tracer is still running
        sleep 1
    done
    
    
    # kill firecracker pids
    # for pid in "${fc_pids[@]}"
    # do
	# echo $pid    
    #     kill -9 $pid
    # done
    pgrep -f "firecracker" | xargs -r kill -9

    sleep 40
}


run_funcbench() { 
    local cpu_core=$1
    local output_dir=$2
    local lock_name=$3
    FUNCBENCH_FILES_DIR="/root/funcbench_test"
   

    echo "Running funcbench on CPU core $cpu_core"
    
    pid_file="${output_dir}/${workload}_pid_${lock_name}_${cpu_core}.txt"

    echo "pid file: $pid_file"
    # Duration to run the loop (in seconds)

    # if file does not exist, create it
    if [ ! -f "$pid_file" ]; then
        touch "$pid_file"
    fi
   
    #total_duration=600  # e.g., 10 minutes

    if [ "$workload" == "model_training" ]; then
            taskset -c $cpu_core python3 "$FUNCBENCH_FILES_DIR/trasher_$i/$workload/function.py" --duration "$total_duration" --save-results 0 --out-path "$FUNCBENCH_FILES_DIR/trasher_$i/$workload" --dataset-path "$FUNCBENCH_FILES_DIR/trasher_$i/$workload/reviews20mb.csv" &
        else
            taskset -c $cpu_core python3 "$FUNCBENCH_FILES_DIR/trasher_$i/$workload/function.py" --duration "$total_duration" --save-results 0 --out-path "$FUNCBENCH_FILES_DIR/trasher_$i/$workload" &
    fi

    # Write PID to file
    echo $! >> "$pid_file"

    wait $!
    
}

trace_host() {
    lock=$1
    output_dir=$2
    runtime=$3
    tracer_time=$4
    num_parallel_workloads=$5

    lock_name=$(echo $lock | sed 's/struct //g')
    echo "Lock name: $lock_name"

    if [ "$warmup" == "1" ]; then
        echo "Warmup enabled, running workload for 120 seconds before starting tracer..."
        for i in $(seq 1 $num_parallel_workloads); do    
            run_funcbench $i $output_dir $lock_name &
        done

        sleep 120
        echo "Warmup completed, starting tracer..."

        python3 $tracer_path/klocktracer.py --time $tracer_time --runtime "${runtime}" --res-dir "${output_dir}" --lock-type "${lock}" &
        tracer_pid=$!
    else
        echo "Warmup not enabled, starting tracer immediately..."
        python3 $tracer_path/klocktracer.py --time $tracer_time --runtime "${runtime}" --res-dir "${output_dir}" --lock-type "${lock}" &
        tracer_pid=$!

        sleep 10
  
        for i in $(seq 1 $num_parallel_workloads); do      
           run_funcbench $i $output_dir $lock_name &
        done
       
    fi

    wait $tracer_pid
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

    for round in {1..3}
    do
        if [ "$warmup" == "1" ]; then
            output_dir="${base_output_dir}/traces_without_warmup_run_${round}"
        else
            output_dir="${base_output_dir}/traces_with_warmup_run_${round}"
        fi
        
        # Create the output directory if it doesn't exist
        if [ ! -d "$output_dir" ]; then
            mkdir -p "$output_dir"
        fi
        
        hostname > $output_dir/hostname.txt

        for lock in "${locks[@]}"; do
            echo "Tracing lock: $lock"

            if [ "$runtime" == "runc" ] || [ "$runtime" == "runsc-kvm" ]; then
                trace_containers "$lock" $output_dir $runtime $tracer_time $container_mem $num_parallel_workloads
            elif [ "$runtime" == "host" ]; then
                trace_host "$lock" $output_dir $runtime $tracer_time $num_parallel_workloads
            elif [ "$runtime" == "fc" ]; then
                trace_microVM "$lock" $output_dir $runtime $tracer_time $num_parallel_workloads
            fi
        done

    done
}

main
