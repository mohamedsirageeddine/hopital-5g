mcc: '${MCC}'
mnc: '${MNC}'
nci: '0x000000010'
idLength: 32
tac: ${TAC}
linkIp: ${RAN_IP}
ngapIp: ${RAN_IP}
gtpIp: ${RAN_IP}
amfConfigs:
  - address: ${CORE_IP}
    port: ${AMF_NGAP_PORT}
slices:
  - sst: ${URLLC_SST}
  - sst: ${MMTC_SST}
ignoreStreamIds: true
