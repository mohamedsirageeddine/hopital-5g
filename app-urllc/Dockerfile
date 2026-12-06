FROM alpine:3.20

RUN apk add --no-cache bash iperf3 iproute2

COPY entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod +x /usr/local/bin/entrypoint.sh

EXPOSE 5201/tcp 5201/udp 5202/tcp 5202/udp 5203/tcp 5203/udp

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
