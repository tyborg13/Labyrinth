#!/bin/bash
set -euo pipefail

if [[ $# -ne 1 || -z "$1" ]]; then
    printf 'Usage: %s <output dir>\n' "$0" >&2
    exit 2
fi

mkdir -p "$1"
destination=$(cd "$1" && pwd -P)
export CRD35_OUTPUT
CRD35_OUTPUT=$(mktemp -d "$destination/crd35.XXXXXX")
export LABYRINTH_CEL_LOOK=all
repo=$(cd "$(dirname "$0")/../.." && pwd -P)
cd "$repo"

python3 tools/visual_probe_runner.py --task-id crd-35 --no-headless \
    --display-driver macos --audio-driver Dummy --expect-size 1920x1080 \
    --proof-contract tools/crd35/capture_contract.json \
    --result-manifest "$CRD35_OUTPUT/captures.json" tools/crd35/capture.gd \
    2>&1 | tee "$CRD35_OUTPUT/probe.log"
