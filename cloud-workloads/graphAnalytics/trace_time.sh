#!/bin/bash

# command used: ./trace.sh /mydisk/locks-access-traces/ubuntu22/fc/cloud-workloads/cat_hyperthreading_enabled/graph-analytics-pr/2_instances graph-analytics 24g 1800 2 fc 8g pr 3
# Ensure the script exits if any command fails
set -e

# Display help message if requested
function show_help {
    echo "Usage: $0 <base_output_dir> <container_image> <container_mem> <tracer_time> <num_parallel_workloads> <runtime: host, runc, runsc-kvm, fc> <spark_driver_memory> <spark_application (pr, cc)> <spark_num_iterations> [additional_params...]"
    echo
    echo "Arguments:"
    echo "  <base_output_dir>        Directory to store output data (e.g., /mydata/results/)"
    echo "  <container_image>        Docker image to use for container"
    echo "  <container_mem>          Memory allocation for the container (e.g., 2g)"
    echo "  <tracer_time>            Duration for the tracer in seconds (e.g., 900)"
    echo "  <num_parallel_workloads> Number of parallel workloads to run (e.g., 2)"
    echo "  <runtime>                Runtime environment (host, runc, runsc-kvm, fc)"
    echo "  <spark_driver_memory>    Memory allocation for Spark driver (e.g., 1g)"
    echo "  <spark_application>      Spark application to run (pr, cc)"
    echo "  <spark_num_iterations>   Number of iterations for the Spark application (e.g., 100)"
    echo "  [additional_params...]   Optional additional parameters for the test"
    echo
    echo "Example: ./trace.sh /mydata/results/ graph_analytics 24g 900 2 runc 8g pr 5"
}

# Show help if the user asks for it
if [[ "$1" == "--help" || "$1" == "-h" ]]; then
    show_help
    exit 0
fi

# Ensure the correct number of arguments
if [ "$#" -lt 9 ]; then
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
spark_driver_memory=$7
spark_application=$8
spark_num_iterations=$9
shift 9
test_params="${@:-}"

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
echo "Spark Driver Memory: $spark_driver_memory"
echo "Spark Application: $spark_application"
echo "Spark Number of Iterations: $spark_num_iterations"
echo "Additional Parameters: $test_params"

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
        container_ids+=($(docker run -itd --rm --init --name="container${i}" --cpuset-cpus=${cpu_pairs[$i-1]} --runtime=$runtime --memory=$container_mem -e WORKLOAD_NAME=${spark_application} -e NUM_ITER=${spark_num_iterations} ${container_image}))
    done

    sleep 10

    python3 $tracer_path/klocktracer.py --time $tracer_time --runtime "${runtime}" --res-dir "${output_dir}" --lock-type "${lock}" &
    tracer_pid=$!
    sleep 10

    for container_id in "${container_ids[@]}"; do
        ( time docker exec -i "$container_id" /root/run_benchmark.sh --driver-memory ${spark_driver_memory} --executor-memory ${spark_driver_memory} & ) 2>> "$output_dir/runtime_ga_${lock}_${container_id}.txt"  &
    done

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
        
        # TBD: Add the workload command here
        /opt/spark-3.3.2/bin/spark-submit --class GraphAnalytics --driver-memory 8g --executor-memory 8g graph-analytics-2.0.jar -file=/mydisk/graphAnalytics/twitter-data/edges.csv   -app=cc  &
    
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
    sleep 120

    # start tracer
    python3 $tracer_path/klocktracer.py --time $tracer_time --runtime "${runtime}" --res-dir "${output_dir}" --lock-type "${lock}" &
    tracer_pid=$!

    sleep 10
    
    # remove struct if present in the lock name
    lock_name=$(echo $lock | sed 's/struct //g')
    echo "Lock name: $lock_name"
    
    # get using pgrep and add firecracker pids to a file
    pgrep -f "firecracker" > $output_dir/${lock_name}_fc_pids.txt
 
    # store the firecracker pids in an array
    fc_pids=($(cat $output_dir/${lock_name}_fc_pids.txt))
    

    # start the workload

    for (( j=0; j<num_parallel_workloads; j++ )); do
        # run_sysbench $j $output_dir $lock_name &
       echo "Starting microVM cpu pair: ${j}"
       FC_IP="$(printf '169.254.%s.%s' $(((4 * j + 1) / 256)) $(((4 * j + 1) % 256)))"
       echo "FC_IP: $FC_IP"
       ( time ssh -o "StrictHostKeyChecking no" -i $ssh_key root@$FC_IP "/opt/spark-3.3.2/bin/spark-submit --class GraphAnalytics --driver-memory ${spark_driver_memory}  --executor-memory ${spark_driver_memory}  /root/graph-analytics/graph-analytics-2.0.jar -file=/root/graph-analytics/edges.csv   -app=${spark_application}  -niter=${spark_num_iterations}" ) 2>> "$output_dir/runtime_ga_microvm_${lock}_${j}.txt"  &
    done

     # Wait for tracer to finish
    while ps -p $tracer_pid > /dev/null 2>&1; do
        sleep 1
    done
    
    
    # kill firecracker pids
    for pid in "${fc_pids[@]}"
    do
	echo $pid    
        kill -9 $pid
    done

    pgrep -f "firecracker" | xargs -r kill

    sleep 120
    # stop firecracker microVM
    #killall firecracker

    #sleep 10
  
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

    for round in {1..1}; do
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
