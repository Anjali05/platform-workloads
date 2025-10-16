wget https://archive.apache.org/dist/spark/spark-3.3.2/spark-3.3.2-bin-hadoop3.tgz
tar -xzf spark-3.3.2-bin-hadoop3.tgz
sudo mv spark-3.3.2-bin-hadoop3 /opt/spark-3.3.2
export SPARK_HOME=/opt/spark-3.3.2
export PATH=$SPARK_HOME/bin:$PATH



# extract file from container:

docker create --name ga-temp cloudsuite/graph-analytics
docker cp ga-temp:/root/graph-analytics-2.0.jar .
docker cp ga-temp:/root/run_benchmark.sh .
docker cp ga-temp:/root/entrypoint.sh .
docker rm ga-temp


# move dataset or use -file=

mkdir -p /data
cp ./data/twitter_rv.net /data/edges.csv

# local_runs.sh
# host/
# ├── graph-analytics-2.0.jar
# ├── run_benchmark.sh
# ├── entrypoint.sh
# ├── data/
# │   └── edges.csv

# install java if not installed
apt-get update
apt-get install openjdk-11-jdk

#!/bin/bash
export SPARK_HOME=/opt/spark-3.3.2
export INPUT_FILE=$(realpath data/edges.csv)
export WORKLOAD_NAME=pr
export NUM_ITER=10
export BENCHMARK_JAR=graph-analytics-2.0.jar

$SPARK_HOME/bin/spark-submit \
  --class GraphAnalytics \
  --driver-memory 8g \
  --executor-memory 8g \
  $BENCHMARK_JAR \
  -file=$INPUT_FILE \
  -app=$WORKLOAD_NAME \
  -niter=$NUM_ITER

  /opt/spark-3.3.2/bin/spark-submit --class GraphAnalytics --driver-memory 8g --executor-memory 8g graph-analytics-2.0.jar -file=/mydisk/graphAnalytics/twitter-data/edges.csv \
  -app=pr \
  -niter=10

