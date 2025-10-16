#!/bin/bash

docker stop $(docker ps -a -q)
docker rm $(docker ps -a -f status=exited -q)
docker image rm mem_micro

make clean 
make all
docker build -t mem_micro .