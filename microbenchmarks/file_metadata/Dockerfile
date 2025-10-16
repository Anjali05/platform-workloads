# Use Ubuntu 22.04 as the base image
FROM ubuntu:22.04

# Set the working directory inside the container
WORKDIR /app

# Copy the script into the container
COPY filebench /app
COPY createfiles.f /app
COPY deletefiles.f /app
COPY listdirs.f /app
COPY run_filebench.sh /app



# Set environment variables to avoid prompts during package installation
ENV DEBIAN_FRONTEND=noninteractive

# Update the package list and install fio and vim
RUN apt update && \
    apt install -y fio vim 

# make filebench dir under app
RUN mkdir -p /app/filebench_test
