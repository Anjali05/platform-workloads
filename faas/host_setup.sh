#!/bin/bash

# list of funcbench tests
funcbench_tests=(image_processing video_processing model_training face_detection cnn rnn)
# funcbench_tests=(model_training)


# take template file as an input
FUNCBENCH_BASE_PATH="/root/serverless-lock-analysis/function-bench"
TOTAL_TRASHERS=$1
# runtime=$3

# Define the base directory for each process
BASE_DIR="/root/funcbench_test"

# make the base directory if it does not exist
if [ ! -d "$BASE_DIR" ]; then
  mkdir -p "$BASE_DIR"
fi

# make the work dir for worker
if [ ! -d "$BASE_DIR/worker" ]; then
  mkdir -p "$BASE_DIR/worker"
fi


for i in $(seq 1 $TOTAL_TRASHERS)
do
  # make the work dir for trasher
  if [ ! -d "$BASE_DIR/trasher_$i" ]; then
    mkdir -p "$BASE_DIR/trasher_$i"
  fi
done

copy_files() {
    funcbench_test=$1
    output_dir=$2

    # based on the funcbench test, copy the files to the relevant directories
    case $funcbench_test in
        image_processing)
            cp "$FUNCBENCH_BASE_PATH/image_processing/host/function.py" $output_dir
            cp "$FUNCBENCH_BASE_PATH/image_processing/image.jpg" $output_dir
            ;;
        video_processing)
            cp "$FUNCBENCH_BASE_PATH/video_processing/host/function.py" $output_dir
            cp "$FUNCBENCH_BASE_PATH/video_processing/SampleVideo_1280x720_10mb.mp4" $output_dir
            ;;
        model_training)
            cp "$FUNCBENCH_BASE_PATH/model_training/host/function.py" $output_dir
            cp "$FUNCBENCH_BASE_PATH/model_training/reviews20mb.csv" $output_dir
            ;;
        face_detection)
            cp "$FUNCBENCH_BASE_PATH/model_serving/face_detection/host/function.py" $output_dir
            cp "$FUNCBENCH_BASE_PATH/model_serving/face_detection/haarcascade_frontalface_default.xml" $output_dir
            cp "$FUNCBENCH_BASE_PATH/model_serving/face_detection/SampleVideo_1280x720_10mb.mp4" $output_dir
            ;;
        cnn)
            cp "$FUNCBENCH_BASE_PATH/model_serving/cnn/host/function.py" $output_dir
            cp "$FUNCBENCH_BASE_PATH/model_serving/cnn/host/squeezenet_host.py" $output_dir
            cp "$FUNCBENCH_BASE_PATH/model_serving/cnn/animal-dog.jpg" $output_dir
            cp "$FUNCBENCH_BASE_PATH/model_serving/cnn/squeezenet_weights_tf_dim_ordering_tf_kernels.h5" $output_dir
            ;;
        rnn)
            cp "$FUNCBENCH_BASE_PATH/model_serving/rnn/host/function.py" $output_dir
            cp "$FUNCBENCH_BASE_PATH/model_serving/rnn/rnn.py" $output_dir
            cp "$FUNCBENCH_BASE_PATH/model_serving/rnn/rnn_model.pth" $output_dir
            cp "$FUNCBENCH_BASE_PATH/model_serving/rnn/rnn_params.pkl" $output_dir
            ;;
        *)
            echo "Unknown funcbench test: $funcbench_test"
            exit 1
            ;;
    esac
}


# iterate over funcbench tests and create the directories under worker and trasher
for test in "${funcbench_tests[@]}"
do
  # make the work dir for worker
  if [ ! -d "$BASE_DIR/worker/$test" ]; then
    mkdir -p "$BASE_DIR/worker/$test"

 
    # copy_files $test "$BASE_DIR/worker/$test"
  fi

  echo "Copying files for $test"
  echo "$BASE_DIR/worker/$test"
  copy_files $test "$BASE_DIR/worker/$test"

  for i in $(seq 1 $TOTAL_TRASHERS)
  do
    # make the work dir for trasher
    if [ ! -d "$BASE_DIR/trasher_$i/$test" ]; then
      mkdir -p "$BASE_DIR/trasher_$i/$test"
    fi

    copy_files $test "$BASE_DIR/trasher_$i/$test"
  done
done


