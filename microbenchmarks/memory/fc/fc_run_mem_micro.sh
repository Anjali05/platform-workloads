#!/bin/bash

total_microVMs=$1
ssh_key=$2
initial_duration=$3 # 4200 for 5 trashers, 6600 for 9 trashers
output_dir=$4

shift 4
test_params="$@"

# usage
if [ -z "$1" ] || [ -z "$2" ] || [ -z "$3" ] || [ -z "$4" ]; then
    echo "Usage: $0 <total_microVMs> <ssh_key> <initial_duration> <output_dir>"
    echo "Example: ./fc_run_mem_micro.sh 0 /root/firecracker-setup/resources/rootfs.id_rsa 600 /mydisk/ubuntu22/fc/mem_micro/cat_hyperthreading_enabled/8KB_total_16GB/0_trashers 21 13 3 2"
    exit 1
fi

# create output directory
if [ ! -d $output_dir ]; then
    mkdir -p $output_dir
fi

# path to firecracker start script
pushd /root/firecracker-setup
./start-many.sh 0 $((total_microVMs + 1)) 1 18432 1 0 &
popd
# start firecracker microVM
echo "Starting firecracker microVM"

sleep 60


# start worker fc
FC_IP="$(printf '169.254.%s.%s' $(((4 * 0 + 1) / 256)) $(((4 * 0 + 1) % 256)))"
echo "FC_IP: $FC_IP"
ssh -o "StrictHostKeyChecking no" -i $ssh_key root@$FC_IP /root/memory/memory.sh --log ${test_params} $initial_duration &

# start worker fc
cpu_pairs=("0" "1" "2" "3" "4" "5" "6" "7" "8" "9")

initial_duration=$((initial_duration - 1200))

sleep 600

for (( j=1; j<=total_microVMs; j++ )); do
   
    echo "Starting microVM cpu pair: ${j}"
    FC_IP="$(printf '169.254.%s.%s' $(((4 * j + 1) / 256)) $(((4 * j + 1) % 256)))"
    echo "FC_IP: $FC_IP"
    # echo "cpu_id: $cpu_id"

    # FC_IP="$(printf '169.254.%s.%s' $(((4 * j + 1) / 256)) $(((4 * j + 1) % 256)))"
    # echo "FC_IP: $FC_IP"
    ssh -o "StrictHostKeyChecking no" -i $ssh_key root@$FC_IP  /root/memory/memory.sh --log ${test_params} $initial_duration &
    echo "Started microVM cpu pair: ${j} with initial duration: $initial_duration"
    echo "Waiting for 10 minutes before starting the next microVM..."
    initial_duration=$((initial_duration - 600))
    sleep 600
done

sleep 600

echo "All microVMs done"

sleep 600

# copy logs
FC_IP="$(printf '169.254.%s.%s' $(((4 * 0 + 1) / 256)) $(((4 * 0 + 1) % 256)))"
scp -i $ssh_key root@$FC_IP:/root/mem_out.log $output_dir/worker.log

echo "Copied results from worker fc"
#remove the file from the microVM
ssh -i $ssh_key root@$FC_IP "rm /root/mem_out.log"


for (( j=1; j<=total_microVMs; j++ )); do
   
    echo "Starting microVM cpu pair: ${j}"
    FC_IP="$(printf '169.254.%s.%s' $(((4 * j + 1) / 256)) $(((4 * j + 1) % 256)))"
    echo "FC_IP: $FC_IP"

    scp -i $ssh_key root@$FC_IP:/root/mem_out.log $output_dir/trasher_${j}.log

    echo "Copied results from microVM cpu pair: ${j}"
    #remove the file from the microVM
    ssh -i $ssh_key root@$FC_IP "rm /root/mem_out.log"

done


# stop all microVMs
killall -9 firecracker

