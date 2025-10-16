#!/bin/bash

# Check if the number of forks is provided
if [ -z "$1" ]; then
  echo "Usage: $0 <num-forks> [output_csv] <duration-in-seconds> [--log]"
  exit 1
fi

num_forks=$1

# Initialize
output_file=""
duration=300  # default 5 minutes
enable_log=0

# Parse remaining arguments
shift

while [[ $# -gt 0 ]]; do
  case "$1" in
    --log)
      enable_log=1
      ;;
    *)
      if [[ "$1" =~ ^[0-9]+$ ]]; then
        duration="$1"
      else
        output_file="$1"
      fi
      ;;
  esac
  shift
done

# Print parameters
echo "Number of forks: $num_forks"
echo "Output CSV: $output_file"
echo "Duration: $duration seconds"
echo "Logging enabled: $enable_log"

# Validate output file only if logging enabled
if [ "$enable_log" -eq 1 ] && [ -z "$output_file" ]; then
  echo "Error: you must provide an output CSV file when logging is enabled."
  exit 1
fi

# Prepare CSV only if logging is enabled
if [ "$enable_log" -eq 1 ]; then
  echo "timestamp,forks,bogo_ops,real_time_secs,bogo_ops_per_sec,skipped,passed,failed" > "$output_file"
fi

# Start time
start_time=$(date +%s)

# Loop until total time has passed
while true; do
  current_time=$(date +%s)
  elapsed_time=$((current_time - start_time))

  if [ "$elapsed_time" -ge "$duration" ]; then
    break
  fi

  timestamp=$(date '+%Y-%m-%d %H:%M:%S')

  stress_output=$(stress-ng --fork "$num_forks" --timeout 60 --verify --maximize --metrics-brief 2>&1)

  # echo "$stress_output"

  if [ "$enable_log" -eq 1 ]; then
      # Correct fork line extraction
      fork_line=$(echo "$stress_output" | grep "metrc:" | grep "fork" | grep -v "stressor" | grep -v "secs")

      # Parse fields
      bogo_ops=$(echo "$fork_line" | awk '{print $5}')
      real_time_secs=$(echo "$fork_line" | awk '{print $6}')
      bogo_ops_per_sec=$(echo "$fork_line" | awk '{print $9}')

      # Extract skipped, passed, failed
      skipped=$(echo "$stress_output" | grep "skipped:" | awk '{print $5}')
      passed=$(echo "$stress_output" | grep "passed:" | awk '{print $5}' | cut -d':' -f1)
      failed=$(echo "$stress_output" | grep "failed:" | awk '{print $5}')

      # Defaults
      bogo_ops=${bogo_ops:-0}
      real_time_secs=${real_time_secs:-0}
      bogo_ops_per_sec=${bogo_ops_per_sec:-0}
      skipped=${skipped:-0}
      passed=${passed:-0}
      failed=${failed:-0}

      # Write row
      echo "$timestamp,$num_forks,$bogo_ops,$real_time_secs,$bogo_ops_per_sec,$skipped,$passed,$failed" >> "$output_file"
  fi
  
done

echo "Stress-ng fork full metrics collection completed."
