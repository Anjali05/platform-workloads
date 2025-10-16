#!/bin/bash

# Check if the configuration file is provided as an argument
if [ -z "$1" ]; then
  echo "Usage: $0 <config-file> [output_file] [duration-in-seconds]"
  exit 1
fi

# Assign the config file to a variable
config_file=$1

# Check if the second argument is a number (duration) or an output file
if [ -n "$2" ] && [[ ! "$2" =~ ^[0-9]+$ ]]; then
  output_file="$2"
  write_output=true
  shift  # Move to the next argument so $3 becomes $2
else
  output_file=""
  write_output=false
fi 

# Check if duration is provided, otherwise default
if [ -z "$2" ]; then
  duration=300
else
  duration="$2"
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
  
  # Run the tool with the config file
  if [ "$write_output" = true ]; then
    /app/filebench -f "$config_file" >> "$output_file"
  else
    /app/filebench -f "$config_file"
  fi
  
  # Optional sleep to add a gap between runs (e.g., sleep 5)
  # sleep 5
done

echo "Execution completed."
