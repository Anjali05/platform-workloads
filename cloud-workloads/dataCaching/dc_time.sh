#!/bin/bash
set -e

function show_help {
    echo "Usage: $0 <base_output_dir> <container_image> <container_mem> <runtime_duration> <num_parallel_workloads> <runtime> <trace_warmup>"
    echo
    echo "Example: ./trace.sh /mydata/results/ data-caching 24g 1800 2 runc 0"
}

if [[ "$1" == "--help" || "$1" == "-h" ]]; then
    show_help
    exit 0
fi

if [ "$#" -lt 7 ]; then
    echo "Error: Not enough arguments provided."
    show_help
    exit 1
fi

# Input arguments
base_output_dir=$1
container_image=$2
container_mem=$3
runtime_duration=$4  # unused
num_parallel_workloads=$5
runtime=$6
warm_up=$7

ssh_key="/root/firecracker-setup/resources/rootfs.id_rsa"
cpu_pairs=("0-3" "4-7" "8-11" "12-15" "16-19" "20-23")

mkdir -p "$base_output_dir"

run_runc() {
    echo "Running $num_parallel_workloads container(s) with warmup=$warm_up"
    container_ids=()
    for i in $(seq 1 $num_parallel_workloads); do
        echo "Creating fake mount for container $i"
        mkdir -p "/tmp/mount_$i"
        echo "127.0.0.1,11211" > "/tmp/mount_$i/docker_servers.txt"
        container_ids+=($(docker run -itd --rm --init \
            -v /tmp/mount_$i:/usr/src/memcached/memcached_client/docker_servers \
            --name="container${i}" \
            --cpuset-cpus=${cpu_pairs[$i-1]} \
            --runtime=$runtime \
            --memory=$container_mem \
            -e MEMCACHED_THREADS=4 -e MEMCACHED_MEMORY=10240 \
            ${container_image}))
    done

    sleep 10

    if [[ "$warm_up" -eq 1 ]]; then
        for container_id in "${container_ids[@]}"; do
            echo "Running warmup in container $container_id"
            ( time docker exec -i "$container_id" /bin/bash /warmup_run.sh ) \
                2>> "$base_output_dir/runtime_data_cache_warmup_${container_id}.txt" &
        done
    else
        for container_id in "${container_ids[@]}"; do
            echo "Running warmup (no trace) in container $container_id"
            docker exec -i "$container_id" /benchmark.sh --m=W --S=28 --D=10240 --w=4 --T=1
        done

        sleep 60

        for container_id in "${container_ids[@]}"; do
            echo "Running benchmark in container $container_id"
            ( time docker exec -i "$container_id" timeout 1200 /benchmark.sh --m="RPS" --S=28 --g=0.8 --c=100 --w=4 --T=1 --r=100000 ) \
                2>> "$base_output_dir/runtime_data_cache_nowarmup_${container_id}.txt" &
        done
    fi

    wait

    for container_id in "${container_ids[@]}"; do
        docker stop "$container_id" || true
    done

    for i in $(seq 1 $num_parallel_workloads); do
        rm -rf "/tmp/mount_$i"
    done
}

start_firecracker_microVM() {
    pushd /root/firecracker-setup
    ./start-many.sh 0 $num_parallel_workloads 1 24576 4 0 &
    popd
    echo "Waiting for Firecracker microVMs to boot..."
    sleep 60
}

run_fc() {
    start_firecracker_microVM

    for ((j = 0; j < num_parallel_workloads; j++)); do
        FC_IP="$(printf '169.254.%s.%s' $(((4 * j + 1) / 256)) $(((4 * j + 1) % 256)))"
        ssh -o "StrictHostKeyChecking no" -i $ssh_key root@$FC_IP \
            "/root/start_server.sh -t 8 -m 20480 -n 1024" &
    done

    sleep 10

    if [[ "$warm_up" -eq 1 ]]; then
        for ((j = 0; j < num_parallel_workloads; j++)); do
            FC_IP="$(printf '169.254.%s.%s' $(((4 * j + 1) / 256)) $(((4 * j + 1) % 256)))"
            ( time ssh -o "StrictHostKeyChecking no" -i $ssh_key root@$FC_IP \
                "/root/warmup_run.sh" ) \
                2>> "$base_output_dir/runtime_data_cache_warmup_microvm_${j}.txt" &
        done
        sleep 600
    else
        for ((j = 0; j < num_parallel_workloads; j++)); do
            FC_IP="$(printf '169.254.%s.%s' $(((4 * j + 1) / 256)) $(((4 * j + 1) % 256)))"
            ssh -o "StrictHostKeyChecking no" -i $ssh_key root@$FC_IP \
                "/root/benchmark.sh --m=W --S=28 --D=10240 --w=4 --T=1"
        done

        for ((j = 0; j < num_parallel_workloads; j++)); do
            FC_IP="$(printf '169.254.%s.%s' $(((4 * j + 1) / 256)) $(((4 * j + 1) % 256)))"
            ( time ssh -o "StrictHostKeyChecking no" -i $ssh_key root@$FC_IP \
                "timeout 1200 /root/benchmark.sh --m=RPS --S=28 --g=0.8 --c=100 --w=4 --T=1 --r=100000" ) \
                2>> "$base_output_dir/runtime_data_cache_nowarmup_microvm_${j}.txt" &
        done
    fi

    wait

    pgrep -f "firecracker" | xargs -r kill -9
    sleep 120
}

main() {
    if [[ "$runtime" == "runc" || "$runtime" == "runsc-kvm" ]]; then
        echo "Starting Docker..."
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
