"""Age out disposable Godot homes without following links out of the root."""

from __future__ import annotations

from contextlib import contextmanager, suppress
import os
from pathlib import Path
import re
import stat
import sys
import time
from typing import TextIO

try:
    import fcntl
except ImportError:  # Windows lacks the descriptor-relative directory operations below.
    fcntl = None


SECOND_NS = 1_000_000_000
MAX_AGE_NS = 6 * 60 * 60 * SECOND_NS
SWEEP_INTERVAL_NS = 10 * 60 * SECOND_NS
SWEEP_BUDGET_SECONDS = 20.0
SWEEP_BUDGET_ENV = "LABYRINTH_GODOT_HOME_SWEEP_BUDGET_SECONDS"
BYTES_PER_MB = 1024 * 1024
KEEP_MARKER = ".keep"
ACTIVE_MARKER = ".active"
SWEEP_STAMP = ".last_sweep"
# The visual runner appends its script slug and attempt to the timestamp/PID.
RUN_HOME_NAME = re.compile(r"[a-z0-9._-]+-[0-9]{19}-[0-9]+(?:-[a-z0-9._-]{1,24}-[0-9]+)?")


def has_runner_stamp(name: str) -> bool:
    return RUN_HOME_NAME.fullmatch(name) is not None


def has_keep_entry(directory: int | Path) -> bool:
    with os.scandir(directory) as entries:
        return any(entry.name.lower() == KEEP_MARKER for entry in entries)


def mark_home_kept(home: Path, *, create_home: bool = False) -> None:
    try:
        if home.is_symlink():
            return
        if create_home:
            home.mkdir(parents=True, exist_ok=True)
        if fcntl is None:
            if not has_keep_entry(home):
                with (home / KEEP_MARKER).open("xb"):
                    pass
        else:
            with open_directory(home) as fd:
                if not has_keep_entry(fd):
                    os.close(os.open(KEEP_MARKER, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600, dir_fd=fd))
    except FileExistsError:
        pass
    except OSError as error:
        report_error(home, error, operation="keep marker")


def hold_home_active(home: Path) -> None:
    if fcntl is None:
        return
    flags = os.O_RDWR | os.O_CREAT | os.O_NOFOLLOW | os.O_NONBLOCK
    fd = os.open(home / ACTIVE_MARKER, flags, 0o600)
    try:
        if not stat.S_ISREG(os.fstat(fd).st_mode):
            raise OSError(f"{ACTIVE_MARKER} must be a regular file")
        fcntl.flock(fd, fcntl.LOCK_SH)
    except BaseException:
        os.close(fd)
        raise
    # This non-inheritable descriptor stays open until the runner exits, even
    # while the visual runner validates files from a finished Godot process.


@contextmanager
def claim_inactive_home(home_fd: int):
    try:
        fd = os.open(ACTIVE_MARKER, os.O_RDONLY | os.O_NOFOLLOW | os.O_NONBLOCK, dir_fd=home_fd)
    except FileNotFoundError:
        yield True
    except OSError:
        yield False
    else:
        try:
            try:
                inactive = stat.S_ISREG(os.fstat(fd).st_mode)
                if inactive:
                    fcntl.flock(fd, fcntl.LOCK_EX | fcntl.LOCK_NB)
            except OSError:
                inactive = False
            yield inactive
        finally:
            os.close(fd)


@contextmanager
def open_directory(name: str | Path, *, parent_fd: int | None = None):
    fd = os.open(name, os.O_RDONLY | os.O_DIRECTORY | os.O_NOFOLLOW, dir_fd=parent_fd)
    try:
        yield fd
    finally:
        os.close(fd)


def check_directory(fd: int, expected: os.stat_result, device: int) -> os.stat_result:
    current = os.fstat(fd)
    if current.st_dev != device or not os.path.samestat(current, expected):
        raise OSError("directory changed or crosses a filesystem boundary")
    return current


class SweepBudgetExhausted(Exception):
    pass


def sweep_budget_seconds() -> float:
    # The proof can shorten the production budget.
    try:
        seconds = float(os.environ.get(SWEEP_BUDGET_ENV, ""))
    except ValueError:
        return SWEEP_BUDGET_SECONDS
    return seconds if 0 <= seconds < SWEEP_BUDGET_SECONDS else SWEEP_BUDGET_SECONDS


def check_budget(deadline: float) -> None:
    if time.monotonic() >= deadline:
        raise SweepBudgetExhausted


def inspect_home(fd: int, device: int, cutoff: int, deadline: float) -> tuple[int, int, bool]:
    # Stops at the first entry newer than the cutoff: a recent home is never removed.
    newest = os.fstat(fd).st_mtime_ns
    size = 0
    if newest >= cutoff:
        return newest, size, False
    with os.scandir(fd) as entries:
        for entry in entries:
            check_budget(deadline)
            if entry.name.lower() == KEEP_MARKER:
                return newest, size, True
            info = entry.stat(follow_symlinks=False)
            newest = max(newest, info.st_mtime_ns)
            if newest >= cutoff:
                return newest, size, False
            if stat.S_ISDIR(info.st_mode):
                with open_directory(entry.name, parent_fd=fd) as child_fd:
                    check_directory(child_fd, info, device)
                    child_newest, child_size, kept = inspect_home(child_fd, device, cutoff, deadline)
                if kept:
                    return newest, size, True
                newest = max(newest, child_newest)
                if newest >= cutoff:
                    return newest, size, False
                size += child_size
            elif stat.S_ISREG(info.st_mode):
                size += info.st_size
    return newest, size, False


def remove_home_contents(fd: int, device: int, deadline: float) -> None:
    # Keep every operation relative to an open directory, including on Python
    # 3.9 where shutil.rmtree does not accept a dir_fd.
    original = os.fstat(fd)
    changed = False
    try:
        with os.scandir(fd) as entries:
            for entry in entries:
                check_budget(deadline)
                info = entry.stat(follow_symlinks=False)
                if stat.S_ISDIR(info.st_mode):
                    with open_directory(entry.name, parent_fd=fd) as child_fd:
                        check_directory(child_fd, info, device)
                        remove_home_contents(child_fd, device, deadline)
                        os.rmdir(entry.name, dir_fd=fd)
                else:
                    os.unlink(entry.name, dir_fd=fd)
                changed = True
    except SweepBudgetExhausted:
        if changed:
            # Keep an interrupted home's remaining contents eligible next time.
            os.utime(fd, ns=(original.st_atime_ns, original.st_mtime_ns))
        raise


def print_sweep_message(message: str, stream: TextIO) -> None:
    try:
        print(message, file=stream, flush=True)
    except OSError:
        # Python may retry a failed buffered write at shutdown. Redirect the
        # broken standard descriptor so later runner output and flushes succeed.
        with suppress(OSError, ValueError):
            fd = stream.fileno()
            if fd in (1, 2):
                sink = os.open(os.devnull, os.O_WRONLY)
                if sink != fd:
                    try:
                        os.dup2(sink, fd)
                    finally:
                        os.close(sink)


def report_error(path: Path, error: Exception, *, operation: str = "sweep") -> None:
    print_sweep_message(f"Godot home {operation} failed for {path}: {error}", sys.stderr)


def sweep_locked(root: Path, root_fd: int, cutoff: int, deadline: float) -> None:
    removed = freed = kept = recent = 0
    device = os.fstat(root_fd).st_dev
    exhausted = False
    try:
        with os.scandir(root_fd) as entries:
            for entry in entries:
                check_budget(deadline)
                try:
                    if not entry.is_dir(follow_symlinks=False):
                        continue
                    if not has_runner_stamp(entry.name):
                        kept += 1
                        continue
                    with open_directory(entry.name, parent_fd=root_fd) as home_fd:
                        before = check_directory(home_fd, entry.stat(follow_symlinks=False), device)
                        newest, size, marked = inspect_home(home_fd, device, cutoff, deadline)
                        if marked:
                            kept += 1
                            continue
                        if newest >= cutoff:
                            recent += 1
                            continue
                        with claim_inactive_home(home_fd) as inactive:
                            current = os.stat(entry.name, dir_fd=root_fd, follow_symlinks=False)
                            if (not inactive or current.st_mtime_ns != before.st_mtime_ns
                                    or not os.path.samestat(current, before)):
                                recent += 1
                                continue
                            check_budget(deadline)
                            remove_home_contents(home_fd, device, deadline)
                            os.rmdir(entry.name, dir_fd=root_fd)
                    removed += 1
                    freed += size
                except (OSError, RecursionError) as error:
                    report_error(root / entry.name, error)
        check_budget(deadline)
    except SweepBudgetExhausted:
        exhausted = True
    suffix = " budget_exhausted=1" if exhausted else ""
    print_sweep_message(f"GODOT HOME SWEEP root={root} removed={removed} freed_mb={freed // BYTES_PER_MB} "
                        f"kept={kept} skipped_recent={recent}{suffix}", sys.stdout)


def sweep_godot_homes(root: Path) -> None:
    if os.environ.get("LABYRINTH_GODOT_HOME_KEEP") == "1":
        return
    try:
        if fcntl is None or os.scandir not in os.supports_fd:
            raise OSError("exclusive locking and safe directory traversal are unavailable")
        root.mkdir(parents=True, exist_ok=True)
        with open_directory(root) as root_fd:
            flags = os.O_RDWR | os.O_CREAT | os.O_NOFOLLOW | os.O_NONBLOCK
            stamp_fd = os.open(SWEEP_STAMP, flags, 0o600, dir_fd=root_fd)
            try:
                try:
                    fcntl.flock(stamp_fd, fcntl.LOCK_EX | fcntl.LOCK_NB)
                except BlockingIOError:
                    return
                stamp = os.fstat(stamp_fd)
                if not stat.S_ISREG(stamp.st_mode) or stamp.st_nlink != 1:
                    raise OSError(f"{SWEEP_STAMP} must be a regular file with one link")
                now = time.time_ns()
                if stamp.st_size and 0 <= now - stamp.st_mtime_ns < SWEEP_INTERVAL_NS:
                    return
                # A new stamp is empty. Writing under the lock records the sweep start.
                os.write(stamp_fd, b"\n")
                sweep_locked(root, root_fd, now - MAX_AGE_NS, time.monotonic() + sweep_budget_seconds())
            finally:
                os.close(stamp_fd)
    except OSError as error:
        report_error(root, error)
