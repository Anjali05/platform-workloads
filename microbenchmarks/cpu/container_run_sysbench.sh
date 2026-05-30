#!/bin/bash

# Usage check
if [ -z "$1" ]; then
  echo "Usage: $0 <num-threads> <num-primes> <log-enabled: 0|1> <duration-in-seconds>"
  exit 1
fi

# Parameters
num_threads="$1"
num_primes="${2:-20000}"
log_enabled="${3:-0}"
duration="${4:-300}"

# Define fixed log file path
log_file="/app/cpu.log"

# If logging is enabled, open the file descriptor once
if [ "$log_enabled" -eq 1 ]; then
  exec 3>>"$log_file"
fi

# Start time
start_time=$(date +%s)

# Run until duration is reached
while true; do
  current_time=$(date +%s)
  elapsed_time=$((current_time - start_time))

  if [ "$elapsed_time" -ge "$duration" ]; then
    break
  fi

  if [ "$log_enabled" -eq 1 ]; then
    /app/sysbench cpu --cpu-max-prime="$num_primes" --threads="$num_threads" run >&3
  else
    /app/sysbench cpu --cpu-max-prime="$num_primes" --threads="$num_threads" --verbosity=0 run
  fi

  # Optional sleep if you want to add a pause between runs
  # sleep 1
done

echo "Sysbench CPU test execution completed."
