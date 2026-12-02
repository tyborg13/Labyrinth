#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 1 ]]; then
    printf 'Usage: %s <new-output-directory>\n' "$0" >&2
    exit 2
fi
mkdir -p "$(dirname "$1")"
out="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"
cd "$(dirname "$0")/../.."
mkdir "$out"
python3 tools/cel_look.py status
LABYRINTH_CEL_LOOK=all python3 tools/visual_probe_runner.py \
    --task-id skl-02 --no-headless --display-driver macos --audio-driver Dummy \
    --expect-size 1920x1080 --proof-contract tools/skl02/proof_contract.json \
    --result-manifest "$out/proof.json" --timeout 150 tools/skl02/capture.gd \
    -- "$out" 2>&1 | tee "$out/capture.log"
python3 tools/skl02/strips.py "$out"
