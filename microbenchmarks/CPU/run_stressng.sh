#!/bin/bash

# Usage
usage() {
  echo "Usage: $0 --stressor <name> --workers <N> [output_csv] <duration-in-seconds> [--log]"
  echo ""
  echo "Example:"
  echo "  $0 --stressor fork --workers 4 results.csv 300 --log"
  exit 1
}

# Defaults
duration=600
enable_log=0
output_file=""
stressor=""
workers=1

# Parse arguments
while [[ $# -gt 0 ]]; do
  case "$1" in
    --stressor)
      stressor="$2"
      shift 2
      ;;
    --workers)
      workers="$2"
      shift 2
      ;;
    --log)
      enable_log=1
      shift
      ;;
    *)
      if [[ "$1" =~ ^[0-9]+$ ]]; then
        duration="$1"
      else
        output_file="$1"
      fi
      shift
      ;;
  esac
done

# Validate required
if [[ -z "$stressor" ]]; then
  echo "[ERROR] --stressor is required."
  usage
fi

# Validate log
if [[ "$enable_log" -eq 1 && -z "$output_file" ]]; then
  echo "[ERROR] Logging is enabled but no output file provided."
  exit 1
fi

# Print config
echo "Stressor     : $stressor"
echo "Workers      : $workers"
echo "Output CSV   : $output_file"
echo "Duration     : $duration seconds"
echo "Logging      : $enable_log"

# CSV header
if [[ "$enable_log" -eq 1 ]]; then
  echo "timestamp,stressor,workers,bogo_ops,real_time_secs,bogo_ops_per_sec,skipped,passed,failed" > "$output_file"
fi

# Start stress loop
start_time=$(date +%s)

while true; do
  now=$(date +%s)
  elapsed=$((now - start_time))
  if [[ "$elapsed" -ge "$duration" ]]; then
    break
  fi

  timestamp=$(date '+%Y-%m-%d %H:%M:%S')

  # Run stress-ng
  stress_output=$(stress-ng --"$stressor" "$workers" --timeout 60 --verify --maximize --metrics-brief 2>&1)

  #echo "Output: $stress_output"

  if [[ "$enable_log" -eq 1 ]]; then
    # Find the metrics row for this stressor (handles both "info:" and "metrc:")
    metrics_line=$(
      printf "%s\n" "$stress_output" |
      awk -v s="$stressor" '
        $1=="stress-ng:" && ($2=="info:" || $2=="metrc:") && $4==s { print; exit }
      '
    )

    if [[ -z "$metrics_line" ]]; then
      bogo_ops=0
      real_time_secs=0
      bogo_ops_per_sec=0
    else
      # Squeeze whitespace for stable field positions
      metrics_line=$(printf "%s" "$metrics_line" | tr -s '[:space:]' ' ')
      # Fields after squeeze:
      # 1=stress-ng: 2=(info:|metrc:) 3=[PID] 4=stressor 5=bogo_ops 6=real_secs 7=usr 8=sys 9=bogo_ops/s(real) 10=bogo_ops/s(usr+sys)
      read -r _ _ _ _ bogo_ops real_time_secs _ _ bogo_ops_per_sec _ <<<"$metrics_line"

      # Fallback compute if needed
      if [[ -z "$bogo_ops_per_sec" || "$bogo_ops_per_sec" == "-" ]]; then
        if [[ -n "$bogo_ops" && -n "$real_time_secs" && "$real_time_secs" != "0" ]]; then
          bogo_ops_per_sec=$(awk -v b="$bogo_ops" -v t="$real_time_secs" 'BEGIN{printf("%.2f", b/t)}')
        else
          bogo_ops_per_sec=0
        fi
      fi
    fi

    # Summary counts (works with lines like "passed: 50: futex (50)")
    skipped=$(printf "%s\n" "$stress_output" | grep -Eo 'skipped:[[:space:]]*[0-9]+' | awk '{print $2}' | head -n1)
    passed=$( printf "%s\n" "$stress_output" | grep -Eo 'passed:[[:space:]]*[0-9]+'  | awk '{print $2}' | head -n1)
    failed=$( printf "%s\n" "$stress_output" | grep -Eo 'failed:[[:space:]]*[0-9]+'  | awk '{print $2}' | head -n1)

    # Defaults
    bogo_ops=${bogo_ops:-0}
    real_time_secs=${real_time_secs:-0}
    bogo_ops_per_sec=${bogo_ops_per_sec:-0}
    skipped=${skipped:-0}
    passed=${passed:-0}
    failed=${failed:-0}

    # Log to CSV
    echo "$timestamp,$stressor,$workers,$bogo_ops,$real_time_secs,$bogo_ops_per_sec,$skipped,$passed,$failed" >> "$output_file"
  fi



done

echo "Stress-ng $stressor stressor completed."
