#s
res_folder=$1
total_instances=$2
initial_duration=$3
prime_nums=$4

# usage
if [ -z "$1" ] || [ -z "$2" ] || [ -z "$3" ] || [ -z "$4" ]; then
    echo "Usage: $0 <res_folder> <total_instances> <initial_duration> <prime_nums>"
    exit 1
fi

# if res_folder does not exist, create it
if [ ! -d $res_folder ]; then
    mkdir -p  $res_folder
fi


taskset -c 0 ./run_sysbench.sh 1 $prime_nums ${res_folder}/worker.log  $initial_duration &
#get pid of worker 
worker_pid=$!

#wait 10 mins 
sleep 600

# remove the first and last 10 mins from the total duration
initial_duration=$(($initial_duration - 1200))

# start trasher running the ./memory pinned to cores starting from 1 to 9 with 600 seconds interval for suration=initial_duration - 600
for i in $(seq 1 $total_instances); do
    duration=$initial_duration
    taskset -c $i ./run_sysbench.sh 1 $prime_nums ${res_folder}/trasher_${i}.log  $initial_duration &
    echo "Started trasher on core $i with time $duration"
    initial_duration=$(($initial_duration - 600))

    sleep 600
done

sleep 600

# wait for worker to finish 
wait $worker_pid
echo "Worker finished"
