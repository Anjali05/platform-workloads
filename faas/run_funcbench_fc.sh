#!/bin/bash

# Ensure the script exits if any command fails
set -e

# add a loop for the different runs of the function benchmarks
./trace.sh /mydisk/locks-access-traces/ubuntu22/fc/funcBench/cat_hyperthreading_enabled/image_processing image_processing 1g 900 2 fc image_processing

sleep 60

./trace.sh /mydisk/locks-access-traces/ubuntu22/fc/funcBench/cat_hyperthreading_enabled/video_processing video_processing 1g 900 2 fc video_processing

sleep 60

./trace.sh /mydisk/locks-access-traces/ubuntu22/fc/funcBench/cat_hyperthreading_enabled/model_training model_training 1g 900 2 fc model_training

sleep 60

./trace.sh /mydisk/locks-access-traces/ubuntu22/fc/funcBench/cat_hyperthreading_enabled/face_detection face_detection 1g 900 2 fc face_detection

sleep 60

./trace.sh /mydisk/locks-access-traces/ubuntu22/fc/funcBench/cat_hyperthreading_enabled/rnn rnn 1g 900 2 fc rnn

sleep 60

./trace.sh /mydisk/locks-access-traces/ubuntu22/fc/funcBench/cat_hyperthreading_enabled/cnn cnn 1g 900 2 fc cnn

sleep 60
