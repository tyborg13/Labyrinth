"""Re-run the vrb-02 review's release-versus-branch headless witnesses."""
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import importlib.util
import json
import re
import subprocess
import sys
import tempfile


ROOT = Path(__file__).resolve().parents[2]
sys.dont_write_bytecode = True
PROBES = Path("tools/vrb03")
RELEASE = "6bc680615"
TASK_ID = "vrb-03"
PARALLEL_RUNS = 4
RECEIPT = "94c1f706af6c307a4846f7a80832bfa94448d215d2a6b0903f791d3c15d410aa"
OUTCOMES = "a1cb391a35758b2ce9a09dce57d1db1d2abe0392429d008233457cb0b706e855"
LINT_CASES = (
    ("can_skate", "Each unit can skate."),
    ("hollow_gale", "Gain Hollow Gale."),
    ("retired_icon", "Gain @icon(surface_consume)."),
)
LINT_PATH = Path("tests/test_rules_text_lint.py")


def git(*args):
    return subprocess.check_output(["git", *args], cwd=ROOT)


def release_project(project):
    """Overlay the few source differences and borrow the task's imported assets."""
    edits = {}
    names = git("diff", "--name-status", "--no-renames", "-z", RELEASE, "HEAD").decode().split("\0")
    for status, name in zip(names[::2], names[1::2]):
        edits[Path(name)] = status
    working = git("diff", "--name-only", "-z", "HEAD").decode().split("\0")
    for name in filter(None, working):
        path = Path(name)
        if path not in edits:
            edits[path] = "M"
    changes = {
        path: None if status == "A" else git("show", f"{RELEASE}:{path.as_posix()}")
        for path, status in edits.items()
    }
    overlay_project(project, changes)


def overlay_project(project, changes):
    parents = {parent for path in changes for parent in path.parents}

    def copy_level(relative):
        source = ROOT / relative
        target = project / relative
        target.mkdir()
        children = {relative / child.name for child in source.iterdir()} if source.is_dir() else set()
        children.update(path for path in parents | changes.keys() if path != relative and path.parent == relative)
        for path in sorted(children):
            dest = project / path
            if path == Path(".git") or path == Path(".codex"):
                continue
            if path in parents:
                copy_level(path)
            elif path in changes:
                if changes[path] is not None:
                    dest.write_bytes(changes[path])
            else:
                dest.symlink_to(ROOT / path)

    copy_level(Path("."))


def godot(project, directory, label, script, *args, expected_exit=0):
    command = [
        sys.executable, str(ROOT / "tools/godot_task_runner.py"), "--project", str(project),
        "--task-id", TASK_ID, "--stream", "--", "godot", "--headless", "--path", ".",
        "--script", str(script),
    ]
    if args:
        command.extend(("--", *map(str, args)))
    result = subprocess.run(command, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
    path = directory / f"{label}.log"
    path.write_text(result.stdout)
    if result.returncode != expected_exit:
        raise RuntimeError(f"{label} exited {result.returncode}. See {path}")
    return result.stdout


def lint(project, directory, label):
    spec = importlib.util.spec_from_file_location(f"lint_{label}", project / LINT_PATH)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    scratch = directory / "lint_injections"
    scratch.mkdir(exist_ok=True)
    data = scratch / "data"
    data.mkdir(exist_ok=True)
    cards = {"skate": {"name": "Skate"}, **{key: {"description": text} for key, text in LINT_CASES}}
    (data / "cards.json").write_text(json.dumps(cards))
    (data / "enemies.json").write_text(json.dumps({"vaeloryx": {"intents": [{"name": "Hollow Gale"}]}}))
    (data / "glossary.json").write_text(json.dumps([
        {"id": "surface", "name": "Test Keyword", "definition": "Test rule.", "icon": "move", "aliases": []},
    ]))
    hits = sorted(module.scan(scratch))
    failed = {hit.key.split("/")[1] for hit in hits if hit.file == "data/cards.json"}
    for key, text in LINT_CASES:
        mark = "FAIL" if key in failed else "PASS"
        print(f"{label} lint injection {mark}: {text}")
    cut_id = any(hit.rule == "cut_glossary_id" and hit.sentence == "surface" for hit in hits)
    print(f"{label} lint injection {'FAIL' if cut_id else 'PASS'}: glossary id surface")
    return failed, cut_id


def enemy_art_injection(directory):
    path = Path("scripts/action_icon_library.gd")
    original = (ROOT / path).read_bytes()
    anchor = b'token["known_move_detail"] = clear_copy'
    assert original.count(anchor) == 1
    changed = original.replace(anchor, anchor + b'\n\t\t\t\t\ttoken["icon"] = "surface_consume"')
    project = directory / "negative_icon"
    overlay_project(project, {path: changed})
    output = godot(project, directory, "branch-negative-icon", Path("tools/vrb02/enemy_icon_lint.gd"), expected_exit=1)
    for line in output.splitlines():
        if line.startswith(("FAIL: retired enemy art", "VRB02 ENEMY ART FAIL")):
            print(line)
    assert "FAIL: retired enemy art enemy-intent-row grave_surgeon/field_brace surface_consume" in output
    assert "VRB02 ENEMY ART FAIL intents=137" in output


def main():
    directory = Path(tempfile.mkdtemp(prefix="vrb03-proof-", dir=ROOT / ".godot"))
    release = directory / "release"
    print(f"Proof logs at {directory}", flush=True)
    release_project(release)
    save = directory / "release-eye.bin"

    projects = {"release": release, "branch": ROOT}
    results = {}
    with ThreadPoolExecutor(max_workers=PARALLEL_RUNS) as jobs:
        pending = {}
        for label, project in projects.items():
            for probe in ("receipt", "outcomes", "live_items", "crd35"):
                script = Path("tools/crd35/capture.gd") if probe == "crd35" else PROBES / f"{probe}.gd"
                pending[label, probe] = jobs.submit(godot, project, directory, f"{label}-{probe}", script)
        pending["release", "saved_intent"] = jobs.submit(
            godot, release, directory, "release-saved_intent", PROBES / "saved_intent.gd", save, "write")
        results["release", "saved_intent"] = pending.pop(("release", "saved_intent")).result()
        pending["branch", "saved_intent"] = jobs.submit(
            godot, ROOT, directory, "branch-saved_intent", PROBES / "saved_intent.gd", save)
        for key, job in pending.items():
            results[key] = job.result()

    for (label, probe), output in sorted(results.items()):
        for line in output.splitlines():
            if line.startswith(("EDGE EYE ", "AB digest ", "LIVE ", "CHECK HOVER ", "TRACKER ", "GUARD ", "RESTORED EYE ", "CRD35 CAPTURE ")):
                print(f"{label} {line}")

    for label in projects:
        assert re.search(rf"receipt={RECEIPT} rule_help=false", results[label, "receipt"])
        assert re.search(rf"cases=256 outcomes={OUTCOMES}", results[label, "outcomes"])
        assert "CRD35 CAPTURE PASS states=11 mode=headless" in results[label, "crd35"]
        assert "saved=true presentation_preserved_intent=true" in results[label, "saved_intent"]
    release_intent = re.search(r"stored_intent=([a-f0-9]+)", results["release", "saved_intent"])
    branch = results["branch", "saved_intent"]
    assert f"stored_intent={release_intent[1]}" in branch
    assert "summary=Move 3 · Melee 8 · Range 5 · @pattern(ring_2:5), then Melee 4" in branch
    assert "decided_help=true board_help=true" in branch
    assert "row=Move 3 · Melee 8 · Range 5" in branch
    branch = results["branch", "live_items"]
    expected = (
        "amount=6 text=Your next attack this turn deals 6 more damage and gains Pierce.",
        "amount=9 text=Your next card this turn costs 9 less Time. Draw 1.",
        "Swap / Trade places with one of your visible Illusions.",
        "TRACKER cleanse text=Remove",
        "TRACKER surface_relocate text=Move",
        "TRACKER quicken text=Your next card this turn costs 9 less Time.",
        "TRACKER next_attack text=Your next attack this turn deals 6 more damage and gains Pierce.",
        'statuses=["shock"] float=Removed Shock',
        'statuses=["immobilize","shock"] float=Removed Immobilize and Shock',
        "statuses=[] float=Nothing to remove",
        "receipt=Guard Allies banner=Block amount=5",
    )
    for text in expected:
        assert text in branch, text
    lint(release, directory, "release")
    assert lint(ROOT, directory, "branch") == ({"can_skate", "retired_icon"}, True)
    enemy_art_injection(directory)
    print("VRB03 REVIEW COMPARISON PASS")


if __name__ == "__main__":
    main()
