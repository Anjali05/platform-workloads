#!/bin/bash

# clean cache and memory
#sync; echo 3 > /proc/sys/vm/drop_caches

#execute mem micro
# /root/memory/memory $1 $2 $3 $4 $5 >> mem_out.log

if [[ "$1" == "--log" ]]; then
    shift  # Remove the --log argument
    /root/memory/memory "$@" >> mem_out.log
else
    /root/memory/memory "$@"
fi
