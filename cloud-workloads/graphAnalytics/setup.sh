#!/bin/bash
set -e

### Configuration
SPARK_VERSION="3.1.2"
HADOOP_VERSION="3.2"
SPARK_HOME="/opt/spark"
GRAPH_BENCH_DIR="$HOME/graph-bench"
DATASET_DIR="$GRAPH_BENCH_DIR/data"
JAR_NAME="graph-analytics-2.0.jar"
DATASET_FILE="twitter_rv.net"
NUM_ITER=10
WORKLOAD="pr"  # Options: pr | cc | tc

echo "[*] Creating benchmark directory: $GRAPH_BENCH_DIR"
mkdir -p "$DATASET_DIR"

### 1. Install Spark
if [ ! -d "$SPARK_HOME" ]; then
    echo "[*] Downloading Spark $SPARK_VERSION..."
    wget -q "https://archive.apache.org/dist/spark/spark-${SPARK_VERSION}/spark-${SPARK_VERSION}-bin-hadoop${HADOOP_VERSION}.tgz"
    echo "[*] Extracting Spark..."
    sudo tar -xzf "spark-${SPARK_VERSION}-bin-hadoop${HADOOP_VERSION}.tgz" -C /opt
    sudo mv "/opt/spark-${SPARK_VERSION}-bin-hadoop${HADOOP_VERSION}" "$SPARK_HOME"
    rm "spark-${SPARK_VERSION}-bin-hadoop${HADOOP_VERSION}.tgz"
else
    echo "[*] Spark already installed at $SPARK_HOME"
fi

export PATH="$SPARK_HOME/bin:$PATH"

### 2. Pull Graph Analytics JAR
if [ ! -f "$GRAPH_BENCH_DIR/$JAR_NAME" ]; then
    echo "[*] Pulling CloudSuite Graph Analytics Docker image..."
    docker pull cloudsuite/graph-analytics
    docker create --name temp_ga_container cloudsuite/graph-analytics
    echo "[*] Extracting JAR from container..."
    docker cp temp_ga_container:/root/$JAR_NAME "$GRAPH_BENCH_DIR/$JAR_NAME"
    docker rm temp_ga_container
else
    echo "[*] Benchmark JAR already exists at $GRAPH_BENCH_DIR/$JAR_NAME"
fi

### 3. Pull Twitter Dataset
if [ ! -f "$DATASET_DIR/$DATASET_FILE" ]; then
    echo "[*] Pulling CloudSuite Twitter dataset image..."
    docker pull cloudsuite/twitter-dataset-graph
    docker create --name temp_data_container cloudsuite/twitter-dataset-graph
    echo "[*] Extracting dataset from container..."
    docker cp temp_data_container:/root/dataset/$DATASET_FILE "$DATASET_DIR/$DATASET_FILE"
    docker rm temp_data_container
else
    echo "[*] Dataset already exists at $DATASET_DIR/$DATASET_FILE"
fi

### 4. Run the benchmark
echo "[*] Running Graph Analytics benchmark on host..."
spark-submit \
  --class GraphAnalytics \
  --driver-memory 8g \
  --executor-memory 8g \
  "$GRAPH_BENCH_DIR/$JAR_NAME" \
  -file="$DATASET_DIR/$DATASET_FILE" \
  -app=$WORKLOAD \
  -niter=$NUM_ITER
