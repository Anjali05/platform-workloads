# Use Ubuntu 22.04 as the base image
FROM ubuntu:22.04

# Set the working directory inside the container
WORKDIR /app

RUN apt update  && \
    apt-get update && \
    #apt install -y sysbench && \
    apt install -y vim 

# Copy sysbench  into the container
COPY sysbench /app/

# Copy the script into the container
COPY container_run_sysbench.sh /app/run_sysbench.sh

# Make the script executable
RUN chmod +x /app/run_sysbench.sh

# Set the entrypoint to the script
# ENTRYPOINT ["/usr/local/bin/sysbench.sh"]
