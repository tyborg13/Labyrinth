"""Check continuation bytes by booting the same packed release in both cel modes."""

import os
from pathlib import Path
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import export_smoke

probe = Path(__file__).with_name("v3r1_continuations.gd").read_text()
census = "static func census" + probe.split("static func census", 1)[1]
marker = '\tprint("EXPORT_SMOKE_LOADED'
export_smoke.PACK_PROBE = export_smoke.PACK_PROBE.replace(
    marker, "\tawait get_tree().process_frame\n\tfailures += census(get_tree().root)\n" + marker, 1
) + "\n" + census
export_smoke.TASK_ID = "fel-43"
original_stage = export_smoke.run_stage


def run_stage(name, command, project, logs):
    if name != "launch":
        return original_stage(name, command, project, logs)
    previous = os.environ.get("LABYRINTH_CEL_LOOK")
    results = []
    try:
        for mode in ("all", "off"):
            os.environ["LABYRINTH_CEL_LOOK"] = mode
            args = command.copy()
            args[args.index("--log-file") + 1] = str(logs / f"release-engine-{mode}.log")
            ok, output = original_stage("launch-" + mode, args, project, logs)
            for line in output.splitlines():
                if line.startswith("FEL43 CONTINUATIONS "):
                    print(line, flush=True)
            results.append((ok, output))
    finally:
        if previous is None:
            os.environ.pop("LABYRINTH_CEL_LOOK", None)
        else:
            os.environ["LABYRINTH_CEL_LOOK"] = previous
    return all(ok for ok, _ in results), "\n".join(output for _, output in results)


export_smoke.run_stage = run_stage

if __name__ == "__main__":
    raise SystemExit(export_smoke.main())
