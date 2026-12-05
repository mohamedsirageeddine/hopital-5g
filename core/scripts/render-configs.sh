#!/usr/bin/env bash
set -Eeuo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
ENV_FILE="$ROOT_DIR/.env"
CONFIG_DIR="$ROOT_DIR/core/config"
OUTPUT_DIR="$ROOT_DIR/core/generated"

if [[ ! -f "$ENV_FILE" ]]; then
    echo "ERROR: .env not found at $ENV_FILE"
    exit 1
fi

if ! command -v envsubst >/dev/null 2>&1; then
    echo "ERROR: envsubst is not installed."
    exit 1
fi

set -a
source "$ENV_FILE"
set +a

mapfile -t REQUIRED_VARS < <(
    grep -RhoE '\$\{[A-Z][A-Z0-9_]*\}' \
        "$CONFIG_DIR/common" "$CONFIG_DIR/slicing" "$CONFIG_DIR/noslicing" |
    sed 's/[${}]//g' | sort -u
)

for var in "${REQUIRED_VARS[@]}"; do
    if [[ -z "${!var:-}" ]]; then
        echo "ERROR: Missing or empty variable: $var"
        exit 1
    fi
done

mkdir -p "$OUTPUT_DIR/common" "$OUTPUT_DIR/slicing" "$OUTPUT_DIR/noslicing"

for file in "$CONFIG_DIR"/common/*.yaml.tpl; do
    [[ -f "$file" ]] || continue

    filename="$(basename "$file" .yaml.tpl)"

    envsubst < "$file" > "$OUTPUT_DIR/common/$filename.yaml"

    echo "Rendered: common/$filename.yaml"
done
for file in "$CONFIG_DIR"/noslicing/*.yaml.tpl; do
    [[ -f "$file" ]] || continue
    name="$(basename "$file" .tpl)"
    envsubst < "$file" > "$OUTPUT_DIR/noslicing/$name"
    echo "Rendered: noslicing/$name"
done

for file in "$CONFIG_DIR"/slicing/*.yaml.tpl; do
    [[ -f "$file" ]] || continue
    name="$(basename "$file" .tpl)"
    envsubst < "$file" > "$OUTPUT_DIR/slicing/$name"
    echo "Rendered: slicing/$name"
done

echo
echo "Configuration rendering completed successfully."
echo "Output: $OUTPUT_DIR"
