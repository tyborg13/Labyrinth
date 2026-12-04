"""Create an isolated APFS clone of Godot for a first-use Metal run."""

from contextlib import contextmanager
from datetime import datetime, timezone
from pathlib import Path
import os
import plistlib
import re
import shutil
import subprocess
import sys
import tempfile

APP = Path("/Applications/Godot.app")
DISK_FLOOR = 120 * 1024**3


def cache_directory(bundle_id: str, dry_run: bool, announce=print) -> Path:
    result = subprocess.run(
        ["/usr/bin/getconf", "DARWIN_USER_CACHE_DIR"], capture_output=True, text=True
    )
    if result.returncode == 0 and result.stdout.strip():
        return Path(result.stdout.strip()) / bundle_id
    if dry_run and Path(os.environ.get("TMPDIR", "/")).name == "T":
        announce(f"PERF173 METAL CACHE LOOKUP: {result.stderr.strip()} (dry-run path inferred from TMPDIR)")
        return Path(os.environ["TMPDIR"]).parent / "C" / bundle_id
    raise RuntimeError(f"DARWIN_USER_CACHE_DIR unavailable: {result.stderr.strip()}")

@contextmanager
def godot_bundle(output: Path, arm: str, dry_run: bool = False, *, receipt=None):
    def announce(message):
        print(message, flush=True)
        if receipt is not None:
            print(message, file=receipt, flush=True)

    if sys.platform != "darwin":
        raise RuntimeError("Fresh Metal bundles require macOS and APFS")
    if not re.fullmatch(r"[a-z0-9-]+", arm):
        raise ValueError(f"Invalid bundle arm {arm!r}")
    if shutil.disk_usage(output).free < DISK_FLOOR:
        raise RuntimeError("The run volume is below the 120 GiB free-space floor")
    timestamp = datetime.now(timezone.utc).strftime("%Y%m%dT%H%M%S%fZ")
    bundle_id = f"org.godotengine.godot.perf173.{arm}.{timestamp}"
    cache = cache_directory(bundle_id, dry_run, announce)
    if not dry_run and (cache.exists() or cache.is_symlink()):
        raise RuntimeError(f"Fresh bundle cache already exists: {cache}")
    announce(f"PERF173 METAL BUNDLE: {bundle_id}")
    announce(f"PERF173 METAL CACHE: {cache}")

    # cp -c falls back to a regular copy on some systems. Verify APFS and
    # that the clone stays on the app's volume before invoking it.
    volume = subprocess.check_output(["/bin/df", "-P", str(output)], text=True).splitlines()[-1].split()[0]
    mounts = subprocess.check_output(["/sbin/mount"], text=True).splitlines()
    is_apfs = any(line.startswith(volume + " on ") and " (apfs," in line for line in mounts)
    if not is_apfs or APP.stat().st_dev != output.stat().st_dev:
        raise RuntimeError("The Godot bundle and output must be on the same APFS volume")

    with tempfile.TemporaryDirectory(prefix="bundle-", dir=output) as directory:
        clone = Path(directory) / "Godot.app"
        subprocess.run(["/bin/cp", "-c", "-R", str(APP), str(clone)], check=True)
        announce("PERF173 METAL CLONE: OK")
        plist = clone / "Contents/Info.plist"
        subprocess.run(
            ["/usr/libexec/PlistBuddy", "-c", f"Set :CFBundleIdentifier {bundle_id}", str(plist)],
            check=True,
        )
        assert plistlib.loads(plist.read_bytes())["CFBundleIdentifier"] == bundle_id
        announce("PERF173 METAL PLIST: OK")
        subprocess.run(["/usr/bin/xattr", "-dr", "com.apple.quarantine", str(clone)], check=True)
        announce("PERF173 METAL QUARANTINE: cleared on clone")
        subprocess.run(
            ["/usr/bin/codesign", "--force", "--deep", "-s", "-", str(clone)], check=True
        )
        subprocess.run(["/usr/bin/codesign", "--verify", "--deep", str(clone)], check=True)
        announce("PERF173 METAL SIGN: OK")
        try:
            yield clone / "Contents/MacOS/Godot", bundle_id
        finally:
            # Measure only this run's directory. Leave Apple's files to macOS.
            if not dry_run and cache.is_dir():
                result = subprocess.run(
                    ["/usr/bin/du", "-sk", str(cache)], capture_output=True, text=True
                )
                if result.returncode == 0:
                    announce(f"PERF173 METAL CACHE SIZE: {result.stdout.split()[0]} KiB")
                else:
                    announce("PERF173 METAL CACHE SIZE: unavailable")
            elif not dry_run:
                announce("PERF173 METAL CACHE SIZE: directory absent")
