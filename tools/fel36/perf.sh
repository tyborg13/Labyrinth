#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
root="$PWD"
base="$(cd "${1:?Pass the fel-35 baseline}" && pwd)"
fixture="${2:?Pass the fel-35 timing fixture from the fel-30 census}"
mkdir -p "${3:?Pass a fresh output directory}"
out="$(cd "$3" && pwd)"
# Keep the census instrumentation and alternating 600-frame samples matched.
# Only change the task namespace and the path used by the scratch launcher.
python3 - "$root" "$out/perf-run.sh" <<'PY'
from pathlib import Path
import sys

root = Path(sys.argv[1])
source = (root / "tools/fel35/perf.sh").read_text()
source = source.replace(
    'tool_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"',
    'tool_dir="$FEL36_FEL35_TOOLS"',
)
source = source.replace('source "$tool_dir/replay.sh"', '''source "$tool_dir/replay.sh"
runner=(python3 tools/godot_task_runner.py --task-id fel-36 --stream)''')
Path(sys.argv[2]).write_text(source)
PY
FEL36_FEL35_TOOLS="$root/tools/fel35" bash "$out/perf-run.sh" "$base" "$fixture" "$out" \
    | sed 's/^FEL35 PERF/FEL36 PERF/'
