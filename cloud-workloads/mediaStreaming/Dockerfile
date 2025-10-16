FROM cloudsuite/base-os:ubuntu

RUN apt-get update -y \
  && apt-get install -y --no-install-recommends nginx openssl \
  && rm -rf /var/lib/apt/lists/*

# Increase the open file limit
COPY server/files/limits.conf.append /tmp/
RUN cat /tmp/limits.conf.append >> /etc/security/limits.conf

COPY server/files/nginx.location.append /tmp/
RUN cat /tmp/nginx.location.append > /etc/nginx/sites-available/default

COPY server/files/HTMLWebPlayer /usr/share/nginx/html/HTMLWebPlayer

# Update nginx to serve /videos
#RUN sed -i 's|/usr/share/nginx/html|/videos|g' /etc/nginx/sites-available/default

COPY server/entrypoint.sh /etc/server_entrypoint.sh
RUN chown root:root /etc/server_entrypoint.sh
RUN chmod 700 /etc/server_entrypoint.sh


#####client
RUN apt-get update \
    && apt-get install -y --no-install-recommends \
    bc \
    build-essential \
    libssl-dev \
    && rm -rf /var/lib/apt/lists/*

COPY client/files /root/
RUN set -x \
    && mkdir -p /root/build \
    && cd /root/build \
    && /root/videoperf/configure \
    && make \
    && make install

RUN chmod +x /root/docker-entrypoint.sh

RUN rm -rf /output && mkdir -p /output

COPY videos /videos


ENTRYPOINT ["/etc/server_entrypoint.sh"]

#client
