logger:
  file:
    path: /open5gs/install/var/log/open5gs/upf.log

global:
  max:
    ue: 1024

upf:
  pfcp:
    server:
      - address: ${UPF1_IP}
    client:
      smf:
        - address: ${CORE_IP}
  gtpu:
    server:
      - address: ${UPF1_IP}
  session:
    - subnet: ${URLLC_SUBNET}
      gateway: ${URLLC_GW}
      dnn: ${URLLC_DNN}
      dev: ogstun
  metrics:
    server:
      - address: ${UPF1_IP}
        port: ${UPF1_METRICS_PORT}
