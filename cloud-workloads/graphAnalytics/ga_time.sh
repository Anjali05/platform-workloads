#!/bin/bash
set -e

function show_help {
    echo "Usage: $0 <base_output_dir> <container_image> <container_mem> <runtime_duration> <num_instances> <runtime: runc, fc> <spark_driver_memory> <spark_application: pr|cc> <spark_num_iterations>"
    echo
    echo "Example: ./trace.sh /mydata/results/ spark_image 24g 1800 2 runc 8g pr 5"
}

if [[ "$1" == "--help" || "$1" == "-h" ]]; then
    show_help
    exit 0
fi

if [ "$#" -lt 9 ]; then
    echo "Error: Not enough arguments provided."
    show_help
    exit 1
fi

# Input args
base_output_dir=$1
container_image=$2
container_mem=$3
runtime_duration=$4  # unused
num_instances=$5
runtime=$6
spark_driver_memory=$7
spark_app=$8
spark_num_iterations=$9

ssh_key="/root/firecracker-setup/resources/rootfs.id_rsa"
cpu_pairs=("0-3" "4-7" "8-11" "12-15" "16-19" "20-23")

mkdir -p "$base_output_dir"

run_runc() {
    echo "Running Spark containers under $runtime"
    container_ids=()
    for i in $(seq 1 $num_instances); do
        container_ids+=($(docker run -itd --rm --init \
            --name="container${i}" \
            --cpuset-cpus=${cpu_pairs[$i-1]} \
            --runtime=$runtime \
            --memory=$container_mem \
            -e WORKLOAD_NAME=$spark_app \
            -e NUM_ITER=$spark_num_iterations \
            $container_image))
    done

    sleep 10

    for container_id in "${container_ids[@]}"; do
        echo "Running Spark job in $container_id"
        ( time docker exec -i "$container_id" /root/run_benchmark.sh \
            --driver-memory $spark_driver_memory \
            --executor-memory $spark_driver_memory ) \
            2>> "$base_output_dir/runtime_spark_${spark_app}_${container_id}.txt" &
    done

    wait

    for container_id in "${container_ids[@]}"; do
        docker stop "$container_id" || true
    done
}

start_firecracker_microVM() {
    echo "Starting Firecracker microVMs"
    pushd /root/firecracker-setup
    ./start-many.sh 0 $num_instances 1 24576 4 0 &
    popd
}

run_fc() {
    start_firecracker_microVM
    sleep 120

    for ((j = 0; j < num_instances; j++)); do
        FC_IP="$(printf '169.254.%s.%s' $(((4 * j + 1) / 256)) $(((4 * j + 1) % 256)))"
        echo "Running Spark job on Firecracker microVM $j ($FC_IP)"
        ( time ssh -o "StrictHostKeyChecking no" -i $ssh_key root@$FC_IP \
            "/opt/spark-3.3.2/bin/spark-submit \
             --class GraphAnalytics \
             --driver-memory $spark_driver_memory \
             --executor-memory $spark_driver_memory \
             /root/graph-analytics/graph-analytics-2.0.jar \
             -file=/root/graph-analytics/edges.csv \
             -app=$spark_app \
             -niter=$spark_num_iterations" ) \
             2>> "$base_output_dir/runtime_spark_fc_${spark_app}_${j}.txt" &
    done

    wait

    pgrep -f "firecracker" | xargs -r kill -9
    sleep 60
}

main() {
    echo "Runtime: $runtime"
    echo "Benchmark: $spark_app, Iterations: $spark_num_iterations"

    if [[ "$runtime" == "runc" || "$runtime" == "runsc-kvm" ]]; then
        sudo systemctl start docker
        run_runc
        sudo systemctl stop docker
        sudo systemctl stop containerd
    elif [[ "$runtime" == "fc" ]]; then
        run_fc
    else
        echo "Unsupported runtime: $runtime"
        exit 1
    fi
}

main
