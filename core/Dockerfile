# Reuse the verified Open5GS image instead of compiling from source.
FROM ghcr.io/herlesupreeth/docker_open5gs@sha256:7c92cd60d40a3e41a2d6e211f297010851b60310a2237eb91d2501395c797766

USER root

# Install envsubst for rendering Open5GS configuration templates.
RUN apt-get update \
    && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
       gettext-base \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*

# Open5GS log directory.
RUN mkdir -p /open5gs/install/var/log/open5gs

WORKDIR /open5gs
