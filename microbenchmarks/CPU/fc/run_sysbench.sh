#!/bin/bash

# Check if the number of threads is provided as an argument
if [ -z "$1" ]; then
  echo "Usage: $0 <num-threads> <num-primes> [output_file] <duration-in-seconds>"
  exit 1
fi
num_threads="$1"

# Check if the number of primes is provided as an argument
if [ -z "$2" ]; then
  echo "Number of primes not provided. Defaulting to 20000."
  num_primes=20000
else
  num_primes="$2"
fi

# Check if the output file is provided as an argument
if [ -n "$3" ] && [[ ! "$3" =~ ^[0-9]+$ ]]; then
  output_file="$3"
  shift
else
  output_file=""
fi 

# Check if duration is provided as an argument
if [ -z "$3" ]; then
  echo "Duration not provided. Defaulting to 300 seconds."
  duration=300
else
  duration="$3"
fi

# Start time of the script
start_time=$(date +%s)

# Loop until the specified duration has passed
while true; do
  # Current time
  current_time=$(date +%s)
  
  # Calculate elapsed time
  elapsed_time=$((current_time - start_time))
  
  # Check if the specified duration has passed
  if [ "$elapsed_time" -ge "$duration" ]; then
    break
  fi
  
  # Run sysbench CPU test
  # echo "Running sysbench CPU test iteration..."
  if [ -n "$output_file" ]; then
    /root/sysbench/sysbench cpu --cpu-max-prime="$num_primes" --num-threads="$num_threads" run >> "$output_file"
  else
    /root/sysbench/sysbench cpu --cpu-max-prime="$num_primes" --num-threads="$num_threads" --verbosity=0 run
  fi
  
  # Add a sleep here if you want a gap between sysbench runs
  
done

echo "Sysbench CPU test execution completed."