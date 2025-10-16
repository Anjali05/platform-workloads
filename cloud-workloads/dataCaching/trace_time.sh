#!/bin/bash

# Ensure the script exits if any command fails
set -e

# Display help message if requested
function show_help {
    echo "Usage: $0 <base_output_dir> <container_image> <container_mem> <tracer_time> <num_parallel_workloads> <runtime: host, runc, runsc-kvm, fc> <trace_warmup>"
    echo
    echo "Arguments:"
    echo "  <base_output_dir>        Directory to store output data (e.g., /mydata/results/)"
    echo "  <container_image>        Docker image to use for container"
    echo "  <container_mem>          Memory allocation for the container (e.g., 2g)"
    echo "  <tracer_time>            Duration for the tracer in seconds (e.g., 900)"
    echo "  <num_parallel_workloads> Number of parallel workloads to run (e.g., 2)"
    echo "  <runtime>                Runtime environment (host, runc, runsc-kvm, fc)"
    echo "  <trace_warmup>           Trace warm up phase (0/1)"

    echo
    echo "Example: ./trace.sh /mydata/results/ data-caching 24g 1800 2 runc 0/1"
}

# Show help if the user asks for it
if [[ "$1" == "--help" || "$1" == "-h" ]]; then
    show_help
    exit 0
fi

# Ensure the correct number of arguments
if [ "$#" -lt 7 ]; then
    echo "Error: Not enough arguments provided."
    show_help
    exit 1
fi

tracer_path="/root/serverless-lock-analysis/scripts/eBPF"
ssh_key="/root/firecracker-setup/resources/rootfs.id_rsa"

# Input arguments
base_output_dir=$1
container_image=$2
container_mem=$3
tracer_time=$4
num_parallel_workloads=$5
runtime=$6
warm_up=$7

# Verify that the base output directory exists
if [ ! -d "$base_output_dir" ]; then
    # create the directory if it doesn't exist
    mkdir -p "$base_output_dir"
    # echo "Error: Base output directory $base_output_dir does not exist."
    # exit 1
fi

# Ensure Docker is running
if ! command -v docker &> /dev/null; then
    echo "Docker is not installed or not running. Please install/start Docker."
    exit 1
fi

# Display the parsed inputs for clarity
echo "Running with the following parameters:"
echo "Base Output Directory: $base_output_dir"
echo "Container Image: $container_image"
echo "Container Memory: $container_mem"
echo "Tracer Time: $tracer_time seconds"
echo "Number of Parallel Workloads: $num_parallel_workloads"
echo "Runtime: $runtime"
echo "Trace Warmup: $warm_up"


# CPU pairs for container allocation
cpu_pairs=("0-3" "4-7")

# Tracing function for containers
trace_containers() {
    lock=$1
    output_dir=$2
    runtime=$3
    tracer_time=$4
    container_mem=$5
    num_containers=$6

    lock_name=$(echo $lock | sed 's/struct //g')
    echo "Lock name: $lock_name"

    # Validate number of containers vs available CPU pairs
    if [ $num_containers -gt ${#cpu_pairs[@]} ]; then
        echo "Error: Not enough CPU pairs for $num_containers containers."
        exit 1
    fi

    container_ids=()
    for i in $(seq 1 $num_containers); do
        echo "Creating fake mount point for server IP"
        mkdir -p "/tmp/mount_$i"
        touch "/tmp/mount_$i/docker_servers.txt"
        echo  "127.0.0.1,11211" > "/tmp/mount_$i/docker_servers.txt"
        container_ids+=($(docker run -itd --rm --init --name="container${i}" -v /tmp/mount_$i:/usr/src/memcached/memcached_client/docker_servers --cpuset-cpus=${cpu_pairs[$i-1]} --runtime=$runtime --memory=$container_mem -e MEMCACHED_THREADS=4 -e MEMCACHED_MEMORY=10240 ${container_image}))
    done

    sleep 10

   
    if  [ "$warm_up" -eq 1 ]; then # trace warmup and workload

        echo "Tracing with warmup"
        python3 $tracer_path/klocktracer.py --time $tracer_time --runtime "${runtime}" --res-dir "${output_dir}" --lock-type "${lock}" &
        tracer_pid=$!
        sleep 10

        for container_id in "${container_ids[@]}"; do
            ( time docker exec -i "$container_id" /bin/bash /warmup_run.sh & ) 2>> "$output_dir/runtime_data_cache_warmup_${lock}_${container_id}.txt"  &
        done

    fi
    
    if  [ "$warm_up" -eq 0 ]; then # do not trace warmup

        # start warmup 

        for container_id in "${container_ids[@]}"; do
            docker exec -it "$container_id" /benchmark.sh --m=W --S=28 --D=10240 --w=4 --T=1 
        done

        sleep 60

        python3 $tracer_path/klocktracer.py --time $tracer_time --runtime "${runtime}" --res-dir "${output_dir}" --lock-type "${lock}" &
        tracer_pid=$!
        sleep 10

        for container_id in "${container_ids[@]}"; do
            ( time docker exec -i  "$container_id" timeout 1200 /benchmark.sh --m="RPS" --S=28 --g=0.8 --c=100 --w=4 --T=1 --r=100000 & ) 2>> "$output_dir/runtime_data_cache_nowarmup_${lock}_${container_id}.txt"  &
        done
    fi
  


    # Write container PIDs to file
    for container_id in "${container_ids[@]}"; do
        sandbox_pid=$(docker inspect "$container_id" | grep Pid | head -n 1 | awk '{print $2}' | tr -d ',')
        echo $sandbox_pid > "$output_dir/sandbox_${lock_name}_${container_id}.txt"

        if [ "$runtime" == "runsc-kvm" ]; then
            gofer_pid=$(ps aux | grep "runsc-gofer" | grep "$container_id" | awk '{print $2}')
            echo $gofer_pid > "$output_dir/gofer_${lock_name}_${container_id}.txt"
        fi
    done

    # Wait for tracer to finish
    while ps -p $tracer_pid > /dev/null 2>&1; do
        sleep 1
    done

    # Stop containers after tracing
    for container_id in "${container_ids[@]}"; do
        docker stop "$container_id"
        sleep 120
    done

     # remove fake mount points
    for i in $(seq 1 $num_containers); do
        rm -rf "/tmp/mount_$i"
    done

}

trace_host() {
    lock=$1
    output_dir=$2
    runtime=$3
    tracer_time=$4
    num_parallel_workloads=$5


    python3 $tracer_path/klocktracer.py --time $tracer_time --runtime "${runtime}" --res-dir "${output_dir}" --lock-type "${lock}" &
    tracer_pid=$!

    sleep 10
    lock_name=$(echo $lock | sed 's/struct //g')
    echo "Lock name: $lock_name"

    for i in $(seq 1 $num_parallel_workloads); do    
       echo "TBA"
    
    done

    wait $tracer_pid
}

start_firecracker_microVM() {
    num_microVMs=$1

    # path to firecracker start script
    pushd /root/firecracker-setup
    ./start-many.sh 0 $num_microVMs 1 24576 4 0 & # start microVM with 24GB
    
    popd
    # start firecracker microVM
    echo "Starting firecracker microVM"
}

trace_microVM(){

    lock=$1
    output_dir=$2
    runtime=$3
    tracer_time=$4
    num_parallel_workloads=$5

    # path to ssh key

    # start firecracker microVM
    start_firecracker_microVM $num_parallel_workloads 
    sleep 60

    # start memcached server
    for (( j=0; j<num_parallel_workloads; j++ )); do
        # start server
	echo "Starting microVM server: ${j}"
        FC_IP="$(printf '169.254.%s.%s' $(((4 * j + 1) / 256)) $(((4 * j + 1) % 256)))"
        ssh -o "StrictHostKeyChecking no" -i $ssh_key root@$FC_IP  "/root/start_server.sh -t 8 -m 20480 -n 1024" &
    done

  
    
    # remove struct if present in the lock name
    lock_name=$(echo $lock | sed 's/struct //g')
    echo "Lock name: $lock_name"
    
    # get using pgrep and add firecracker pids to a file
    pgrep -f "firecracker" > $output_dir/${lock_name}_fc_pids.txt
 
    # store the firecracker pids in an array
    fc_pids=($(cat $output_dir/${lock_name}_fc_pids.txt))
    
    

    # warmup
    if [ "$warm_up" -eq 1 ]; then

        python3 $tracer_path/klocktracer.py --time $tracer_time --runtime "${runtime}" --res-dir "${output_dir}" --lock-type "${lock}" &
        tracer_pid=$!
        sleep 10

        # start warmup and benchmark
        for (( j=0; j<num_parallel_workloads; j++ )); do
            echo "Starting microVM warmup and benchmark: ${j}"
            FC_IP="$(printf '169.254.%s.%s' $(((4 * j + 1) / 256)) $(((4 * j + 1) % 256)))"
            echo "FC_IP: $FC_IP"
            
            ( time ssh -o  "StrictHostKeyChecking no" -i $ssh_key root@$FC_IP "/root/warmup_run.sh" )  2>> "$output_dir/runtime_data_cache_warmup_microvm_${lock}_${j}.txt" &
        done
        sleep 600

    fi

    if [ "$warm_up" -eq 0 ]; then

        # start warmup
        for (( j=0; j<num_parallel_workloads; j++ )); do
            echo "Starting microVM benchmark: ${j}"
            FC_IP="$(printf '169.254.%s.%s' $(((4 * j + 1) / 256)) $(((4 * j + 1) % 256)))"
            echo "FC_IP: $FC_IP"
            
            ssh -o "StrictHostKeyChecking no" -i $ssh_key root@$FC_IP "/root/benchmark.sh --m=W --S=28 --D=10240 --w=4 --T=1" 
        done

        python3 $tracer_path/klocktracer.py --time $tracer_time --runtime "${runtime}" --res-dir "${output_dir}" --lock-type "${lock}" &
        tracer_pid=$!
        sleep 10

        # start workload
        for (( j=0; j<num_parallel_workloads; j++ )); do
            echo "Starting microVM cpu pair: ${j}"
            FC_IP="$(printf '169.254.%s.%s' $(((4 * j + 1) / 256)) $(((4 * j + 1) % 256)))"
            echo "FC_IP: $FC_IP"
            ( time ssh -o  "StrictHostKeyChecking no" -i $ssh_key root@$FC_IP "timeout 1200 /root/benchmark.sh --m="RPS" --S=28 --g=0.8 --c=100 --w=4 --T=1 --r=100000" )  2>> "$output_dir/runtime_data_cache_nowarmup_microvm_${lock}_${j}.txt" &
        done
    fi


    # Wait for tracer to finish
    while ps -p $tracer_pid > /dev/null 2>&1; do
        sleep 1
    done
    
    
    # kill firecracker pids
    for pid in "${fc_pids[@]}"
    do
        echo "$pid"
        if kill -0 "$pid" 2>/dev/null; then
            kill -9 "$pid" || echo "Failed to kill PID $pid"
        else
            echo "PID $pid not running"
        fi
    done

    # Kill any remaining firecracker processes (if any)
    pgrep -f "firecracker" | xargs -r kill 2>/dev/null || echo "No matching firecracker processes found or already exited"

    sleep 120
  
}

# Main execution loop
main() {
    # locks=("raw_spinlock_t" "rwlock_t" "struct mutex" "struct rt_mutex" "struct rw_semaphore")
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

    for round in {1..3}; do
        output_dir="${base_output_dir}/traces_run_${round}"
        
        # Create the output directory if it doesn't exist
        if [ ! -d "$output_dir" ]; then
            mkdir -p "$output_dir"
        fi
        
        hostname > $output_dir/hostname.txt

        for lock in "${locks[@]}"; do
            echo "Tracing lock: $lock"

            case "$runtime" in
                runc|runsc-kvm)
                    trace_containers "$lock" $output_dir $runtime $tracer_time $container_mem $num_parallel_workloads
                    # docker stop $(docker ps -a -q)
                    # docker rm $(docker ps -a -f status=exited -q)
                    ;;
                host)
                    trace_host "$lock" $output_dir $runtime $tracer_time $num_parallel_workloads
                    ;;
                fc)
                    trace_microVM "$lock" $output_dir $runtime $tracer_time $num_parallel_workloads
                    ;;
                *)
                    echo "Error: Unsupported runtime $runtime"
                    exit 1
                    ;;
            esac
        done
    done
}

main
