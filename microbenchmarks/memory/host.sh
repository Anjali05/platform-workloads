#!/bin/bash

# Clear PageCache, Dentries, and Inodes before starting 
#sync; echo 3 > /proc/sys/vm/drop_caches

res_folder=$1
total_instances=$2
total_mmap_size=$3
alloc_size=$4
initial_duration=$5

#usage
if [ $# -ne 5 ]; then
    echo "Usage: $0 <res_folder> <total_instances> <total_mmap_size> <alloc_size> <initial_duration>"
    exit 1
fi

# if res_folder does not exist, create it
if [ ! -d $res_folder ]; then
    mkdir -p $res_folder
fi

#start worker on cpu 0
taskset -c 0 ./memory $total_mmap_size $alloc_size 3 2 $initial_duration > ${res_folder}/worker.log &
#get pid of worker 
worker_pid=$!

#wait 10 mins 
sleep 600

# remove the first and last 10 mins from the total duration
initial_duration=$(($initial_duration - 1200))

# start trasher running the ./memory pinned to cores starting from 1 to 9 with 600 seconds interval for suration=initial_duration - 600
for i in $(seq 1 $total_instances); do
    duration=$initial_duration
    taskset -c $i ./memory $total_mmap_size $alloc_size 3 2 $duration > ${res_folder}/trasher_${i}.log &
    echo "Started trasher on core $i with time $duration"
    initial_duration=$(($initial_duration - 600))

    sleep 600
done

sleep 600

# wait for worker to finish 
wait $worker_pid
echo "Worker finished"


