logger:
  file:
    path: /open5gs/install/var/log/open5gs/upf.log

global:
  max:
    ue: 1024

upf:
  pfcp:
    server:
      - address: ${UPF2_IP}
    client:
      smf:
        - address: ${CORE_IP}
  gtpu:
    server:
      - address: ${UPF2_IP}
  session:
    - subnet: ${MMTC_SUBNET}
      gateway: ${MMTC_GW}
      dnn: ${MMTC_DNN}
      dev: ogstun
  metrics:
    server:
      - address: ${UPF2_IP}
        port: ${UPF2_METRICS_PORT}
