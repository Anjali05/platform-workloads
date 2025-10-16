# Use Ubuntu 22.04 as the base image
FROM ubuntu:22.04

# Set the working directory in the container
WORKDIR /app

# Install Python3, pip, and other required tools
RUN apt-get update && apt-get install -y \
    python3 \
    python3-pip \
    python3-dev \
    build-essential \
    && rm -rf /var/lib/apt/lists/*

# Copy everything to the working directory
COPY . /app

# Upgrade pip and install dependencies
RUN pip3 install --upgrade pip && \
    pip3 install --no-cache-dir -r requirements.txt && \
    ln -sf /usr/bin/python3 /usr/local/bin/python

# Install the current project in editable mode
RUN pip3 install -e .
