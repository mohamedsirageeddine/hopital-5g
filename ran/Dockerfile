FROM ubuntu:22.04 AS build
ARG UERANSIM_REF=v3.2.6
ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y --no-install-recommends \
      git make gcc g++ cmake libsctp-dev lksctp-tools iproute2 ca-certificates
RUN git clone --depth 1 --branch ${UERANSIM_REF} https://github.com/aligungr/UERANSIM /src \
 && cd /src && make -j"$(nproc)"

FROM ubuntu:22.04
ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y --no-install-recommends \
      libsctp1 iproute2 iputils-ping iperf3 jq bc python3 gettext-base \
      tcpdump procps net-tools \
 && rm -rf /var/lib/apt/lists/*
COPY --from=build /src/build/ /opt/ueransim/
ENV PATH=/opt/ueransim:$PATH
COPY config/ /opt/ran/
COPY *.sh /usr/local/bin/
RUN sed -i 's#LD_PRELOAD=./libdevbnd.so#LD_PRELOAD=/opt/ueransim/libdevbnd.so#' /opt/ueransim/nr-binder \
 && chmod +x /usr/local/bin/*.sh /opt/ueransim/nr-binder \
 && test -x /opt/ueransim/nr-binder \
 && test -e /opt/ueransim/nr-ue \
 && test -e /opt/ueransim/nr-gnb \
 && test -e /opt/ueransim/libdevbnd.so
ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]