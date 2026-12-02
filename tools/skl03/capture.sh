#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 1 ]]; then
    echo "Usage: tools/skl03/capture.sh <new-output-directory>" >&2
    exit 2
fi
mkdir -p "$1"
out="$(cd -- "$1" && pwd -P)"
cd -- "$(dirname -- "$0")/../.."

SKL03_CAPTURE_DIR="$out" LABYRINTH_CEL_LOOK=all \
    python3 tools/visual_probe_runner.py tools/skl03/capture.gd \
    --task-id skl-03 --no-headless --display-driver macos --audio-driver Dummy \
    --attempts 1 --timeout 120 --expect-size 1920x1080 \
    --proof-contract tools/skl03/proof_contract.json --result-manifest "$out/manifest.json"
