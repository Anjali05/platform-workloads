#!/bin/bash

# Ensure the script exits if any command fails
set -e

wget https://archive.apache.org/dist/spark/spark-3.3.2/spark-3.3.2-bin-hadoop3-scala2.13.tgz
tar -xzf spark-3.3.2-bin-hadoop3-scala2.13.tgz
sudo mv spark-3.3.2-bin-hadoop3-scala2.13 /opt/spark-3.3.2
