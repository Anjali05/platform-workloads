#!/bin/bash


# Ensure the script exits if any command fails
set -e

# ./trace.sh /mydata/locks-access-traces/host/funcBench/cat_hyperthreading_enabled/video_processing video_processing 1g 600 2 host video_processing

# sleep 60

# ./trace.sh /mydata/locks-access-traces/host/funcBench/cat_hyperthreading_enabled/model_training model_training 1g 600 2 host model_training

# sleep 60

# ./trace.sh /mydata/locks-access-traces/host/funcBench/cat_hyperthreading_enabled/face_detection face_detection 1g 600 2 host face_detection

# sleep 60

# ./trace.sh /mydata/locks-access-traces/host/funcBench/cat_hyperthreading_enabled/rnn rnn 1g 600 2 host rnn

# sleep 60

# ./trace.sh /mydata/locks-access-traces/host/funcBench/cat_hyperthreading_enabled/cnn cnn 1g 600 2 host cnn

funcBenches=("image_processing" "video_processing" "model_training" "face_detection" "rnn" "cnn")

# Define your parameters
BASE_DIR="/mydisk/locks-access-traces/ubuntu22"
WORKLOAD_DIR="funcBench/cat_hyperthreading_enabled"
MEM_SIZE="1g"
DURATION="900"
INSTANCES="2"
WARMUP="0" # Set to 1 to enable warmup

# List of runtimes to test
RUNTIMES=("host" "runc" "runsc-kvm" "fc") # "firecracker" "kata")

# stop docker daemon and containerd services is they are running
echo "Stopping docker daemon..."
sudo systemctl stop docker
echo "Stopping containerd..."
sudo systemctl stop containerd

# iterate over all runtimes
for RUNTIME in "${RUNTIMES[@]}"; do
    echo "Running trace_sysbench.sh for runtime: $RUNTIME"

    # if runtime is runc and runsc, then start docker daemon
    if [ "$RUNTIME" == "runc" ] || [ "$RUNTIME" == "runsc-kvm" ]; then
        echo "Starting docker daemon..."
        sudo systemctl start docker
    fi

    for funcBench in "${funcBenches[@]}"; do
        ./trace.sh "$WARMUP" "${BASE_DIR}/${RUNTIME}/${WORKLOAD_DIR}/${funcBench}" "$funcBench" "$MEM_SIZE" "$DURATION" "$INSTANCES" "$RUNTIME" "$funcBench"
    done

    # if runtime is runc and runsc, then stop docker daemon
    if [ "$RUNTIME" == "runc" ] || [ "$RUNTIME" == "runsc-kvm" ]; then
        echo "Stopping docker daemon..."
        sudo systemctl stop docker
    fi

    echo "Sleeping for cooldown between runs..."
    sleep 60

done


# locks=("raw_spinlock_t" "rwlock_t" "mutex" "rt_mutex" "rw_semaphore")

# for funcBench in "${funcBenches[@]}"; do
#     for lock in "${locks[@]}"; do 
#         for round in {1..3}; do
#             for pid in {1..2}; do
#                 # check if file exists
#                 if [ ! -f "/mydata/locks-access-traces/host/funcBench/cat_hyperthreading_enabled/${funcBench}/traces_run_${round}/${funcBench}_${lock}_${pid}.txt" ]; then
#                     echo "File /mydata/locks-access-traces/host/funcBench/cat_hyperthreading_enabled/${funcBench}/traces_run_${round}/${funcBench}_${lock}_${pid}.txt does not exist."
#                     continue
#                 fi
#                 mv "/mydata/locks-access-traces/host/funcBench/cat_hyperthreading_enabled/${funcBench}/traces_run_${round}/${funcBench}_${lock}_${pid}.txt"  "/mydata/locks-access-traces/host/funcBench/cat_hyperthreading_enabled/${funcBench}/traces_run_${round}/${funcBench}_pid_${lock}_${pid}.txt"
#             done
#         done
#     done
# done

