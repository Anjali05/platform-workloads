./stress.sh 600 runc 0 1g /mydisk/locks-access-traces/ubuntu22/runc/funcBench/cat_hyperthreading_enabled/image_processing/perf/0_trashers image_processing
sleep 60
./stress.sh 600 runc 0 1g /mydisk/locks-access-traces/ubuntu22/runc/funcBench/cat_hyperthreading_enabled/video_processing/perf/0_trashers video_processing
sleep 60
./stress.sh 600 runc 0 1g /mydisk/locks-access-traces/ubuntu22/runc/funcBench/cat_hyperthreading_enabled/model_training/perf/0_trashers model_training
sleep 60
./stress.sh 600 runc 0 1g /mydisk/locks-access-traces/ubuntu22/runc/funcBench/cat_hyperthreading_enabled/face_detection/perf/0_trashers face_detection
sleep 60
./stress.sh 600 runc 0 1g /mydisk/locks-access-traces/ubuntu22/runc/funcBench/cat_hyperthreading_enabled/rnn/perf/0_trashers rnn
sleep 60
./stress.sh 600 runc 0 1g /mydisk/locks-access-traces/ubuntu22/runc/funcBench/cat_hyperthreading_enabled/cnn/perf/0_trashers cnn
sleep 60


# run with 9 trashers
./stress.sh 6600 runc 9 1g /mydisk/locks-access-traces/ubuntu22/runc/funcBench/cat_hyperthreading_enabled/image_processing/perf/9_trashers image_processing
sleep 60
./stress.sh 6600 runc 9 1g /mydisk/locks-access-traces/ubuntu22/runc/funcBench/cat_hyperthreading_enabled/video_processing/perf/9_trashers video_processing
sleep 60
./stress.sh 6600 runc 9 1g /mydisk/locks-access-traces/ubuntu22/runc/funcBench/cat_hyperthreading_enabled/model_training/perf/9_trashers model_training
sleep 60
./stress.sh 6600 runc 9 1g /mydisk/locks-access-traces/ubuntu22/runc/funcBench/cat_hyperthreading_enabled/face_detection/perf/9_trashers face_detection
sleep 60
./stress.sh 6600 runc 9 1g /mydisk/locks-access-traces/ubuntu22/runc/funcBench/cat_hyperthreading_enabled/rnn/perf/9_trashers rnn
sleep 60
./stress.sh 6600 runc 9 1g /mydisk/locks-access-traces/ubuntu22/runc/funcBench/cat_hyperthreading_enabled/cnn/perf/9_trashers cnn
sleep 60


# do the same for runsc-kvm
./stress.sh 600 runsc-kvm 0 1g /mydisk/locks-access-traces/ubuntu22/runsc-kvm/funcBench/cat_hyperthreading_enabled/image_processing/perf/0_trashers image_processing
sleep 60
./stress.sh 600 runsc-kvm 0 1g /mydisk/locks-access-traces/ubuntu22/runsc-kvm/funcBench/cat_hyperthreading_enabled/video_processing/perf/0_trashers video_processing
sleep 60
./stress.sh 600 runsc-kvm 0 1g /mydisk/locks-access-traces/ubuntu22/runsc-kvm/funcBench/cat_hyperthreading_enabled/model_training/perf/0_trashers model_training
sleep 60
./stress.sh 600 runsc-kvm 0 1g /mydisk/locks-access-traces/ubuntu22/runsc-kvm/funcBench/cat_hyperthreading_enabled/face_detection/perf/0_trashers face_detection
sleep 60
./stress.sh 600 runsc-kvm 0 1g /mydisk/locks-access-traces/ubuntu22/runsc-kvm/funcBench/cat_hyperthreading_enabled/rnn/perf/0_trashers rnn
sleep 60
./stress.sh 600 runsc-kvm 0 1g /mydisk/locks-access-traces/ubuntu22/runsc-kvm/funcBench/cat_hyperthreading_enabled/cnn/perf/0_trashers cnn
sleep 60

# for 9 trashers
./stress.sh 6600 runsc-kvm 9 1g /mydisk/locks-access-traces/ubuntu22/runsc-kvm/funcBench/cat_hyperthreading_enabled/image_processing/perf/9_trashers image_processing
sleep 60
./stress.sh 6600 runsc-kvm 9 1g /mydisk/locks-access-traces/ubuntu22/runsc-kvm/funcBench/cat_hyperthreading_enabled/video_processing/perf/9_trashers video_processing
sleep 60
./stress.sh 6600 runsc-kvm 9 1g /mydisk/locks-access-traces/ubuntu22/runsc-kvm/funcBench/cat_hyperthreading_enabled/model_training/perf/9_trashers model_training
sleep 60
./stress.sh 6600 runsc-kvm 9 1g /mydisk/locks-access-traces/ubuntu22/runsc-kvm/funcBench/cat_hyperthreading_enabled/face_detection/perf/9_trashers face_detection
sleep 60
./stress.sh 6600 runsc-kvm 9 1g /mydisk/locks-access-traces/ubuntu22/runsc-kvm/funcBench/cat_hyperthreading_enabled/rnn/perf/9_trashers rnn
sleep 60
./stress.sh 6600 runsc-kvm 9 1g /mydisk/locks-access-traces/ubuntu22/runsc-kvm/funcBench/cat_hyperthreading_enabled/cnn/perf/9_trashers cnn
sleep 60


# do the same for fc

./stress.sh 600 fc 0 1g /mydisk/locks-access-traces/ubuntu22/fc/funcBench/cat_hyperthreading_enabled/image_processing/perf/0_trashers image_processing
sleep 60
./stress.sh 600 fc 0 1g /mydisk/locks-access-traces/ubuntu22/fc/funcBench/cat_hyperthreading_enabled/video_processing/perf/0_trashers video_processing
sleep 60
./stress.sh 600 fc 0 1g /mydisk/locks-access-traces/ubuntu22/fc/funcBench/cat_hyperthreading_enabled/model_training/perf/0_trashers model_training
sleep 60
./stress.sh 600 fc 0 1g /mydisk/locks-access-traces/ubuntu22/fc/funcBench/cat_hyperthreading_enabled/face_detection/perf/0_trashers face_detection
sleep 60
./stress.sh 600 fc 0 1g /mydisk/locks-access-traces/ubuntu22/fc/funcBench/cat_hyperthreading_enabled/rnn/perf/0_trashers rnn
sleep 60
./stress.sh 600 fc 0 1g /mydisk/locks-access-traces/ubuntu22/fc/funcBench/cat_hyperthreading_enabled/cnn/perf/0_trashers cnn
sleep 60

# for 9 trashers
./stress.sh 6600 fc 9 1g /mydisk/locks-access-traces/ubuntu22/fc/funcBench/cat_hyperthreading_enabled/image_processing/perf/9_trashers image_processing
sleep 60
./stress.sh 6600 fc 9 1g /mydisk/locks-access-traces/ubuntu22/fc/funcBench/cat_hyperthreading_enabled/video_processing/perf/9_trashers video_processing
sleep 60
./stress.sh 6600 fc 9 1g /mydisk/locks-access-traces/ubuntu22/fc/funcBench/cat_hyperthreading_enabled/model_training/perf/9_trashers model_training
sleep 60
./stress.sh 6600 fc 9 1g /mydisk/locks-access-traces/ubuntu22/fc/funcBench/cat_hyperthreading_enabled/face_detection/perf/9_trashers face_detection
sleep 60
./stress.sh 6600 fc 9 1g /mydisk/locks-access-traces/ubuntu22/fc/funcBench/cat_hyperthreading_enabled/rnn/perf/9_trashers rnn
sleep 60
./stress.sh 6600 fc 9 1g /mydisk/locks-access-traces/ubuntu22/fc/funcBench/cat_hyperthreading_enabled/cnn/perf/9_trashers cnn


# stress-ng subsystem tests
./stress_subsystem.sh fc 1g /mydisk/locks-access-traces/ubuntu22/fc/funcBench/cat_hyperthreading_enabled/image_processing/perf/stress_ng_trashers image_processing
sleep 60
./stress_subsystem.sh fc 1g /mydisk/locks-access-traces/ubuntu22/fc/funcBench/cat_hyperthreading_enabled/video_processing/perf/stress_ng_trashers video_processing
sleep 60
./stress_subsystem.sh fc 1g /mydisk/locks-access-traces/ubuntu22/fc/funcBench/cat_hyperthreading_enabled/rnn/perf/stress_ng_trashers rnn
sleep 60
./stress_subsystem.sh fc 1g /mydisk/locks-access-traces/ubuntu22/fc/funcBench/cat_hyperthreading_enabled/cnn/perf/stress_ng_trashers cnn
sleep 60
./stress_subsystem.sh fc 1g /mydisk/locks-access-traces/ubuntu22/fc/funcBench/cat_hyperthreading_enabled/face_detection/perf/stress_ng_trashers face_detection
sleep 60
./stress_subsystem.sh fc 1g /mydisk/locks-access-traces/ubuntu22/fc/funcBench/cat_hyperthreading_enabled/model_training/perf/stress_ng_trashers model_training


./stress_subsystem.sh runc 1g /mydisk/locks-access-traces/ubuntu22/runc/funcBench/cat_hyperthreading_enabled/image_processing/perf/stress_ng_trashers/worker.log image_processing
./stress_subsystem.sh runc 1g /mydisk/locks-access-traces/ubuntu22/runc/funcBench/cat_hyperthreading_enabled/video_processing/perf/stress_ng_trashers/worker.log video_processing
./stress_subsystem.sh runc 1g /mydisk/locks-access-traces/ubuntu22/runc/funcBench/cat_hyperthreading_enabled/rnn/perf/stress_ng_trashers/worker.log rnn
./stress_subsystem.sh runc 1g /mydisk/locks-access-traces/ubuntu22/runc/funcBench/cat_hyperthreading_enabled/cnn/perf/stress_ng_trashers/worker.log cnn
./stress_subsystem.sh runc 1g /mydisk/locks-access-traces/ubuntu22/runc/funcBench/cat_hyperthreading_enabled/face_detection/perf/stress_ng_trashers/worker.log face_detection
./stress_subsystem.sh runc 1g /mydisk/locks-access-traces/ubuntu22/runc/funcBench/cat_hyperthreading_enabled/model_training/perf/stress_ng_trashers/worker.log model_training


./trace_subsystem.sh fc 1g /mydisk/locks-access-traces/ubuntu22/fc/funcBench/cat_hyperthreading_enabled/image_processing/stress_ng_traces image_processing
sleep 60
./trace_subsystem.sh fc 1g /mydisk/locks-access-traces/ubuntu22/fc/funcBench/cat_hyperthreading_enabled/video_processing/stress_ng_traces video_processing
sleep 60
./trace_subsystem.sh fc 1g /mydisk/locks-access-traces/ubuntu22/fc/funcBench/cat_hyperthreading_enabled/rnn/stress_ng_traces rnn
sleep 60
./trace_subsystem.sh fc 1g /mydisk/locks-access-traces/ubuntu22/fc/funcBench/cat_hyperthreading_enabled/cnn/stress_ng_traces cnn
sleep 60
./trace_subsystem.sh fc 1g /mydisk/locks-access-traces/ubuntu22/fc/funcBench/cat_hyperthreading_enabled/face_detection/stress_ng_traces face_detection
sleep 60
./trace_subsystem.sh fc 1g /mydisk/locks-access-traces/ubuntu22/fc/funcBench/cat_hyperthreading_enabled/model_training/stress_ng_traces model_training



./trace_subsystem.sh runsc-kvm 1 1g /mydisk/locks-access-traces/ubuntu22/runsc-kvm/funcBench/cat_hyperthreading_enabled/image_processing/stress_ng_traces image_processing
sleep 60
./trace_subsystem.sh runsc-kvm 1 1g /mydisk/locks-access-traces/ubuntu22/runsc-kvm/funcBench/cat_hyperthreading_enabled/video_processing/stress_ng_traces video_processing
sleep 60
./trace_subsystem.sh runsc-kvm 1 1g /mydisk/locks-access-traces/ubuntu22/runsc-kvm/funcBench/cat_hyperthreading_enabled/model_training/stress_ng_traces model_training
sleep 60
./trace_subsystem.sh runsc-kvm 1 1g /mydisk/locks-access-traces/ubuntu22/runsc-kvm/funcBench/cat_hyperthreading_enabled/face_detection/stress_ng_traces face_detection
sleep 60
./trace_subsystem.sh runsc-kvm 1 1g /mydisk/locks-access-traces/ubuntu22/runsc-kvm/funcBench/cat_hyperthreading_enabled/rnn/stress_ng_traces rnn
sleep 60
./trace_subsystem.sh runsc-kvm 1 1g /mydisk/locks-access-traces/ubuntu22/runsc-kvm/funcBench/cat_hyperthreading_enabled/cnn/stress_ng_traces cnn
sleep 60

./trace_subsystem.sh runc 1 1g /mydisk/locks-access-traces/ubuntu22/runc/funcBench/cat_hyperthreading_enabled/image_processing/stress_ng_traces image_processing
sleep 60
./trace_subsystem.sh runc 1 1g /mydisk/locks-access-traces/ubuntu22/runc/funcBench/cat_hyperthreading_enabled/video_processing/stress_ng_traces video_processing
sleep 60
./trace_subsystem.sh runc 1 1g /mydisk/locks-access-traces/ubuntu22/runc/funcBench/cat_hyperthreading_enabled/rnn/stress_ng_traces rnn
sleep 60
./trace_subsystem.sh runc 1 1g /mydisk/locks-access-traces/ubuntu22/runc/funcBench/cat_hyperthreading_enabled/cnn/stress_ng_traces cnn
sleep 60
./trace_subsystem.sh runc 1 1g /mydisk/locks-access-traces/ubuntu22/runc/funcBench/cat_hyperthreading_enabled/face_detection/stress_ng_traces face_detection
sleep 60
./trace_subsystem.sh runc 1 1g /mydisk/locks-access-traces/ubuntu22/runc/funcBench/cat_hyperthreading_enabled/model_training/stress_ng_traces model_training




 ./stress.sh 600 runc 0 1g /mydisk/locks-access-traces/ubuntu22/runc/funcBench/cat_hyperthreading_enabled/rnn/perf_new/0_trashers rnn

sleep 60 

./stress.sh 600 runc  0 1g /mydisk/locks-access-traces/ubuntu22/runc/funcBench/cat_hyperthreading_enabled/cnn/perf_new/0_trashers cnn

sleep 60 

./stress.sh 5400 runc  7 1g /mydisk/locks-access-traces/ubuntu22/runc/funcBench/cat_hyperthreading_enabled/rnn/perf_new/7_trashers rnn

sleep 60

./stress.sh 5400 runc  7 1g /mydisk/locks-access-traces/ubuntu22/runc/funcBench/cat_hyperthreading_enabled/cnn/perf_new/7_trashers cnn

sleep 60 

 ./stress.sh 600 fc 0 1g /mydisk/locks-access-traces/ubuntu22/fc/funcBench/cat_hyperthreading_enabled/rnn/perf_new/0_trashers rnn

sleep 60 

./stress.sh 600 fc  0 1g /mydisk/locks-access-traces/ubuntu22/fc/funcBench/cat_hyperthreading_enabled/cnn/perf_new/0_trashers cnn

sleep 60 

./stress.sh 5400 fc  7 1g /mydisk/locks-access-traces/ubuntu22/fc/funcBench/cat_hyperthreading_enabled/rnn/perf_new/7_trashers rnn

sleep 60

./stress.sh 5400 fc  7 1g /mydisk/locks-access-traces/ubuntu22/fc/funcBench/cat_hyperthreading_enabled/cnn/perf_new/7_trashers cnn



./stress_subsystem.sh runsc-kvm 1g /mydisk/locks-access-traces/ubuntu22/runsc-kvm/funcBench/cat_hyperthreading_enabled/rnn/perf/stress_ng_trashers rnn
sleep 60
./stress_subsystem.sh runsc-kvm 1g /mydisk/locks-access-traces/ubuntu22/runsc-kvm/funcBench/cat_hyperthreading_enabled/cnn/perf/stress_ng_trashers cnn




./trace_subsystem.sh fc 1 1g /mydisk/locks-access-traces/ubuntu22/fc/funcBench/cat_hyperthreading_enabled/image_processing/stress_ng_traces_re_run image_processing
sleep 60
./trace_subsystem.sh fc 1 1g /mydisk/locks-access-traces/ubuntu22/fc/funcBench/cat_hyperthreading_enabled/video_processing/stress_ng_traces_re_run video_processing
sleep 60
./trace_subsystem.sh fc 1 1g /mydisk/locks-access-traces/ubuntu22/fc/funcBench/cat_hyperthreading_enabled/rnn/stress_ng_traces_re_run rnn
sleep 60
./trace_subsystem.sh fc 1 1g /mydisk/locks-access-traces/ubuntu22/fc/funcBench/cat_hyperthreading_enabled/cnn/stress_ng_traces_re_run cnn
sleep 60
./trace_subsystem.sh fc 1 1g /mydisk/locks-access-traces/ubuntu22/fc/funcBench/cat_hyperthreading_enabled/face_detection/stress_ng_traces_re_run face_detection
sleep 60
./trace_subsystem.sh fc 1 1g /mydisk/locks-access-traces/ubuntu22/fc/funcBench/cat_hyperthreading_enabled/model_training/stress_ng_traces_re_run model_training

sleep 60


./trace_subsystem.sh fc 0 1g /mydisk/locks-access-traces/ubuntu22/fc/funcBench/cat_hyperthreading_enabled/image_processing/stress_ng_traces_re_run image_processing
sleep 60
./trace_subsystem.sh fc 0 1g /mydisk/locks-access-traces/ubuntu22/fc/funcBench/cat_hyperthreading_enabled/video_processing/stress_ng_traces_re_run video_processing
sleep 60
./trace_subsystem.sh fc 0 1g /mydisk/locks-access-traces/ubuntu22/fc/funcBench/cat_hyperthreading_enabled/rnn/stress_ng_traces_re_run rnn
sleep 60
./trace_subsystem.sh fc 0 1g /mydisk/locks-access-traces/ubuntu22/fc/funcBench/cat_hyperthreading_enabled/cnn/stress_ng_traces_re_run cnn
sleep 60
./trace_subsystem.sh fc 0 1g /mydisk/locks-access-traces/ubuntu22/fc/funcBench/cat_hyperthreading_enabled/face_detection/stress_ng_traces_re_run face_detection
sleep 60
./trace_subsystem.sh fc 0 1g /mydisk/locks-access-traces/ubuntu22/fc/funcBench/cat_hyperthreading_enabled/model_training/stress_ng_traces_re_run model_training


