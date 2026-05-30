#!/bin/bash
set -euo pipefail


docker pull shally05/mygraphanalytics
docker tag  shally05/mygraphanalytics mygraphanalytics

docker pull shally05/mydataserving
docker tag  shally05/mydataserving mydataserving

docker pull shally05/myinmemoryanalytics
docker tag  shally05/myinmemoryanalytics myinmemoryanalytics

docker pull shally05/mymediastreaming
docker tag  shally05/mymediastreaming mymediastreaming

docker pull shally05/data_caching_scaled
docker tag  shally05/data_caching_scaled data_caching_scaled

docker pull shally05/mydataanalytics
docker tag  shally05/mydataanalytics mydataanalytics
