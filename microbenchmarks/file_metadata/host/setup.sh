#!/bin/bash

# take template file as an input
cur_dir=$(pwd)
TEMPLATE_FILE=$cur_dir/$1
TOTAL_TRASHERS=$2
# runtime=$3

# Define the base directory for each process
BASE_DIR="/root/filebench_test"

# make the base directory if it does not exist
if [ ! -d "$BASE_DIR" ]; then
  mkdir -p "$BASE_DIR"
fi

# make the work dir for worker
if [ ! -d "$BASE_DIR/worker" ]; then
  mkdir -p "$BASE_DIR/worker"
fi


for i in $(seq 1 $TOTAL_TRASHERS)
do
  # make the work dir for trasher
  if [ ! -d "$BASE_DIR/trasher_$i" ]; then
    mkdir -p "$BASE_DIR/trasher_$i"
  fi
done

# change the template file for worker
sed "s|set \$dir=.*|set \$dir=${BASE_DIR}/worker|" "$TEMPLATE_FILE" > "worker.f"

# Loop through each trashers and modify the template file
for i in $(seq 1 $TOTAL_TRASHERS)
do
  # Define the specific directory path for the current process
  DIR_PATH="$BASE_DIR/trasher_$i"
  
  # Define the output filename for the modified filebench script
  OUTPUT_FILE="trasher_$i.f"

  # Use sed to replace the `path` parameter in the template file
  sed "s|set \$dir=.*|set \$dir=${DIR_PATH}|" "$TEMPLATE_FILE" > "$OUTPUT_FILE"
   # Use sed to replace the `path` parameter and the `run <number>` command

  # sed -e "s|set \$dir=.*|set \$dir=${DIR_PATH}|" \
  #     -e "s|run [0-9]\+|run $runtime|" "$TEMPLATE_FILE" > "$OUTPUT_FILE"

  echo "Modified file created for trasher_$i: $OUTPUT_FILE"
done

