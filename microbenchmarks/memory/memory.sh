#!/bin/bash

# to run without logging: ./script.sh arg1 arg2 arg3 arg4 arg5
# to run with logging: ./script.sh --log arg1 arg2 arg3 arg4 arg5

if [[ "$1" == "--log" ]]; then
    shift  # Remove the --log argument
    ./memory "$@" >> mem_out.log
else
    ./memory "$@"
fi