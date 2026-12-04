"""Reduce sparse first-use observations into a route-ordered handoff."""
from collections import Counter
import json
from pathlib import Path

ROUTE_EVENTS = {
    'route_travel_committed': ('destination',),
    'ladder_reward_choice': ('id',),
    'ladder_event_choice': ('id',),
    'ladder_hearth_choice': ('choice', 'card'),
    'ladder_equip': ('id',),
    'ladder_purchase': ('id', 'kind'),
    'movement_postcondition': ('requested', 'actual'),
    'policy': ('turn', 'card', 'pos'),
    'policy_target_fallback': ('planned', 'offered', 'action_index'),
}
COMMITTED_CHOICES = {
    'route_choice_committed': ('origin', 'destination'),
    'card_played': ('selected_targets', 'play_mode'),
    'player_moved': ('origin', 'destination'),
    'player_turn_ended': ('end_reason',),
    'reward_choice': ('choice_kind', 'selected_card_id', 'choice', 'relic_id'),
    'map_event_resolved': ('event_id', 'choice_id'),
    'magic_purged': ('card_id', 'source'),
    'equipment_equipped': ('slot', 'equipment_id'),
    'merchant_trade': ('action', 'item_id'),
}
COVERED = {'loading_cover', 'door_cover'}
COVER_BUDGET_MS = 2000
AB_BUDGET_MS = 1800
WARM_AB_BUDGET_MS = 100
COVER_FRAME_LIMIT_MS = 1250
FIRST_UPLOAD_BYTES = 1_000_000
# Native-1203d/e's Metal shader-cache container holds Zstd-compressed stage
# source. These names were checked against its decoded uniforms and fragment
# code. A shader-cache name cannot identify an individual pipeline variant.
BASELINE_CACHE_SOURCES = {
    '22ddb96fcce8954ca518f2f15ca3face504e660d': 'BoardOcclusionSilhouettes.content_attack_shader',
    '9432b56ba1dbd2249fa1e332f3063f0d773cec90': 'EventRewardSeparation.pool_shader',
    '9d5ebcff9f453ece840bfc1e823e6a3140bf8b6a': 'BoardOcclusionSilhouettes content mask (CombatPacing.impact_flash_shader)',
    'd78af0f2658a23766cf40e1af648ab5516c13b3c': 'TurnOrderPortraitCoverage.coverage_shader',
    '1dd5ffb931391a47113ca0ac6ec892725254c33d': 'res://scripts/board_occlusion_silhouettes.gdshader',
    'fb28f2192a6a9ad54bc5bead51361408d28bd6fb': 'res://scripts/targeted_tile_highlight.gdshader',
    '2d80a2705fc37e454a89e2b53cee99b0c485acce': 'res://shaders/ground_contact_shadow.gdshader',
    'eebaefa660872be9aa9fef3d737e1966f6117415': 'res://shaders/dragon_body_glow.gdshader',
    'e61195bcdd615bbaa2e4358c5827459294397599': 'BoardOcclusionSilhouettes._hidden_object_outline',
    'f1c5a5cbbf3c652e0604535873e17914e8324821': 'res://shaders/acquisition_burst.gdshader',
    'f4c26207a1d45712ec47f37d68831e8561539cc2': 'BoardOcclusionSilhouettes._outline_with_edge',
    'f7114efefda24c39e9da8a87c83c3d3dcec4f2de': 'res://assets/shaders/menu_surface_finish.gdshader',
    'fec46ce23b182f09a87373bedcda0ccab94efd8a': 'res://scripts/graftwright_type.gdshader',
}


def read_json(path):
    return json.loads(path.read_text())


def committed_choices(directory):
    choices = []
    for path in sorted((directory / 'analytics').glob('events-*.jsonl')):
        with path.open() as stream:
            for line in stream:
                event = json.loads(line)
                kind = event['event_type']
                if kind in COMMITTED_CHOICES:
                    payload = event['payload']
                    choices.append([kind, event.get('turn'), event.get('card_id'),
                                    *(payload.get(field) for field in COMMITTED_CHOICES[kind])])
    return choices


def route_receipt(directory, beats, receipt):
    driver_choices = []
    with (directory / 'decisions.jsonl').open() as stream:
        for line in stream:
            event = json.loads(line)
            kind = event.get('kind')
            if kind in ROUTE_EVENTS:
                driver_choices.append([kind, *(event['data'].get(field) for field in ROUTE_EVENTS[kind])])
    rooms = []
    for beat in beats:
        if beat['room']:
            room = [beat['room'], beat['room_depth'], beat['room_type']]
            if not rooms or room != rooms[-1]:
                rooms.append(room)
    demo_receipt = directory / 'route.json'
    return {'rooms': rooms, 'choices': committed_choices(directory), 'driver_choices': driver_choices,
            'coverage': receipt['coverage'],
            'milestones': read_json(demo_receipt)['milestones'] if demo_receipt.exists() else []}


def annotate(frame, native):
    uploads = frame['texture_submissions']
    frame['game_ms'] = max(0, frame['wall_ms'] - sum(frame.get('known_driver_us', {}).values()) / 1000)
    if frame['visibility'] == 'title' and not frame['beat'].startswith('title/'):
        frame['visibility'] = 'visible'
    frame['cover_verified'] = bool(frame.get('cover', {}).get('active', False))
    if 'cover' in frame and frame['visibility'] in COVERED and not frame['cover_verified']:
        frame['visibility'] = 'visible'
    frame['texture_input_bytes'] = sum(upload['bytes'] or 0 for upload in uploads)
    frame['texture_base_level_estimate_bytes'] = sum(upload.get('base_level_bytes', 0) for upload in uploads)
    frame['texture_inputs_unknown_bytes'] = sum(upload['bytes'] is None for upload in uploads)
    frame['pipeline_draws'] = [
        draw for draw in frame['draw_candidates']
        if draw['first_observed'] and draw['command'] != 'unknown'
    ] if frame['canvas_pipelines'] else []
    frame['unattributed_pipelines'] = max(0, frame['canvas_pipelines'] - len(frame['pipeline_draws']))
    frame['reupload_sites'] = sorted({upload.get('creating_site', upload['source']) for upload in uploads
                                     if upload.get('first_observed') is False})
    frame['identified_cache_shaders'] = sorted({source for path in frame['new_shader_cache_files']
                                                if (source := BASELINE_CACHE_SOURCES.get(path.split('/')[-1].split('.')[0]))})
    evidence = []
    if frame['canvas_pipelines']:
        evidence.append('canvas_compile')
    if native and frame['new_shader_cache_files']:
        evidence.append('shader_cache_write')
    if native and any(upload.get('first_observed') is True
                      and (upload['bytes'] or 0) >= FIRST_UPLOAD_BYTES
                      for upload in uploads):
        evidence.append('texture_submission')
    frame['first_use_evidence'] = evidence
    return frame


def reduce_take(directory):
    run = read_json(directory / 'run.json')
    receipt = read_json(directory / 'receipt.json')
    data = read_json(directory / 'first-use.json')
    if not run['measured'] or data['schema'] != 1 or not data['beats']:
        raise ValueError(f'incomplete first-use census: {directory}')
    if data['native'] is run['headless_standin']:
        raise ValueError(f'renderer mismatch: {directory}')
    if sum(row['frames'] for row in data['beats']) != receipt['trace']['frames']:
        raise ValueError(f'first-use beat counts do not cover the full trace: {directory}')
    total_pipelines = sum(row['canvas_pipelines'] for row in data['beats'])
    if total_pipelines != sum(frame['canvas_pipelines'] for frame in data['frames']):
        raise ValueError(f'pipeline observations do not cover the full trace: {directory}')
    frames = [annotate(frame, data['native']) for frame in data['frames']]
    validate_recipe_catalog(data.get('recipe_catalog', {}), frames)
    covered_frames = [frame for frame in frames if frame['visibility'] in COVERED]
    by_beat = {}
    for frame in frames:
        by_beat.setdefault(frame['beat_index'], []).append(frame)
    for row in data['beats']:
        row['phase_cache_files'] = sorted(set(row['phase_cache_files']))
        if 'game_longest_ms' not in row:
            # R0 only retained raw intervals above 50 ms and first-use
            # observations. Its adjusted sub-50 ms maxima cannot be recovered.
            samples = by_beat.get(row['index'], [])
            longest = max((frame['game_ms'] for frame in samples), default=0)
            row['game_longest_ms'] = longest if longest > 50 else None
            visible = max((frame['game_ms'] for frame in samples if frame['visibility'] == 'visible'), default=0)
            row['visible_game_longest_ms'] = visible if visible > 50 else None
            row['game_over_50_ms'] = sum(frame['game_ms'] > 50 for frame in samples)
            row['game_over_100_ms'] = sum(frame['game_ms'] > 100 for frame in samples)
        if not row['beat'].startswith('title/') and 'title' in row['visibilities']:
            row['visibilities'] = list(dict.fromkeys('visible' if label == 'title' else label
                                                     for label in row['visibilities']))
    return {
        **{key: run.get(key) for key in ('take', 'driver', 'seed', 'profile', 'cache', 'bundle_id', 'home',
                                        'wall_seconds', 'seconds_cap', 'viewport', 'outcome', 'replay')},
        'directory': str(directory), 'native': data['native'], 'beats': data['beats'],
        'route': route_receipt(directory, data['beats'], receipt),
        'frames': frames,
        'cover_times_ms': data.get('cover_times_ms'),
        'title_dwell': receipt.get('title_dwell'),
        'cover_max_game_ms': data.get('cover_max_game_ms'),
        'covered_pipeline_peak': max((frame['canvas_pipelines'] for frame in covered_frames), default=0),
        'covered_over_limit': [
            {key: frame[key] for key in ('frame', 'beat', 'game_ms', 'canvas_pipelines')}
            for frame in covered_frames if frame['game_ms'] > COVER_FRAME_LIMIT_MS
        ],
        'begin_to_first_reveal_ms': data.get('begin_to_first_reveal_ms'),
        'prewarm_guard': data.get('prewarm_guard'),
        'loading_prewarm_us': data.get('loading_prewarm_us'),
        'recipe_catalog': data.get('recipe_catalog', {}),
        'added_samples': data.get('added_samples'),
        'first_run_extra_us': data.get('first_run_extra_us'),
        'canvas_pipelines': total_pipelines,
        'new_shader_cache_files': sorted({path for row in data['beats'] for path in row['phase_cache_files']}),
        'shader_cache_files_at_launch': list(read_json(directory / 'shader-cache-before.json')),
    }


def compare_route(cold, warm):
    complete = cold['outcome'] == warm['outcome'] == 'tharokh_fight_end'
    matched = {}
    for field in ('rooms', 'choices'):
        a, b = cold['route'][field], warm['route'][field]
        shared = min(len(a), len(b))
        if not shared or a[:shared] != b[:shared] or (complete and a != b):
            mismatch = next((i for i, (left, right) in enumerate(zip(a, b)) if left != right), shared)
            where = 'choice' if field == 'choices' else 'room'
            raise ValueError(
                f'demo route diverged at {where} {mismatch + 1}: '
                f'{a[mismatch:mismatch + 1]} versus {b[mismatch:mismatch + 1]}'
            )
        matched[field] = shared
    return {'status': 'matched' if complete else 'matched_prefix', **matched}


def beat_occurrences(take):
    seen = Counter()
    for row in take.get('beats', []):
        key = (row['beat'], row['room'], row['tour_stop'])
        seen[key] += 1
        yield (*key, seen[key]), row


def compare_beats(cold, warm):
    a, b = (dict(beat_occurrences(take)) for take in (cold, warm))
    return [{'beat': key[0], 'room': key[1], 'occurrence': key[3],
             'cold': a.get(key), 'warm': b.get(key)} for key in dict.fromkeys([*a, *b])]


def validate_pair(takes):
    if [take['take'] for take in takes] != ['demo-cold', 'demo-warm', 'tour-cold']:
        raise ValueError('first-session requires demo-cold, demo-warm, tour-cold in that order')
    cold, warm, tour = takes
    if any(take['native'] != cold['native'] or take['profile'] != 'normal' for take in takes):
        raise ValueError('first-session takes must use one renderer mode and the normal profile')
    if (cold['seed'], warm['seed'], tour['seed']) != (7, 7, 83):
        raise ValueError('first-session takes must use the seed-7 demo and seed-83 tour')
    if cold['bundle_id'] != warm['bundle_id'] or cold['home'] != warm['home']:
        raise ValueError('warm control did not reuse the cold demo bundle and HOME')
    if tour['bundle_id'] == cold['bundle_id'] or tour['home'] == cold['home']:
        raise ValueError('tour did not get a fresh bundle and HOME')
    if cold['shader_cache_files_at_launch'] or tour['shader_cache_files_at_launch']:
        raise ValueError('cold take started with Godot shader cache files')
    if cold['native'] and not warm['shader_cache_files_at_launch']:
        raise ValueError('native warm control started with an empty Godot shader cache')
    return compare_route(cold, warm), compare_beats(cold, warm)


def select_frames(takes):
    result = {key: [] for key in ('fix_list', 'covered_stalls', 'visible_other', 'title', 'unknown_visibility')}
    warm = next((take for take in takes if take['take'] == 'demo-warm'), None)
    warm_beats = dict(beat_occurrences(warm)) if warm else {}
    for take in takes:
        beat_keys = {row['index']: key for key, row in beat_occurrences(take)}
        for frame in take['frames']:
            if not frame.get('measured', True):
                continue
            game = frame['game_ms']
            visibility = frame['visibility']
            key = None
            if game > 1000 and visibility in COVERED:
                key = 'covered_stalls'
            elif game > 100 and visibility == 'title':
                key = 'title'
            elif game > 100 and visibility == 'unknown':
                key = 'unknown_visibility'
            elif game > 100 and visibility == 'visible':
                key = 'fix_list' if frame['first_use_evidence'] else 'visible_other'
            if key is not None:
                row = {'take': take['take'] or take['directory'], **frame}
                if key == 'fix_list' and take['take'] == 'demo-cold':
                    key_in_warm = beat_keys[frame['beat_index']]
                    match = warm_beats.get(key_in_warm)
                    row['warm_game_ms'] = match['visible_game_longest_ms'] if match else None
                    row['warm_too'] = (row['warm_game_ms'] or 0) > 100
                result[key].append(row)
    return result


def frame_markdown(frame):
    shaders = ', '.join(f"{draw['shader_source']} ({draw['command']}, {draw['blend']}, {draw['target']})"
                        for draw in frame['pipeline_draws'])
    if frame['unattributed_pipelines']:
        shaders = ', '.join(filter(None, (shaders, f"{frame['unattributed_pipelines']} unattributed")))
    cache = ', '.join(frame['new_shader_cache_files']) or 'none observed'
    if frame['identified_cache_shaders']:
        cache += ' (' + ', '.join(frame['identified_cache_shaders']) + ')'
    phases = frame['prewarm']['active_phases']
    if not phases:
        phases = list(dict.fromkeys(event['phase'] for event in frame['prewarm']['events']))
    prewarm = ', '.join(phases) or 'none'
    cancelled = [event['phase'] for event in frame['prewarm']['events'] if event['cancelled']]
    sources = ', '.join(dict.fromkeys(upload.get('creating_site', upload['source'])
                                     for upload in frame['texture_submissions']))
    uploads = ''
    if sources:
        size = [f"{frame['texture_input_bytes']} B of known payload"]
        if frame['texture_inputs_unknown_bytes']:
            size.append(f"{frame['texture_inputs_unknown_bytes']} inputs with unknown payload size")
        if frame['texture_base_level_estimate_bytes']:
            size.append(f"{frame['texture_base_level_estimate_bytes']} B estimated imported base levels")
        uploads = f" · texture inputs {', '.join(size)} ({sources})"
    elif frame['visibility'] == 'visible' and not frame['first_use_evidence']:
        spans = sorted(frame.get('spans', []), key=lambda span: span['us'], reverse=True)
        sites = list(dict.fromkeys(span['name'] for span in spans))
        uploads = f" · observed CPU scopes {', '.join(sites[:3])}" if sites else ' · creating site unattributed'
    warm = frame.get('warm_game_ms')
    warm_label = f" · warm beat max {warm:.2f} ms" if warm is not None else ''
    if frame.get('warm_too'): warm_label += ' (warm_too)'
    return (f"- {frame['take']} · {frame['beat']} · room {frame['room'] or '—'} · "
            f"frame {frame['frame']} · {frame['game_ms']:.2f} ms game ({frame['wall_ms']:.2f} ms wall)"
            f"{warm_label} · {frame['canvas_pipelines']} canvas "
            f"pipelines · first draw records {shaders or 'none'} · cache {cache} · prewarm {prewarm} · "
            f"cancelled {', '.join(cancelled) or 'no'}{uploads}")


def markdown(result):
    lines = ['# First-session hitch census', '',
             'The census samples frame wall intervals at engine boundaries. Raw intervals and overhead are in the JSON.',
             'Game time subtracts known driver work. Warm times are maxima for the same beat occurrence. '
             'Canvas counts come from RenderingServer. First draw records are same-frame candidates. '
             'The renderer does not return per-pipeline shader IDs. Cache names are directory additions '
             'since the preceding sample or phase inventory. Texture entries measure submitted image payloads '
             'or estimated imported base levels. Driver allocation and upload timings are unavailable.', '']
    if not result['native']:
        lines += ['**Headless dry run.** Process-frame route and visibility labels. Native pipeline totals are zero.', '']
    if result['route_match']:
        match = result['route_match']
        lines += [f"Demo route {match['status']} across {match['rooms']} rooms and {match['choices']} choices.", '']
    for take in result['takes']:
        name = take['take'] or f"{take['driver']} {take['profile']} {take['cache']}"
        lines += [f"## {name}", '',
                  f"Seed {take['seed']} · {take['outcome']} · {take['wall_seconds']:.2f} s · "
                  f"{take['canvas_pipelines']} canvas pipelines · {len(take['new_shader_cache_files'])} new cache files",
                  '',
                  '| Beat | Room / fixture | Visibility | Longest game ms | >100 ms | >50 ms | Canvas pipelines | New cache files |',
                  '|---|---|---|---:|---:|---:|---:|---:|']
        for beat in take['beats']:
            if not beat.get('measured', True):
                continue
            where = ' / '.join(filter(None, (beat['room'], beat['tour_stop']))) or '—'
            visibility = ', '.join(beat['visibilities'])
            longest = beat['game_longest_ms']
            maximum = f'{longest:.2f}' if longest is not None else '≤50'
            lines.append(f"| {beat['beat']} | {where} | {visibility} | {maximum} | "
                         f"{beat['game_over_100_ms']} | {beat['game_over_50_ms']} | {beat['canvas_pipelines']} | "
                         f"{len(beat['phase_cache_files'])} |")
        lines.append('')
        if take['cover_times_ms'] is not None:
            lines += [f"Cover game time by kind (ms) {take['cover_times_ms']}",
                      f"Maximum single covered game interval (ms) {take['cover_max_game_ms']}",
                      f"Covered frames over {COVER_FRAME_LIMIT_MS} ms {len(take['covered_over_limit'])} "
                      f"· peak canvas pipelines per covered frame {take['covered_pipeline_peak']}", '']
    if result['demo_comparison']:
        lines += ['## Cold versus warm demo', '',
                  '| Beat | Room | Occurrence | Canvas pipelines cold / warm | Cache files cold / warm |',
                  '|---|---|---:|---:|---:|']
        for row in result['demo_comparison']:
            a, b = row['cold'], row['warm']
            pipelines = ' / '.join(str(arm['canvas_pipelines']) if arm else '—' for arm in (a, b))
            files = ' / '.join(str(len(arm['phase_cache_files'])) if arm else '—' for arm in (a, b))
            lines.append(f"| {row['beat']} | {row['room'] or '—'} | {row['occurrence']} | {pipelines} | {files} |")
        lines.append('')
    for heading, key in [('Visible first-use frames over 100 ms (r1 fix list)', 'fix_list'),
                         ('Covered frames over 1,000 ms', 'covered_stalls'),
                         ('Visible frames over 100 ms without observed first-use work', 'visible_other'),
                         ('Title frames over 100 ms', 'title'),
                         ('Frames over 100 ms with unknown visibility', 'unknown_visibility')]:
        lines += ['## ' + heading, '']
        lines += [frame_markdown(row) for row in result[key]] or ['None observed.']
        lines.append('')
    return '\n'.join(lines)


def recipe_catalog_markdown(catalog):
    if not catalog:
        return ''
    lines = ['## Canvas prewarm recipes', '',
             'Continue-only baseline recipes are charged if moved under cover for a new run.',
             f"Estimate source: {catalog['estimate_source']}.", '',
             '| Recipe | Class | Continue-only baseline | Estimate ms | Source frame |',
             '|---|---|---|---:|---|']
    for name, row in sorted(catalog['recipes'].items()):
        estimate = row['estimate']
        frame = f"{estimate['take']} {estimate['frame']}" if 'frame' in estimate else 'Unknown'
        lines.append(f"| {name} | {row['class']} | {'Yes' if row['baseline_continue_only'] else '—'} | "
                     f"{estimate['usec'] / 1000:.3f} | {frame} |")
    lines += ['', '### Recipes with a higher covered cost', '']
    for name, cost in catalog['defer_when_budget_short'].items():
        lines.append(f"- {name} · {cost['covered_game_ms']:.2f} ms covered at native-1203g frame "
                     f"{cost['covered_frame']} · {cost['release_game_ms']:.2f} ms visible at "
                     f"{cost['release_source']} frame {cost['release_frame']}. Left visible when the ranked spend leaves too little.")
    return '\n'.join(lines) + '\n'


def validate_recipe_catalog(catalog, frames):
    if not catalog:
        return
    recipes = catalog['recipes']
    for name, row in recipes.items():
        if row['class'] not in ('baseline', 'added') or (row['baseline_continue_only'] and row['class'] != 'baseline'):
            raise ValueError(f'{name}: expected one baseline or added class')
    for frame in frames:
        for recipe in frame.get('prewarm_submissions', []):
            if recipe['name'] not in recipes:
                raise ValueError(f"{recipe['name']}: prewarm recipe has no catalog class")


def pipeline_signatures(frame):
    return {(
        draw['shader_source'].split(' (res://', 1)[0], draw['command'], draw['blend'],
        tuple(sorted(draw['target'].items())),
    ) for draw in frame.get('pipeline_draws', [])}


def pipeline_names(frame):
    return sorted({f"{draw['shader_source']} · {draw['command']}" for draw in frame.get('pipeline_draws', [])})


def compare_visible(candidate, release):
    matched = [beat for beat in compare_beats(candidate, release) if beat['cold'] and beat['warm']]
    by_arm = {}
    for arm, take in (('cold', candidate), ('warm', release)):
        by_beat = {}
        for frame in take.get('frames', []):
            if frame['visibility'] == 'visible':
                by_beat.setdefault(frame['beat_index'], []).append(frame)
        by_arm[arm] = by_beat
    totals = {'cold': {'frames': 0, 'game_ms': 0.0}, 'warm': {'frames': 0, 'game_ms': 0.0}}
    regressions = []
    for beat in matched:
        peaks = {}
        for arm, by_beat in by_arm.items():
            frames = by_beat.get(beat[arm]['index'], [])
            slow = [frame for frame in frames if frame['game_ms'] > 100.0]
            totals[arm]['frames'] += len(slow)
            totals[arm]['game_ms'] += sum(frame['game_ms'] for frame in slow)
            peaks[arm] = max(frames, key=lambda frame: frame['game_ms'], default={})
        current = beat['cold'].get('visible_game_longest_ms') or 0.0
        baseline = beat['warm'].get('visible_game_longest_ms') or 0.0
        if current <= max(100.0, baseline):
            continue
        a, b = peaks['cold'], peaks['warm']
        left, right = pipeline_signatures(a), pipeline_signatures(b)
        variance = (bool(left) and left == right and a['canvas_pipelines'] == b['canvas_pipelines']
                    and not a.get('unattributed_pipelines') and not b.get('unattributed_pipelines'))
        regressions.append({key: beat[key] for key in ('beat', 'room', 'occurrence')}
                           | {'candidate_ms': current, 'release_ms': baseline,
                              'candidate_pipelines': pipeline_names(a), 'release_pipelines': pipeline_names(b),
                              'candidate_unattributed': a.get('unattributed_pipelines', 0),
                              'release_unattributed': b.get('unattributed_pipelines', 0),
                              'compile_variance': variance})
    return {'candidate': totals['cold'], 'release': totals['warm']}, regressions


def loading_prepare_strata(take):
    total = sum(beat.get('cover_times_ms', {}).get('loading_cover', 0.0)
                for beat in take.get('beats', []) if beat['beat'] == 'loading/prepare')
    frames = [frame for frame in take.get('frames', [])
              if frame['beat'] == 'loading/prepare' and frame['visibility'] == 'loading_cover']
    work, neither = [], []
    for frame in frames:
        found_work = frame.get('prewarm_submissions') or frame.get('new_shader_cache_files')
        (work if found_work else neither).append({'frame': frame['frame'], 'game_ms': frame['game_ms']})
    return {'work_frames': work, 'work_ms': sum(row['game_ms'] for row in work),
            'neither_frames': neither,
            'neither_ms': total - sum(row['game_ms'] for row in work),
            'unretained_ms': total - sum(row['game_ms'] for row in work + neither)}


def compare_covered_time(candidate, release, dwell_seconds=None, *, warm=False, cold_budget_ms=None):
    cache_mode = 'warm' if warm else 'cold'
    start_caches = [take.get('shader_cache_files_at_launch', []) for take in (candidate, release)]
    valid_caches = (all(start_caches) or not candidate['native']) if warm else not any(start_caches)
    if (candidate['seed'] != release['seed'] or candidate['profile'] != release['profile']
            or candidate['seconds_cap'] != release['seconds_cap']
            or candidate['native'] != release['native']
            or candidate['bundle_id'] == release['bundle_id'] or candidate['home'] == release['home']
            or candidate['cache'] != cache_mode or release['cache'] != cache_mode or not valid_caches):
        raise ValueError(f'covered A/B requires matching {cache_mode} demo arms with independent bundles and HOMEs')
    dwell = [take.get('title_dwell') for take in (candidate, release)]
    requested = dwell_seconds * 1000 if dwell_seconds is not None else 6000
    if (dwell_seconds is not None or any(dwell)) and any(
            not arm or abs(arm['requested_ms'] - requested) > 0.01 or arm['observed_ms'] is None
            or arm['observed_ms'] + 0.001 < requested for arm in dwell):
        raise ValueError(f'covered A/B requires completed {requested:,g} ms title dwells')
    route = compare_route(candidate, release)
    summaries = {}
    for arm, take in (('candidate', candidate), ('release', release)):
        totals = take['cover_times_ms']
        maxima = take['cover_max_game_ms']
        latency = take['begin_to_first_reveal_ms']
        if totals is None or maxima is None or latency is None or 'loading_cover' not in totals:
            raise ValueError(f'{arm}: missing covered-time or first-reveal witness')
        longest = max((maxima.get(kind, 0.0) for kind in COVERED), default=0.0)
        summaries[arm] = {
            'game_ms_by_kind': totals,
            'budget_game_ms': sum(totals.get(kind, 0.0) for kind in COVERED),
            'longest_covered_game_ms': longest,
            'max_title_game_ms': maxima.get('title'),
            'title_idle_game_ms': totals.get('title_idle', 0.0),
            'title_dwell': take.get('title_dwell'),
            'prewarm_guard': take.get('prewarm_guard'),
            'canvas_pipelines': take.get('canvas_pipelines'),
            'begin_to_first_reveal_wall_ms': latency,
            'frame_limit_met': longest <= COVER_FRAME_LIMIT_MS,
            'title_frame_limit_met': maxima.get('title', 0.0) <= COVER_FRAME_LIMIT_MS,
        }
    by_kind_delta = {
        kind: summaries['candidate']['game_ms_by_kind'].get(kind, 0.0)
        - summaries['release']['game_ms_by_kind'].get(kind, 0.0)
        for kind in ('loading_cover', 'door_cover')
    }
    delta = sum(by_kind_delta.values())
    totals, matched_visible = compare_visible(candidate, release)
    for arm, summary in summaries.items():
        summary['matched_visible_over_100_ms'] = totals[arm]
    loading_costs = candidate.get('loading_prewarm_us')
    loading_accounting = None
    if loading_costs is not None:
        loading_accounting = {f'{key}_ms': loading_costs[key] / 1000
                              for key in ('billed_draws', 'setup', 'waits')}
        if 'work_overhead' in loading_costs:
            loading_accounting['work_overhead_ms'] = loading_costs['work_overhead'] / 1000
        if candidate.get('first_run_extra_us') is not None:
            loading_accounting['first_run_extra_ms'] = candidate['first_run_extra_us'] / 1000
        loading_accounting['unbilled_remainder_ms'] = by_kind_delta['loading_cover'] - sum(loading_accounting.values())
    budget = AB_BUDGET_MS if dwell_seconds is not None else COVER_BUDGET_MS
    if cold_budget_ms is not None:
        budget = cold_budget_ms
    if warm:
        budget = WARM_AB_BUDGET_MS
    return {**summaries, 'route_match': route, 'delta_game_ms': delta, 'budget_ms': budget,
            'frame_limit_ms': COVER_FRAME_LIMIT_MS, 'budget_met': delta <= budget,
            'delta_ms_by_kind': by_kind_delta,
            'loading_accounting': loading_accounting,
            'loading_prepare_strata': {arm: loading_prepare_strata(take)
                                       for arm, take in (('candidate', candidate), ('release', release))},
            'matched_visible_regressions_over_100_ms': [row for row in matched_visible if not row['compile_variance']],
            'matched_compile_variance_over_100_ms': [row for row in matched_visible if row['compile_variance']],
            'dwell_seconds': dwell_seconds, 'warm': warm, 'native': candidate['native']}


def rank_covered_moves(reference, candidate):
    """Attribute only observed draws. A shared draw interval is prorated by recipe."""
    submissions = {}
    for frame in candidate['frames']:
        visibility = frame['visibility']
        title_idle = visibility == 'title' and 'title_idle' in frame['prewarm']['active_phases']
        if not title_idle and visibility not in COVERED:
            continue
        recipes = [recipe['name'] for recipe in frame.get('prewarm_submissions', [])]
        if not recipes:
            continue
        cost = (frame['draw_ms'] or 0.0) / len(recipes) if frame['canvas_pipelines'] else 0.0
        for name in recipes:
            submissions.setdefault(name, ('title_idle' if title_idle else visibility, cost))
    rows = []
    for rank, old in enumerate(sorted(reference, key=lambda row: -row['game_ms']), start=1):
        placed = {name: submissions[name] for name in old['recipes'] if name in submissions}
        locations = {name: placed[name][0] if name in placed else 'left_visible' for name in old['recipes']}
        rows.append({'rank': rank, **old, 'placements': locations,
                     'covered_cost_ms': sum(cost for where, cost in placed.values() if where in COVERED),
                     'title_cost_ms': sum(cost for where, cost in placed.values() if where == 'title_idle')})
    return rows


def added_placements(take):
    """Derive placement from witnessed samples, including paid Continue-only rows."""
    catalog = take['recipe_catalog']['recipes']
    added = {name for name, recipe in catalog.items()
             if recipe['class'] == 'added' or recipe['baseline_continue_only']}
    title = list(take['added_samples'].get('title_idle', {}))
    loading_names = dict(take['added_samples'].get('loading_cover', {}))
    loading_names.update(take['added_samples'].get('first_run_cover', {}))
    loading = [name for name in loading_names if name not in title]
    costs = take.get('loading_prewarm_us') or {}
    return {'title': title, 'loading': loading, 'left': sorted(added - set(title + loading)),
            'modelled_added_cover_ms': sum(costs.get(key, 0) for key in ('billed_draws', 'work_overhead')) / 1000}


def loading_accounting_line(ab):
    ledger = ab.get('loading_accounting')
    if ledger is None:
        return ''
    return (f"loading_delta_ms={ab['delta_ms_by_kind']['loading_cover']:+.2f} "
            f"billed_draws_ms={ledger['billed_draws_ms']:.2f} setup_ms={ledger['setup_ms']:.2f} "
            f"waits_ms={ledger['waits_ms']:.2f} work_overhead_ms={ledger.get('work_overhead_ms', 0.0):.2f} "
            f"first_run_extra_ms={ledger.get('first_run_extra_ms', 0.0):.2f} "
            f"unbilled_remainder_ms={ledger['unbilled_remainder_ms']:+.2f}")


def covered_ab_markdown(ab):
    dwell = ab['dwell_seconds']
    label = f" · {dwell:.1f} s dwell" if dwell is not None else ''
    heading = 'Warm covered-time A/B' if ab['warm'] else 'Covered-time A/B'
    lines = [f'## {heading}{label}', '',
             f"The {ab['budget_ms']:,} ms budget includes loading and door cover game time.",
             'The route comparison covers the common prefix when an arm stops at the time cap.', '',
             '| Arm | Loading ms | Door ms | Total covered ms | Title idle ms | Longest covered ms | Begin to reveal wall ms | Visible >100 ms | Visible sum ms |',
             '|---|---:|---:|---:|---:|---:|---:|---:|---:|']
    for arm in ('candidate', 'release'):
        row = ab[arm]
        by_kind = row['game_ms_by_kind']
        visible = row['matched_visible_over_100_ms']
        lines.append(f"| {arm} | {by_kind.get('loading_cover', 0):.2f} | {by_kind.get('door_cover', 0):.2f} | "
                     f"{row['budget_game_ms']:.2f} | {row['title_idle_game_ms']:.2f} | {row['longest_covered_game_ms']:.2f} | "
                     f"{row['begin_to_first_reveal_wall_ms']:.2f} | {visible['frames']} | {visible['game_ms']:.2f} |")
    lines.append('')
    for arm in ('candidate', 'release'):
        row = ab[arm]
        guard = row['prewarm_guard'] or {}
        lines.append(f"- {arm.title()} · {row['canvas_pipelines']} canvas pipelines · "
                     f"uncovered={len(guard.get('uncovered', []))} · "
                     f"covered frame limit met={row['frame_limit_met']} · title frame limit met={row['title_frame_limit_met']}")
    lines.append('')
    for label, key in [('Regression', 'matched_visible_regressions_over_100_ms'),
                        ('Compile variance', 'matched_compile_variance_over_100_ms')]:
        for row in ab[key]:
            left, right = (', '.join(row[f'{arm}_pipelines']) or 'none observed' for arm in ('candidate', 'release'))
            lines.append(f"- {label} · {row['beat']} {row['room']} #{row['occurrence']} · "
                         f"candidate {row['candidate_ms']:.2f} ms ({left}; {row['candidate_unattributed']} unattributed) · "
                         f"release {row['release_ms']:.2f} ms ({right}; {row['release_unattributed']} unattributed)")
    for arm in ('candidate', 'release'):
        row = ab[arm]
        if row['title_dwell']:
            lines.append(f"{arm.title()} title dwell requested {row['title_dwell']['requested_ms']:.0f} ms, "
                         f"observed {row['title_dwell']['observed_ms']:.2f} ms.")
    if ab.get('ranked_moves'):
        lines += ['', '### Native-1203f visible freezes in release order', '',
                  'Covered cost is the measured draw interval divided among submitted recipes. '
                  'An unwitnessed recipe is listed as left visible.', '',
                  '| Rank | Release beat / room / frame | Release ms | Observed recipe placement | Covered cost ms |',
                  '|---:|---|---:|---|---:|']
        for row in ab['ranked_moves']:
            locations = '; '.join(f'{name} — {where.replace("_", " ")}' for name, where in row['placements'].items())
            lines.append(f"| {row['rank']} | {row['beat']} {row['room']} · {row['frame']} | "
                         f"{row['game_ms']:.2f} | {locations} | {row['covered_cost_ms']:.2f} |")
    delta = ab['delta_ms_by_kind']
    if loading_accounting_line(ab):
        lines += ['', 'Loading accounting includes the whole paid presentation interval and '
                  'post-ready prewarm wait. The remainder includes baseline, live work and run variance.',
                  '', f'`{loading_accounting_line(ab)}`']
    if 'added_placements' in ab:
        model = ab['added_placements']
        lines += ['', f"Headless added cover cost model {model['modelled_added_cover_ms']:.3f} ms."]
        for phase in ('title', 'loading', 'left'):
            lines.append(f"- {phase.title()} · " + (', '.join(model[phase]) or 'none'))
    if ab['dwell_seconds'] == 1.0 and not ab['warm']:
        lines += ['', 'Loading/prepare split by prewarm submission or new cache file. '
                  'Frames with neither are reported as variance. Short intervals omitted from the trace '
                  'are included in the totals.', '']
        for arm, strata in ab['loading_prepare_strata'].items():
            for key, label in (('work', 'prewarm or cache'), ('neither', 'variance')):
                frames = ', '.join(f"{r['frame']} ({r['game_ms']:.2f} ms)" for r in strata[f'{key}_frames'])
                lines.append(f"- {arm} · {label} · {strata[f'{key}_ms']:.2f} ms · {frames}")
            lines.append(f"  Unretained variance {strata['unretained_ms']:.2f} ms.")
    return '\n'.join(lines + ['', f"Covered game time delta {ab['delta_game_ms']:+.2f} ms "
                               f"(loading {delta['loading_cover']:+.2f} ms, door {delta['door_cover']:+.2f} ms).",
                               'Native timing.' if ab['native'] else 'Headless timing only.', ''])


def generate_first_session(directories, output, *, paired=False, dwell_pairs=(), warm_pair=None, cold_budget_ms=None):
    takes = [reduce_take(path) for path in directories]
    ab_requested = len(takes) == 4 and takes[3]['take'] == 'release-cold'
    native = all(take['native'] for take in takes)
    route_match, comparison = None, []
    route_error = None
    if paired:
        try:
            route_match, comparison = validate_pair(takes[:3] if ab_requested or dwell_pairs else takes)
        except ValueError as error:
            route_error = str(error)
    result = {'schema': 1, 'native': native, 'takes': takes, 'route_match': route_match,
              'route_error': route_error, 'demo_comparison': comparison,
              **select_frames(takes[:3] if ab_requested or dwell_pairs else takes)}
    comparisons = []
    by_path = dict(zip(directories, takes))
    if dwell_pairs:
        comparisons = [(dwell, by_path[candidate], by_path[release]) for dwell, candidate, release in dwell_pairs]
    elif ab_requested:
        comparisons = [(None, takes[0], takes[3])]
    if comparisons:
        reference = read_json(Path(__file__).with_name('release_rank_1203f.json'))
        rows = []
        for dwell, candidate, release in comparisons:
            row = compare_covered_time(candidate, release, dwell, cold_budget_ms=cold_budget_ms)
            row['ranked_moves'] = rank_covered_moves(reference, candidate)
            if not candidate['native'] and candidate['recipe_catalog'] and candidate['added_samples'] is not None:
                row['added_placements'] = added_placements(candidate)
            rows.append(row)
        if dwell_pairs:
            result['covered_ab_by_dwell'] = rows
        else:
            result['covered_ab'] = rows[0]
    else:
        rows = []
    if warm_pair:
        candidate_warm, release_warm = (by_path[path] for path in warm_pair)
        _, _, release_cold = comparisons[-1]
        if (release_cold['bundle_id'], release_cold['home']) != (release_warm['bundle_id'], release_warm['home']):
            raise ValueError('release warm control did not reuse its cold bundle and HOME')
        compare_route(release_cold, release_warm)
        result['warm_covered_ab'] = compare_covered_time(candidate_warm, release_warm, 6.0, warm=True)
        rows = [*rows, result['warm_covered_ab']]
    if not native:
        for key in ('fix_list', 'covered_stalls', 'visible_other', 'title', 'unknown_visibility'):
            result[key] = []
    output.mkdir(parents=True, exist_ok=True)
    with (output / 'first-session.json').open('w') as stream:
        json.dump(result, stream, indent=2)
        stream.write('\n')
    catalog = next((take['recipe_catalog'] for take in takes if take['recipe_catalog']), {})
    (output / 'first-session.md').write_text(markdown(result)
        + '\n' + recipe_catalog_markdown(catalog)
        + ''.join('\n' + covered_ab_markdown(row) for row in rows)
        + (f'\nRoute error: {route_error}\n' if route_error else ''))
    with (output / 'route.log').open('w') as log:
        if route_match:
            print(f"FIRST SESSION ROUTE: {route_match['status']} rooms={route_match['rooms']} choices={route_match['choices']}", file=log)
        for take in takes:
            dwell = take['title_dwell'] or {}
            print(f"FIRST SESSION TAKE: {take['take']} seed={take['seed']} outcome={take['outcome']} "
                  f"rooms={len(take['route']['rooms'])} choices={len(take['route']['choices'])} "
                  f"dwell_ms={dwell.get('requested_ms', 0)}", file=log)
    with (output / 'visibility.log').open('w') as log:
        for take in takes:
            for visibility in ['unknown', 'title', 'loading_cover', 'door_cover', 'visible']:
                count = sum(visibility in beat['visibilities'] for beat in take['beats'])
                if count:
                    print(f"FIRST SESSION VISIBILITY: take={take['take']} visibility={visibility} beats={count}", file=log)
    with (output / 'catalog.log').open('w') as log:
        print(f"FIRST SESSION CATALOG: takes={len(takes)} pipelines={sum(take['canvas_pipelines'] for take in takes)} renderer={'native' if native else 'headless'}", file=log)
    for name in ('route.log', 'visibility.log', 'catalog.log'):
        print((output / name).read_text(), end='', flush=True)
    for ab in rows:
        tag = 'WARM COVERED A/B' if ab['warm'] else 'COVERED A/B'
        print(f"FIRST SESSION {tag}: dwell_s={ab['dwell_seconds']} delta_ms={ab['delta_game_ms']:+.2f} "
              f"budget_ms={ab['budget_ms']} budget_met={ab['budget_met']} renderer={'native' if native else 'headless'}",
              flush=True)
        if loading_accounting_line(ab):
            print(f"FIRST SESSION LOADING ACCOUNTING: dwell_s={ab['dwell_seconds']} warm={ab['warm']} "
                  + loading_accounting_line(ab), flush=True)
        if 'added_placements' in ab:
            placements = ab['added_placements']
            for phase in ('title', 'loading', 'left'):
                print(f"FIRST SESSION ADDED: dwell_s={ab['dwell_seconds']} {phase}="
                      + (', '.join(placements[phase]) or 'none'), flush=True)
            print(f"FIRST SESSION ADDED COVER MODEL: dwell_s={ab['dwell_seconds']} "
                  f"modelled_ms={placements['modelled_added_cover_ms']:.3f}", flush=True)
    if route_error:
        raise ValueError(route_error)
    return result
