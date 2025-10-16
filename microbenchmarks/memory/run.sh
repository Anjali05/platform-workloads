#!/bin/bash


./stress_memory.sh 600 0 runsc-kvm 18g /mydisk/locks-access-traces/ubuntu22/runsc-kvm/mem_micro/cat_hyperthreading_enabled/8KB_total_16GB/perf/0_trashers 21 13 3 2

sleep 120

./stress_memory.sh 6600 9 runsc-kvm 18g /mydisk/locks-access-traces/ubuntu22/runsc-kvm/mem_micro/cat_hyperthreading_enabled/8KB_total_16GB/perf/9_trashers 21 13 3 2

sleep 120

./stress_memory.sh 600 0 runc 18g /mydisk/locks-access-traces/ubuntu22/runc/mem_micro/cat_hyperthreading_enabled/1MB_total_16GB/perf/0_trashers 14 20 3 2

sleep 120

./stress_memory.sh 6600 9 runc 18g /mydisk/locks-access-traces/ubuntu22/runc/mem_micro/cat_hyperthreading_enabled/1MB_total_16GB/perf/9_trashers 14 20 3 2

sleep 120

./stress_memory.sh 600 0 runsc-kvm 18g /mydisk/locks-access-traces/ubuntu22/runsc-kvm/mem_micro/cat_hyperthreading_enabled/1MB_total_16GB/perf/0_trashers 14 20 3 2

sleep 120

./stress_memory.sh 6600 9 runsc-kvm 18g /mydisk/locks-access-traces/ubuntu22/runsc-kvm/mem_micro/cat_hyperthreading_enabled/1MB_total_16GB/perf/9_trashers 14 20 3 2



./fc_run_mem_micro.sh 0 /mydisk/firecracker-setup/resources/rootfs.id_rsa 600 /mydisk/ubuntu22/fc/mem_micro/cat_hyperthreading_enabled/8KB_total_16GB/perf/0_trashers 21 13 3 2

sleep 60

./fc_run_mem_micro.sh 9 /mydisk/firecracker-setup/resources/rootfs.id_rsa 6600 /mydisk/ubuntu22/fc/mem_micro/cat_hyperthreading_enabled/8KB_total_16GB/perf/9_trashers 21 13 3 2
sleep 60

./fc_run_mem_micro.sh 0 /mydisk/firecracker-setup/resources/rootfs.id_rsa 600 /mydisk/ubuntu22/fc/mem_micro/cat_hyperthreading_enabled/1MB_total_16GB/perf/0_trashers 14 20 3 2
sleep 60

./fc_run_mem_micro.sh 9 /mydisk/firecracker-setup/resources/rootfs.id_rsa 6600 /mydisk/ubuntu22/fc/mem_micro/cat_hyperthreading_enabled/1MB_total_16GB/perf/9_trashers 14 20 3 2
