


HADOOP_VERSION=2.10.2
HADOOP_HOME=/mnt/opt/hadoop-${HADOOP_VERSION}
HADOOP_CONF_DIR=${HADOOP_HOME}/etc/hadoop
HADOOP_LOG_DIR=${HADOOP_HOME}/logs
HADOOP_YARN_HOME=${HADOOP_HOME}


cp ../../commons/hadoop/2.10.2/files/*.xml.template ${HADOOP_CONF_DIR}/
cp ../../commons/hadoop/2.10.2/files/hadoop-start.py ../../commons/hadoop/2.10.2/files/entrypoint.sh ../../commons/hadoop/2.10.2/files/example_benchmark.sh /mnt/root/
chmod +x /mnt/root/entrypoint.sh /mnt/root/example_benchmark.sh /mnt/root/hadoop-start.py