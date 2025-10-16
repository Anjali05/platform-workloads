# Use Ubuntu 22.04 as the base image
FROM ubuntu:22.04

# Set the working directory inside the container
WORKDIR /app

RUN apt update  && \
     apt-get update && \
     apt install -y vim


# Copy the script into the container
COPY memory /app

# Copy the script into the container
COPY memory.sh /usr/local/bin/memory.sh

# Make the script executable
# RUN chmod +x /usr/local/bin/memory.sh


# Set the entrypoint to the script
# ENTRYPOINT ["/usr/local/bin/memory.sh"]