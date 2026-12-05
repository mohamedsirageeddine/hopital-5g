
#!/usr/bin/env bash
set -Eeuo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
ENV_FILE="$ROOT_DIR/.env"

if [[ ! -f "$ENV_FILE" ]]; then
    echo "ERROR: .env not found"
    exit 1
fi

set -a
source "$ENV_FILE"
set +a

required_vars=(
    MONGO_IP MCC MNC
    URLLC_SST MMTC_SST
    URLLC_DNN MMTC_DNN
    URLLC_5QI MMTC_5QI
    IMSI_URLLC_START N_URLLC
    IMSI_MMTC_START N_MMTC
    KEY OPC SLICING_MODE
)

for var in "${required_vars[@]}"; do
    if [[ -z "${!var:-}" ]]; then
        echo "ERROR: Missing $var in .env"
        exit 1
    fi
done

if [[ "$SLICING_MODE" == "on" ]]; then
    EFFECTIVE_URLLC_5QI="$URLLC_5QI"
elif [[ "$SLICING_MODE" == "off" ]]; then
    EFFECTIVE_URLLC_5QI=9
else
    echo "ERROR: SLICING_MODE must be on or off"
    exit 1
fi

[[ "$KEY" =~ ^[[:xdigit:]]{32}$ ]] || {
    echo "ERROR: Invalid KEY format"
    exit 1
}

[[ "$OPC" =~ ^[[:xdigit:]]{32}$ ]] || {
    echo "ERROR: Invalid OPC format"
    exit 1
}

for var in MCC MNC URLLC_SST MMTC_SST URLLC_5QI MMTC_5QI \
           IMSI_URLLC_START N_URLLC IMSI_MMTC_START N_MMTC; do
    [[ "${!var}" =~ ^[0-9]+$ ]] || {
        echo "ERROR: Invalid numeric value for $var"
        exit 1
    }
done

[[ ${#IMSI_URLLC_START} -eq 15 && ${#IMSI_MMTC_START} -eq 15 ]] || {
    echo "ERROR: IMSI must contain 15 digits"
    exit 1
}

if (( 10#$N_URLLC < 1 || 10#$N_MMTC < 1 )); then
    echo "ERROR: Subscriber counts must be positive"
    exit 1
fi

export SUBSCRIBER_KEY="$KEY"
export SUBSCRIBER_OPC="$OPC"

docker exec \
    -e SUBSCRIBER_KEY \
    -e SUBSCRIBER_OPC \
    -e IMSI_URLLC_START="$IMSI_URLLC_START" \
    -e N_URLLC="$N_URLLC" \
    -e IMSI_MMTC_START="$IMSI_MMTC_START" \
    -e N_MMTC="$N_MMTC" \
    -e URLLC_SST="$URLLC_SST" \
    -e MMTC_SST="$MMTC_SST" \
    -e URLLC_DNN="$URLLC_DNN" \
    -e MMTC_DNN="$MMTC_DNN" \
    -e URLLC_5QI="$EFFECTIVE_URLLC_5QI" \
    -e MMTC_5QI="$MMTC_5QI" \
    mongo mongosh --quiet --eval '

const db5g = db.getSiblingDB("open5gs");
const col = db5g.getCollection("subscribers");

const key = process.env.SUBSCRIBER_KEY;
const opc = process.env.SUBSCRIBER_OPC;

function makeSubscriber(imsi, sst, dnn, fiveQi, arp) {
    const ambr = {
        downlink: { value: NumberInt(1000000000), unit: NumberInt(0) },
        uplink:   { value: NumberInt(1000000000), unit: NumberInt(0) }
    };

    return {
        _id: new ObjectId(),
        schema_version: NumberInt(1),
        imsi: imsi,
        msisdn: [],
        imeisv: [],
        mme_host: [],
        mm_realm: [],
        purge_flag: [],
        slice: [{
            _id: new ObjectId(),
            sst: NumberInt(sst),
            default_indicator: true,
            session: [{
                _id: new ObjectId(),
                name: dnn,
                type: NumberInt(1),
                qos: {
                    index: NumberInt(fiveQi),
                    arp: {
                        priority_level: NumberInt(arp),
                        pre_emption_capability: NumberInt(1),
                        pre_emption_vulnerability: NumberInt(1)
                    }
                },
                ambr: ambr,
                pcc_rule: []
            }]
        }],
        security: {
            k: key,
            op: null,
            opc: opc,
            amf: "8000"
        },
        ambr: ambr,
        access_restriction_data: 32,
        network_access_mode: 0,
        subscriber_status: 0,
        operator_determined_barring: 0,
        subscribed_rau_tau_timer: 12,
        __v: 0
    };
}

function provision(start, count, sst, dnn, fiveQi, arp, label) {
    let inserted = 0;
    let updated = 0;

    for (let i = 0; i < Number(count); i++) {
        const imsi = (BigInt(start) + BigInt(i)).toString();
        const existing = col.findOne({ imsi: imsi });

        if (existing) {
            col.updateOne(
                { imsi: imsi },
                {
                    $set: {
                        "slice.0.session.0.qos.index": NumberInt(fiveQi)
                    }
                }
            );
            updated++;
        } else {
            col.insertOne(makeSubscriber(imsi, sst, dnn, fiveQi, arp));
            inserted++;
        }
    }

    print(`${label}: inserted=${inserted}, updated=${updated}, 5QI=${fiveQi}`);
}

provision(
    process.env.IMSI_URLLC_START,
    process.env.N_URLLC,
    process.env.URLLC_SST,
    process.env.URLLC_DNN,
    process.env.URLLC_5QI,
    1,
    "URLLC"
);

provision(
    process.env.IMSI_MMTC_START,
    process.env.N_MMTC,
    process.env.MMTC_SST,
    process.env.MMTC_DNN,
    process.env.MMTC_5QI,
    10,
    "mMTC"
);

print("Total subscribers: " + col.countDocuments());
'

unset SUBSCRIBER_KEY SUBSCRIBER_OPC

