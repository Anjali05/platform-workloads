#!/bin/bash

# Check if the number of threads is provided as an argument
if [ -z "$1" ]; then
  echo "Usage: $0 <num-threads> <num-primes> [output_file] <duration-in-seconds>"
  exit 1
fi

num_threads=$1

# Check if the number of primes is provided as an argument
if [ -z "$2" ]; then
  echo "Number of primes not provided. Defaulting to 20000."
  num_primes=20000
else
  num_primes="$2"
fi

# Initialize output file and duration
output_file=""
duration=300

# Check if the third argument is a number (duration) or a file
if [[ "$3" =~ ^[0-9]+$ ]]; then
  duration="$3"
elif [ -n "$3" ]; then
  output_file="$3"
fi

# Check if a fourth argument (duration) is provided after the output file
if [ -n "$4" ]; then
  duration="$4"
fi

# Print the parameters
echo "Number of threads: $num_threads"
echo "Number of primes: $num_primes"
echo "Output file: $output_file"
echo "Duration: $duration seconds"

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
  if [ -n "$output_file" ]; then
    /app/sysbench cpu --cpu-max-prime="$num_primes" --threads="$num_threads" run >> "$output_file"
  else
    /app/sysbench cpu --cpu-max-prime="$num_primes" --threads="$num_threads" --verbosity=0 run
  fi
done

echo "Sysbench CPU test execution completed."

