#!/bin/bash

total_microVMs=$1
ssh_key=$2
prime_nums=$3
initial_duration=$4 # 4200 for 5 trashers, 6600 for 9 trashers
output_dir=$5


# usage
if [ -z "$1" ] || [ -z "$2" ] || [ -z "$3" ] || [ -z "$4" ] || [ -z "$5" ]; then
    echo "Usage: $0 <total_microVMs> <ssh_key> <prime_nums> <initial_duration> <output_dir>"
    echo "Example: ./fc_sysbench.sh 0 /root/firecracker-setup/resources/rootfs.id_rsa 20000 600 /mydisk/locks-access-traces/fc/sysbench/perf/0_trashers"
    exit 1
fi

# create output directory
if [ ! -d $output_dir ]; then
    mkdir -p $output_dir
fi

# start Firecracker VMs
# path to firecracker start script
pushd /root/firecracker-setup
./start-many.sh 0 $((total_microVMs + 1)) 1 1024 1 0 &
popd
# start firecracker microVM
echo "Starting firecracker microVM"

sleep 60

# start worker fc
FC_IP="$(printf '169.254.%s.%s' $(((4 * 0 + 1) / 256)) $(((4 * 0 + 1) % 256)))"
echo "FC_IP: $FC_IP"
ssh -o "StrictHostKeyChecking no" -i $ssh_key root@$FC_IP /root/sysbench/run_sysbench.sh 1 $prime_nums /root/sysbench/cpu.log $initial_duration &

echo "Started worker fc with initial duration: $initial_duration"

initial_duration=$((initial_duration - 1200))

sleep 600

for (( j=1; j<=total_microVMs; j++ )); do
   
    echo "Starting microVM cpu pair: ${j}"
    FC_IP="$(printf '169.254.%s.%s' $(((4 * j + 1) / 256)) $(((4 * j + 1) % 256)))"
    echo "FC_IP: $FC_IP"
    # cpu_id=${cpu_pairs[j]}
    # echo "cpu_id: $cpu_id"

    # FC_IP="$(printf '169.254.%s.%s' $(((4 * j + 1) / 256)) $(((4 * j + 1) % 256)))"
    # echo "FC_IP: $FC_IP"
    ssh -o "StrictHostKeyChecking no" -i $ssh_key root@$FC_IP /root/sysbench/run_sysbench.sh 1 $prime_nums /root/sysbench/cpu.log $initial_duration  &
    echo "Started microVM with initial duration: $initial_duration"
    echo "Waiting for 10 minutes before starting the next microVM..."
    initial_duration=$((initial_duration - 600))
    sleep 600
done

sleep 600

echo "All microVMs done" 


# copy results
for (( j=1; j<=total_microVMs; j++ )); do
   
    echo "Starting microVM cpu pair: ${j}"
    FC_IP="$(printf '169.254.%s.%s' $(((4 * j + 1) / 256)) $(((4 * j + 1) % 256)))"
    echo "FC_IP: $FC_IP"

    scp -i $ssh_key root@$FC_IP:/root/sysbench/cpu.log $output_dir/trasher_${j}.log

    #remove the file from the microVM
    ssh -i $ssh_key root@$FC_IP "rm /root/sysbench/cpu.log"

done

# copy frpm worker fc
FC_IP="$(printf '169.254.%s.%s' $(((4 * 0 + 1) / 256)) $(((4 * 0 + 1) % 256)))"
scp -i $ssh_key root@$FC_IP:/root/sysbench/cpu.log $output_dir/worker.log

echo "Copied results from worker fc"
#remove the file from the microVM
ssh -i $ssh_key root@$FC_IP "rm /root/sysbench/cpu.log"

sleep 60

# stop all microVMs
killall -9 firecracker