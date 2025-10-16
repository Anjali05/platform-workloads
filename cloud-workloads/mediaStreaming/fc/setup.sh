apt-get update -y \
  && apt-get install -y --no-install-recommends nginx openssl \
  && rm -rf /var/lib/apt/lists/*



#####client
apt-get update \
    && apt-get install -y --no-install-recommends \
    bc \
    build-essential \
    libssl-dev \
    && rm -rf /var/lib/apt/lists/*

