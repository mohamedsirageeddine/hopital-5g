
#!/usr/bin/env bash
set -Eeuo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
ENV_FILE="$ROOT_DIR/.env"
CORE_DIR="$ROOT_DIR/core"

MODE="${1:-}"

if [[ "$MODE" != "on" && "$MODE" != "off" ]]; then
    echo "Usage: $0 on|off"
    exit 1
fi

if [[ ! -f "$ENV_FILE" ]]; then
    echo "ERROR: .env not found"
    exit 1
fi

# Update SLICING_MODE in .env.
if grep -q '^SLICING_MODE=' "$ENV_FILE"; then
    sed -i "s/^SLICING_MODE=.*/SLICING_MODE=$MODE/" "$ENV_FILE"
else
    echo "SLICING_MODE=$MODE" >> "$ENV_FILE"
fi

echo "Selected mode: $MODE"

# Generate and prepare the selected configurations.
bash "$CORE_DIR/scripts/render-configs.sh"
bash "$CORE_DIR/scripts/prepare-mode.sh"

cd "$CORE_DIR"

# Ensure MongoDB is running without recreating it.
docker compose --env-file ../.env up -d mongo
echo "Waiting for MongoDB..."
for _ in $(seq 1 60); do
  docker exec mongo mongosh --quiet --eval 'db.runCommand({ping:1}).ok' >/dev/null 2>&1 && break
  sleep 1
done

# Stop Core and UPFs before changing subscriber QoS.
docker compose --env-file ../.env stop core upf1 upf2
docker compose --env-file ../.env rm -f core upf1 upf2

# Update or provision subscribers for the selected mode.
bash "$CORE_DIR/scripts/create-subscribers.sh"

# Start the appropriate services.
if [[ "$MODE" == "on" ]]; then
    echo "Starting slicing mode: UPF1 + UPF2"
    docker compose --env-file ../.env --profile slicing up -d core upf1 upf2
else
    echo "Starting no-slicing mode: UPF1 only"
    docker compose --env-file ../.env up -d core upf1
fi

echo
echo "Mode switch completed: $MODE"
docker compose --env-file ../.env ps

