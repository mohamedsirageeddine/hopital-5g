
#!/usr/bin/env bash
set -Eeuo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
ENV_FILE="$ROOT_DIR/.env"
GENERATED="$ROOT_DIR/core/generated"
ACTIVE="$GENERATED/active"

if [[ ! -f "$ENV_FILE" ]]; then
    echo "ERROR: .env not found"
    exit 1
fi

set -a
source "$ENV_FILE"
set +a

MODE="${SLICING_MODE:-}"

if [[ "$MODE" != "on" && "$MODE" != "off" ]]; then
    echo "ERROR: SLICING_MODE must be on or off"
    exit 1
fi

mkdir -p "$ACTIVE"

if [[ "$MODE" == "on" ]]; then
    echo "Preparing SLICING mode..."

    cp "$GENERATED/common/"*.yaml "$ACTIVE/"
    cp "$GENERATED/slicing/upf1.yaml" "$ACTIVE/upf1.yaml"
    cp "$GENERATED/slicing/upf2.yaml" "$ACTIVE/upf2.yaml"

else
    echo "Preparing NO-SLICING mode..."

    cp "$GENERATED/common/"*.yaml "$ACTIVE/"
    cp "$GENERATED/noslicing/smf.yaml" "$ACTIVE/smf.yaml"
    cp "$GENERATED/noslicing/upf1.yaml" "$ACTIVE/upf1.yaml"

    rm -f "$ACTIVE/upf2.yaml"
fi

echo "Active configuration prepared: $MODE"

