#!/bin/bash

# Ensure the script exits if any command fails
set -e

# ./trace.sh /mydata/locks-access-traces/runc/funcBench/cat_hyperthreading_enabled/image_processing image_processing 1g 600 2 runc <docker_image>

# sleep 60

./trace.sh /mydata/locks-access-traces/runsc/funcBench/cat_hyperthreading_enabled/video_processing video_processing 1g 600 2 runsc-kvm video_processing

sleep 60

./trace.sh /mydata/locks-access-traces/runsc/funcBench/cat_hyperthreading_enabled/model_training model_training 1g 600 2 runsc-kvm model_training

sleep 60
./trace.sh /mydata/locks-access-traces/runsc/funcBench/cat_hyperthreading_enabled/face_detection face_detection 1g 600 2 runsc-kvm face_detection

sleep 60

./trace.sh /mydata/locks-access-traces/runsc/funcBench/cat_hyperthreading_enabled/rnn/traces_run_3 rnn 1g 600 2 runsc-kvm rnn

sleep 60

./trace.sh /mydata/locks-access-traces/runsc/funcBench/cat_hyperthreading_enabled/cnn/traces_run_3 cnn 1g 600 2 runsc-kvm cnn

sleep 60
