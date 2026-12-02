"""Finish the tour manifest once the engine log and renderer report are on disk."""

import json
import re
import sys
from pathlib import Path


LOG_HEADER = re.compile(r"^(?:USER )?(?:SCRIPT ERROR|SHADER ERROR|ERROR|WARNING):")
LOG_CONTEXT = re.compile(r"^\s+(?:at:|GDScript backtrace|\[\d+\])")
STATE_MARKER = "POL79 BEGIN "
TOOL_DIR = Path(__file__).resolve().parent


def read_messages(path):
    by_state = {}
    state = "startup"
    messages = by_state.setdefault(state, [])
    block = None
    for line in path.read_text(errors="replace").splitlines():
        if line.startswith(STATE_MARKER) or line == "POL79 END":
            state = line.removeprefix(STATE_MARKER) if line != "POL79 END" else "teardown"
            messages = by_state.setdefault(state, [])
            block = None
        elif LOG_HEADER.match(line):
            block = [line]
            messages.append(block)
        elif block is not None and LOG_CONTEXT.match(line):
            block.append(line)
        else:
            block = None
    return by_state


def main(folder, mode, runner_status):
    progress = folder / "tour-progress.json"
    if not progress.exists():
        print(f"POL-79 {mode} FAIL — engine never produced a tour manifest.", file=sys.stderr)
        return runner_status or 1

    manifest = json.loads(progress.read_text())
    log = Path(manifest["godot_log"])
    logged = read_messages(log) if log.is_file() else {}
    manifest["mode"] = mode
    manifest["runner_status"] = runner_status
    manifest["startup_log"] = logged.get("startup", [])
    manifest["teardown_log"] = logged.get("teardown", [])
    rows = manifest["states"]
    expected = json.loads((TOOL_DIR / "proof.json").read_text())["required_images"]
    expected_ids = {Path(image["pattern"]).stem for image in expected}
    if mode == "native":
        rendered = folder / "renderer_manifest.json"
        manifest["renderer_manifest"] = str(rendered) if rendered.is_file() else None
    complete_status = "walked" if mode == "headless" else "captured"
    completed = 0
    unreachable = 0
    for row in rows:
        state_id = row["state_id"]
        checks = row["checks"]
        checks["log"] = logged.get(state_id, [])
        print(f"POL79 CHECK {state_id} {row['status']} {json.dumps(checks, ensure_ascii=False, separators=(',', ':'))}")
        completed += row["status"] == complete_status
        unreachable += row["status"] == "UNREACHABLE"
    ids = {row["state_id"] for row in rows}
    missing = sorted(expected_ids - ids)
    extra = sorted(ids - expected_ids)
    passed = (not runner_status and log.is_file() and not missing and not extra
              and len(rows) == len(ids) == completed + unreachable)
    manifest["summary"] = {
        "expected": len(expected_ids), "completed": completed, "unreachable": unreachable,
        "missing": missing, "unexpected": extra, "passed": passed,
    }
    path = folder / "manifest.json"
    path.write_text(json.dumps(manifest, indent=2, ensure_ascii=False) + "\n")
    print(f"POL-79 {mode} {'PASS' if passed else 'FAIL'} — "
          f"{completed}/{len(expected_ids)} {complete_status}, {unreachable} UNREACHABLE — {path}")
    return 0 if passed else runner_status or 1


if __name__ == "__main__":
    sys.exit(main(Path(sys.argv[1]), sys.argv[2], int(sys.argv[3])))
