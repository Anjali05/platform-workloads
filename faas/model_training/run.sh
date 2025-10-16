#!/bin/bash

# Check if duration argument is provided
if [ -z "$1" ]; then
  echo "Usage: $0 <duration_in_seconds>"
  exit 1
fi

# Duration passed as the first argument
DURATION=$1
# FILE=$2

# save results to a file (defaults to "no" if not provided)
SAVE_RESULTS=${2:-0} 

# Run the Python script with the specified duration
# python3 function.py --duration "$DURATION" --dataset_path "$FILE"

python3 function.py --duration "$DURATION" --save-results "$SAVE_RESULTS" --dataset_path "reviews20mb.csv"

