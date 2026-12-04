"""Serial cold/warm takes using the perf-173 disposable instrumentation overlay."""
from contextlib import contextmanager
from pathlib import Path
import shutil
import signal
import sys
import time

import census

# census.py is an executable as well as an importable module.
sys.path.insert(0, str(census.ROOT / 'tools'))
from perf173.metal_bundle import godot_bundle
from perf173.run import overlay, release_revision

DEMO_SEED = 7
AB_TITLE_DWELLS = (1.0, 6.0)
CONTROL_DWELL_SECONDS = 6.0
AB_DEADLINE_SECONDS = 3600
DEMO_SECONDS = census.QUICK_DEMO_SECONDS
TOUR_SEED = census.QUICK_TOUR_SEED
TOUR_SECONDS = 420
MAX_BUNDLES = 3
DEADLINE_SECONDS = census.QUICK_DEADLINE_SECONDS
WINDOW_OVERRIDE = (census.DECK_WINDOW_OVERRIDE
                   .replace('Deck pixel load', 'first-session pixel load')
                   .replace('=1280', '=1920').replace('=800', '=1080')
                   .replace('scale=1.15', 'scale=1.0'))


def expire(_signal, _frame):
    raise TimeoutError('first-session census reached its wall-time deadline')


@contextmanager
def bounded_project(args):
    # Require a new directory so receipts and HOME state cannot be merged
    # accidentally. Borrow only imported resources, never .godot shader caches.
    started = time.monotonic()
    previous_handler = signal.signal(signal.SIGALRM, expire)
    signal.setitimer(signal.ITIMER_REAL, AB_DEADLINE_SECONDS if getattr(args, "covered_ab", False)
                       else DEADLINE_SECONDS)
    try:
        if args.output.is_relative_to(Path('/Applications').resolve()):
            raise ValueError('first-session output must be outside /Applications')
        args.output.mkdir(parents=True, exist_ok=False)
        with overlay(census.ROOT, False, first_session=True, window_override=WINDOW_OVERRIDE) as args.project:
            yield
    finally:
        signal.setitimer(signal.ITIMER_REAL, 0)
        signal.signal(signal.SIGALRM, previous_handler)
    print(f'FIRST SESSION WALL: {time.monotonic() - started:.2f}s', flush=True)


@contextmanager
def bundle(args, arm):
    log_path = args.output / f'bundle-{arm}.log'
    with log_path.open('w', buffering=1) as log:
        with godot_bundle(args.output, arm, dry_run=args.headless_standin, receipt=log) as (binary, bundle_id):
            args.binary, args.bundle_id = str(binary), bundle_id
            yield
            if args.headless_standin:
                line = f'FIRST SESSION BUNDLE DRY RUN: PASS id={bundle_id} renderer=headless'
                print(line, file=log, flush=True)
                print(line, flush=True)


def replay(args, *options):
    command = ['python3', 'tools/hitch_census/census.py', args.mode,
               '--task-id', args.task_id, '--output',
               str(args.output.with_name(f'{args.output.name}-replay-{time.time_ns()}')),
               '--fresh-metal-bundle', *options]
    if args.headless_standin:
        command.append('--headless-standin')
    return command


def collect_first_session(args):
    args.first_boss, args.stop_after = False, 0
    args.tag = 'first-session'
    covered_ab = args.covered_ab
    dwells = args.title_dwells or AB_TITLE_DWELLS
    options = ['--covered-ab', '--title-dwells', *map(str, dwells)] if covered_ab else []
    baseline = release_revision(census.ROOT, args.baseline_rev) if covered_ab else None
    if baseline:
        options.extend(['--baseline-rev', baseline])
    if args.covered_budget_ms is not None:
        options.extend(['--covered-budget-ms', str(args.covered_budget_ms)])
    args.replay = replay(args, '--seconds', str(args.seconds), '--disk-cap-gb', str(args.disk_cap_gb), *options)
    demo_seconds = min(args.seconds, DEMO_SECONDS)
    from first_session_report import generate_first_session

    with bounded_project(args):
        if not covered_ab:
            args.title_dwell = 0.0
            args.seconds = demo_seconds
            cold, warm = collect_demo(args, 'demo', warm_control=True)
            tour = collect_tour(args)
            generate_first_session([cold, warm, tour], args.output, paired=True)
            return
        candidates = []
        for index, dwell in enumerate(dwells, 1):
            args.seconds = demo_seconds
            args.title_dwell = dwell
            cold, warm = collect_demo(args, f'demo-dwell-{index}', warm_control=dwell == dwells[-1])
            candidates.append(cold)
            catalog_and_remove(args, [cold, warm] if warm else [cold], f'demo-dwell-{index}')
        args.title_dwell = CONTROL_DWELL_SECONDS
        tour = collect_tour(args)
        catalog_and_remove(args, [tour], 'tour')
        pairs = []
        with overlay(census.ROOT, False, first_session=True, window_override=WINDOW_OVERRIDE,
                     shipping_revision=baseline) as args.project:
            for index, (dwell, candidate) in enumerate(zip(dwells, candidates), 1):
                args.title_dwell = dwell
                args.take = 'release-cold'
                args.seconds = demo_seconds
                arm = f'release-dwell-{index}'
                with bundle(args, arm):
                    home = f'{args.task_id}-{arm}-{time.time_ns()}'
                    release = census.run_one(args, 'demo', DEMO_SEED, 'normal', 'cold', home)
                    runs = [release]
                    if dwell == dwells[-1]:
                        args.title_dwell = CONTROL_DWELL_SECONDS
                        args.take = 'release-warm'
                        release_warm = census.run_one(args, 'demo', DEMO_SEED, 'normal', 'warm', home)
                        runs.append(release_warm)
                    catalog_and_remove(args, runs, arm)
                pairs.append((dwell, candidate, release))
        directories = [candidates[-1], warm, tour, candidates[0], *(release for _, _, release in pairs), release_warm]
        generate_first_session(directories, args.output, paired=True, dwell_pairs=pairs, warm_pair=(warm, release_warm),
                               cold_budget_ms=args.covered_budget_ms)


def collect_demo(args, arm, *, warm_control):
    demo_home = f'{args.task_id}-{arm}-{time.time_ns()}'
    with bundle(args, arm):
        args.take = 'demo-cold'
        cold = census.run_one(args, 'demo', DEMO_SEED, 'normal', 'cold', demo_home)
        warm = None
        if warm_control:
            if args.covered_ab: args.title_dwell = CONTROL_DWELL_SECONDS
            args.take = 'demo-warm'
            warm = census.run_one(args, 'demo', DEMO_SEED, 'normal', 'warm', demo_home)
    return cold, warm


def collect_tour(args):
    with bundle(args, 'tour'):
        args.take = 'tour-cold'
        args.seconds = TOUR_SECONDS
        return census.run_one(args, 'tour', TOUR_SEED, 'normal', 'cold', f'{args.task_id}-tour-{time.time_ns()}')


def catalog_and_remove(args, runs, arm):
    from first_session_report import generate_first_session

    generate_first_session(runs, args.output / 'arms' / arm)
    remove_homes(args.output, runs)


def remove_homes(output, runs):
    from first_session_report import read_json

    homes_root = output / 'homes'
    homes = {Path(read_json(run / 'run.json')['home']) for run in runs}
    for home in homes:
        if home.parent != homes_root or home.is_symlink():
            raise ValueError(f'refusing to remove non-arm HOME: {home}')
        shutil.rmtree(home, ignore_errors=False)
        print(f'FIRST SESSION REMOVED HOME: {home.name}', flush=True)


def collect_fresh(args):
    from report import generate, generate_first_session

    takes = [(driver, profile) for driver in args.drivers for profile in args.profiles]
    if len(takes) > MAX_BUNDLES:
        raise ValueError(f'fresh Metal census allows at most {MAX_BUNDLES} bundles; select fewer driver/profile pairs')
    args.seconds = min(args.seconds, int(DEADLINE_SECONDS / (len(takes) * (1 if args.cache == 'cold' else 2))) - 60)
    runs = []
    with bounded_project(args):
        for index, (driver, profile) in enumerate(takes):
            seed = DEMO_SEED if driver == 'demo' else args.seed
            args.replay = replay(args, '--drivers', driver, '--profiles', profile, '--seed', str(seed),
                                 '--seconds', str(args.seconds), '--cache', args.cache)
            with bundle(args, f'{driver}-{index}'):
                home = f'{args.task_id}-{driver}-{index}-{time.time_ns()}'
                runs.append(census.run_one(args, driver, seed, profile, 'cold', home, primer=args.cache == 'warm'))
                if args.cache in ('warm', 'both'):
                    runs.append(census.run_one(args, driver, seed, profile, 'warm', home))
        generate([path / 'run.json' for path in runs], args.output / 'catalog')
        generate_first_session(runs, args.output)
