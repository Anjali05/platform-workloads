#!/bin/bash

# Check if duration argument is provided
if [ -z "$1" ]; then
  echo "Usage: $0 <duration_in_seconds> [optional_parameter]"
  exit 1
fi

# Duration passed as the first argument
DURATION=$1

# save results to a file (defaults to "no" if not provided)
SAVE_RESULTS=${2:-0}

python3 function.py --duration "$DURATION" --save-results "$SAVE_RESULTS"
