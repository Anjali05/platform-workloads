#!/bin/bash

# usage
if [ -z "$1" ] || [ -z "$2" ] || [ -z "$3" ] ; then
    echo "Usage: $0 <total_microVMs> <output_dir> <ssh_key>"
    # add example
    echo "Example: $0 6 /tmp/ssh_key.pem for 5 microVMs"
    exit 1
fi


total_microVMs=$1
output_dir=$2
ssh_key=$3

# make the output directory if does not exist
if [ ! -d $output_dir ]; then
    mkdir -p $output_dir
fi


for (( j=1; j<total_microVMs; j++ )); do
   
    echo "Starting microVM cpu pair: ${cpu_pairs[j]}"
    FC_IP="$(printf '169.254.%s.%s' $(((4 * j + 1) / 256)) $(((4 * j + 1) % 256)))"
    echo "FC_IP: $FC_IP"

    scp -i $ssh_key root@$FC_IP:/root/mem_out.log $output_dir/trasher_${j}.log

    echo "Copied results from microVM cpu pair: ${cpu_pairs[j]}"
    #remove the file from the microVM
    ssh -i $ssh_key root@$FC_IP "rm /root/mem_out.log"

done

# copy frpm worker fc
FC_IP="$(printf '169.254.%s.%s' $(((4 * 0 + 1) / 256)) $(((4 * 0 + 1) % 256)))"
scp -i $ssh_key root@$FC_IP:/root/mem_out.log $output_dir/worker.log

echo "Copied results from worker fc"
#remove the file from the microVM
ssh -i $ssh_key root@$FC_IP "rm /root/mem_out.log"
