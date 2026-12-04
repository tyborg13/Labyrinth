"""Unit-local tooling checks; writes only TemporaryDirectory outputs.

Kept in the owned tools directory, outside the product-suite inventory.
Run: python3 -m unittest discover -s tools/hitch_census -p 'test_*.py' -v
"""
import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

import census
from first_session import AB_TITLE_DWELLS
from first_session_report import (annotate, compare_covered_time, compare_route, compare_visible,
                                  rank_covered_moves, recipe_catalog_markdown, validate_recipe_catalog)
import host_load
import report

FIXTURE = Path(__file__).parent / 'fixtures/report_trace.jsonl'
TOUR_COVERAGE = {
    'playback:craghide': {'rounds': 3, 'activations': 4,
                          'intents_before_pass': ['upheaval', 'groundsplit', 'crushing_rush']},
    'playback:gust': {'rounds': 3, 'activations': 3},
    'playback:lightning_storm': {'rounds': 3, 'activations': 3},
    'playback:tharokh': {'rounds': 3, 'activations': 3,
                         'intents_before_pass': ['stonewake', 'worldspine_claw', 'bedrock_breath']},
    'table:difficulty_table': {'depth': 20},
}


class ReportTest(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)

    def run_fixture(self, name='cold', native=True, **extra):
        directory = self.root / name
        directory.mkdir()
        raw = FIXTURE.read_text().replace('"native":true', f'"native":{str(native).lower()}')
        (directory / 'frames.jsonl').write_text(raw)
        path = directory / 'run.json'
        path.write_text(json.dumps(dict(driver=extra.pop('driver', 'whole'), seed=83, cache=name, profile='normal',
                                        replay='cd /repo && census replay', **extra)))
        return path

    def test_thresholds_clusters_nearest_rank_and_replay(self):
        result = report.generate([self.run_fixture()], self.root / 'report')
        self.assertEqual(len(result['clusters']), 2)
        first = result['clusters'][0]
        self.assertEqual(first['count'], 2)
        # The fixture's ~14 µs observer callbacks are subtracted from game time.
        self.assertAlmostEqual(first['max'], 120, delta=0.05)
        self.assertAlmostEqual(first['p99'], 120, delta=0.05)
        self.assertEqual(first['over_ms'], {'33.3': 2, '50.0': 1, '100.0': 1})
        self.assertEqual(first['first']['decision'], 2)
        self.assertEqual(first['first']['replay'], 'cd /repo && census replay')
        self.assertAlmostEqual(first['severity_ms'], 93.4, delta=0.05)
        slow = (self.root / 'report/slow_frames.jsonl').read_text().splitlines()
        self.assertEqual(len(slow), 3)
        self.assertEqual(json.loads(slow[2])['focused'], False)
        self.assertAlmostEqual(result['situations'][0]['p50'], 40, delta=0.05)
        self.assertAlmostEqual(result['situations'][0]['p99.9'], 120, delta=0.05)

    def test_comparisons_keep_cache_and_qos_separate(self):
        cold = self.run_fixture()
        warm = self.run_fixture('warm')
        result = report.generate([cold, warm], self.root / 'report')
        self.assertEqual(len(result['situations']), 4)
        text = (self.root / 'report/report.md').read_text()
        self.assertIn('Cold normal | Warm normal | Cold background | Warm background', text)

    def test_headless_excluded(self):
        result = report.generate([self.run_fixture(native=False)], self.root / 'report')
        self.assertEqual(result['situations'], [])
        self.assertEqual(len(result['rejected']), 1)

    def test_quick_headless_tour_catalog_carries_load_condition(self):
        sample = dict(logical_cpus=8, load_average=[1, 2, 3], other_godot_pids=[22],
                      census_godot_cpu_share_pct=10, other_godot_cpu_share_pct=3, external_cpu_share_pct=8)
        path = self.run_fixture(native=False, driver='tour', preset='quick', headless_standin=True,
                                load_condition=host_load.condition([sample]), host_load_samples=[sample])
        (path.parent / 'receipt.json').write_text(json.dumps(dict(
            outcome='tour_complete', coverage={'stop:tharokh': True, 'playback:tharokh': TOUR_COVERAGE['playback:tharokh']})))
        result = report.generate([path], self.root / 'report', headless_standin=True)
        self.assertEqual(result['rejected'], [])
        self.assertTrue(result['named_hitch_catalog'])
        self.assertEqual(result['load_condition'], 'under load')
        rendered = (self.root / 'report/report.md').read_text()
        self.assertIn('All numeric results in this catalog: under load', rendered)
        self.assertIn('1.00 / 2.00 / 3.00 | 1 | 10.00 / 3.00 / 8.00', rendered)
        self.assertIn('This stand-in has no renderer timing', rendered)
        self.assertLess(rendered.index('## Named hitch catalog'), rendered.index('## Capture receipts'))
        first = json.loads((self.root / 'report/slow_frames.jsonl').read_text().splitlines()[0])
        self.assertEqual(first['load_condition'], 'under load')

    def test_then_now_uses_subthreshold_cells_and_leaves_unlisted_cells_unknown(self):
        path = self.run_fixture('warm', load_condition='under load')
        previous = report.generate([path], self.root / 'old')
        hitch = previous['named_hitch_catalog'].pop()
        previous['below_hitch_threshold'].append({
            **hitch, 'over_ms': {'50.0': 0, '100.0': 0}, 'p99': 20, 'max': 21,
        })
        previous['named_hitch_catalog'].append({**hitch, 'profile': 'background'})
        current = report.generate([path], self.root / 'report', old_catalog=previous)
        rows = [row for row in current['comparison']['rows'] if row['hitch_id'] == hitch['hitch_id']]
        self.assertEqual([row['profile'] for row in rows], ['background', 'normal'])
        self.assertIsNone(rows[0]['now'])
        self.assertEqual(rows[1]['then'], dict(count_over_50_ms=0, count_over_100_ms=0, p99_ms=20, max_ms=21))
        self.assertEqual(rows[1]['now']['count_over_50_ms'], hitch['over_ms']['50.0'])
        self.assertIn('Load, route coverage and capture length can differ',
                      (self.root / 'report/report.md').read_text())

    def test_quick_native_background_uses_taskpolicy_and_bounded_runner(self):
        from types import SimpleNamespace
        args = SimpleNamespace(output=self.root, task_id='cen-02', mode='quick',
                               seconds=census.QUICK_DEMO_SECONDS, first_boss=False, stop_after=0)
        with patch.object(census.platform, 'system', return_value='Darwin'), patch.object(census.shutil, 'which', return_value='taskpolicy'):
            command = census.command(args, 'demo', 7, 'background', 'example', self.root / 'run', 'on')
        self.assertEqual(command[:3], ['taskpolicy', '-c', 'background'])
        self.assertIn('--quick', command)
        self.assertIn('--seed=7', command)
        self.assertNotIn('--headless-smoke', command)
        caps = (3 * census.QUICK_DEMO_SECONDS + census.QUICK_TOUR_SECONDS
                + 4 * census.QUICK_RUNNER_MARGIN_SECONDS)
        self.assertLessEqual(caps, census.QUICK_DEADLINE_SECONDS)
        self.assertLess(census.QUICK_DEADLINE_SECONDS, 30 * 60)

    def test_quick_demo_runner_timeout_keeps_valid_prefix(self):
        from types import SimpleNamespace
        args = SimpleNamespace(output=self.root, disk_cap_gb=10, task_id='cen-02', tag='quick',
                               mode='quick', headless_standin=False, demo_seconds=480,
                               seconds=480, first_boss=False, stop_after=0)
        (self.root / 'homes/demo').mkdir(parents=True)

        def launch(*unused, **kwargs):
            directory = next((self.root / 'runs').iterdir())
            kwargs['stdout'].write('error: command timed out\n')
            (directory / 'viewport.json').write_text('{"status":"accepted"}')
            (directory / 'frames.jsonl').write_text(FIXTURE.read_text() + '{"partial":')
            return SimpleNamespace(pid=4, poll=lambda: 124, returncode=124)

        with patch.object(census.subprocess, 'Popen', side_effect=launch), patch.object(census, 'guard'), \
                patch.object(census.host_load, 'Sampler'):
            directory = census.run_one(args, 'demo', 7, 'normal', 'warm', 'demo')
        result = report.generate([directory / 'run.json'], self.root / 'catalog')
        self.assertEqual(result['rejected'], [])
        self.assertEqual(result['runs'][0]['outcome'], 'runner_time_limit')
        self.assertTrue(result['runs'][0]['partial_trace'])
        self.assertTrue(result['named_hitch_catalog'])

    def test_headless_tour_coverage_printed_without_renderer_rows(self):
        path = self.run_fixture(native=False, driver='tour', ground_fx='off')
        (path.parent / 'receipt.json').write_text(json.dumps(dict(
            outcome='tour_complete', coverage=TOUR_COVERAGE)))
        result = report.generate([path], self.root / 'report')
        rendered = (self.root / 'report/report.md').read_text()
        self.assertIn('## Fixture coverage', rendered)
        for label, coverage in TOUR_COVERAGE.items():
            self.assertIn(f"| off | {label.split(':', 1)[1]} | {json.dumps(coverage, sort_keys=True)} |", rendered)
        self.assertEqual(result['situations'], [])
        self.assertEqual(result['named_hitch_catalog'], [])
        self.assertIn('headless trace', result['rejected'][0]['reason'])

    def test_tour_missing_fixture_rejected_despite_successful_exit(self):
        path = self.run_fixture(driver='tour', returncode=0)
        coverage = {key: value for key, value in TOUR_COVERAGE.items() if key != 'playback:gust'}
        (path.parent / 'receipt.json').write_text(json.dumps(dict(
            outcome='tour_complete', coverage=coverage)))
        result = report.generate([path], self.root / 'report')
        self.assertEqual(result['named_hitch_catalog'], [])
        self.assertIn('missing fixture coverage: gust', result['rejected'][0]['reason'])

    def test_collector_stops_and_keeps_failed_tour_receipt(self):
        from types import SimpleNamespace
        args = SimpleNamespace(output=self.root, disk_cap_gb=10, tag='test',
                               seconds=420, first_boss=False, stop_after=0)

        def launch(*unused, **kwargs):
            directory = next((self.root / 'runs').iterdir())
            kwargs['stdout'].write('HITCH CENSUS RESULT: tour outcome=time_limit\n')
            (directory / 'receipt.json').write_text(json.dumps(dict(
                outcome='time_limit', errors=['Tour stopped with missing coverage'], coverage={})))
            return SimpleNamespace(returncode=1, poll=lambda: 1)

        with patch.object(census, 'guard'), patch.object(census, 'subprocess') as process:
            process.Popen.side_effect = launch
            with self.assertRaisesRegex(RuntimeError, 'tour missing fixture coverage'):
                census.run_one(args, 'tour', 83, 'normal', 'cold', 'test-run')
        metadata = json.loads(next((self.root / 'runs').glob('*/run.json')).read_text())
        self.assertEqual(metadata['outcome'], 'time_limit')
        self.assertEqual(metadata['returncode'], 1)
        self.assertFalse(metadata['measured'])

    def test_truncated_tail_allowed_but_corrupt_interior_rejected(self):
        path = self.root / 'trace.jsonl'
        path.write_text(FIXTURE.read_text() + '[6,')
        self.assertEqual(len(list(report.frames(path))), 5)
        path.write_text(FIXTURE.read_text() + 'broken\n[6,')
        with self.assertRaisesRegex(ValueError, 'Corrupt trace'):
            list(report.frames(path))

    def test_invalid_schema_and_row_shape(self):
        path = self.root / 'trace.jsonl'
        path.write_text(FIXTURE.read_text().replace('"schema":1', '"schema":99'))
        with self.assertRaisesRegex(ValueError, 'Unsupported'):
            list(report.frames(path))
        path.write_text(FIXTURE.read_text() + '[6]\n')
        with self.assertRaisesRegex(ValueError, 'column count'):
            list(report.frames(path))

    def test_empty_stats(self):
        self.assertIsNone(report.stats([])['p99'])
        self.assertEqual(report.stats([1])['p99.9'], 1)

    def test_primer_and_calibration_excluded_from_gameplay(self):
        primer = self.run_fixture('cold', primer=True)
        calibration = self.run_fixture('warm')
        metadata = json.loads(calibration.read_text())
        metadata.update(driver='calibration', trace_mode='on')
        calibration.write_text(json.dumps(metadata))
        (calibration.parent / 'receipt.json').write_text(json.dumps({'calibration_intervals_ms': [10, 20, 30]}))
        result = report.generate([primer, calibration], self.root / 'report')
        self.assertEqual(result['clusters'], [])
        self.assertEqual(result['situations'], [])
        self.assertEqual(result['calibration']['warm']['normal:on']['p50'], 20)

    def test_native_command_uses_required_runner_and_no_fixed_fps(self):
        from types import SimpleNamespace
        args = SimpleNamespace(output=self.root, task_id='cen-01', seconds=900, first_boss=True, stop_after=3)
        command = census.command(args, 'whole', 83, 'normal', 'example', self.root / 'run', 'on')
        self.assertIn('tools/godot_task_runner.py', command)
        self.assertEqual(command[command.index('--task-id') + 1], 'cen-01')
        self.assertIn('--windowed', command)
        self.assertIn('1280x800', command)
        self.assertEqual(command[command.index('--position') + 1], '24,24')
        self.assertNotIn('--headless', command)
        self.assertNotIn('--fixed-fps', command)
        self.assertIn('--first-boss', command)
        self.assertIn('--stop-after=3', command)

    def test_deck_override_is_copy_only_and_preserves_release_canvas(self):
        import configparser
        census.write_window_override(self.root)
        config = configparser.ConfigParser()
        config.read(self.root / 'override.cfg')
        display = config['display']
        self.assertEqual(display['window/size/mode'], '0')
        self.assertEqual(display['window/size/window_width_override'], '1280')
        self.assertEqual(display['window/size/window_height_override'], '800')
        self.assertEqual(display['window/dpi/allow_hidpi'], 'false')
        self.assertEqual(display['window/stretch/mode'], '"canvas_items"')
        self.assertEqual(display['window/stretch/aspect'], '"expand"')
        self.assertEqual(display['window/stretch/scale'], '1.15')
        self.assertNotIn('window/size/viewport_width', display)
        with self.assertRaisesRegex(RuntimeError, 'project copy'):
            census.write_window_override(census.ROOT)

    def test_viewport_persisted_even_when_startup_rejects_run(self):
        from types import SimpleNamespace
        viewport = dict(root_pixel_size=[2560, 1600], root_size=[1280, 800],
                        content_scale=1.15, hidpi_allowed=True, status='rejected')
        args = SimpleNamespace(output=self.root, disk_cap_gb=10, tag='test',
                               seconds=900, first_boss=False, stop_after=0)
        def launch(*args, **kwargs):
            directory = next((self.root / 'runs').iterdir())
            (directory / 'viewport.json').write_text(json.dumps(viewport))
            return SimpleNamespace(returncode=1, poll=lambda: 1)
        with patch.object(census, 'guard'), patch.object(census, 'subprocess') as process:
            process.Popen.side_effect = launch
            with self.assertRaisesRegex(RuntimeError, 'failed run'):
                census.run_one(args, 'whole', 83, 'normal', 'cold', 'test-run')
        metadata = json.loads(next((self.root / 'runs').glob('*/run.json')).read_text())
        self.assertEqual(metadata['viewport'], viewport)
        self.assertEqual(metadata['returncode'], 1)
        self.assertEqual(metadata['env']['LABYRINTH_PROBE_WINDOW'], '1')

    def test_report_prints_observed_viewport_without_receipt(self):
        viewport = dict(pixel_measurement_version=2, root_pixel_size=[1280, 800],
                        root_texture_reported_size=[982, 614], startup_capture_us=1234, root_size=[1280, 800],
                        content_scale=1.15, content_scale_size=[1920, 1080],
                        hidpi_allowed=False, screen_scale=2.0, status='passed', pixel_count_ratio=1.0)
        run = self.run_fixture(viewport=viewport)
        result = report.generate([run], self.root / 'report')
        self.assertEqual(result['runs'][0]['viewport'], viewport)
        text = (self.root / 'report/report.md').read_text()
        self.assertIn('1280x800 / 982x614 / 1280x800', text)
        self.assertIn('1.15 / 1920x1080', text)
        self.assertIn('false / 2.0', text)
        self.assertIn('passed / 1.0 / 1234', text)

    def test_legacy_getter_is_never_labelled_as_backing_pixels(self):
        run = self.run_fixture(viewport=dict(root_pixel_size=[982, 614], root_size=[1280, 800],
                                            pixel_count_ratio=0.58881640625, status='rejected'))
        report.generate([run], self.root / 'report')
        text = (self.root / 'report/report.md').read_text()
        self.assertIn('unmeasured / 982x614 / 1280x800', text)
        self.assertIn('legacy:0.58881640625', text)

    def test_rejected_pixel_load_is_reported_but_excluded_from_frame_statistics(self):
        run = self.run_fixture(viewport=dict(root_pixel_size=[2560, 1600], content_scale=1.15,
                                            status='rejected', failure='pixel count'))
        result = report.generate([run], self.root / 'report')
        self.assertEqual(result['situations'], [])
        self.assertEqual(result['clusters'], [])
        self.assertIn('startup viewport rejected', result['rejected'][0]['reason'])
        self.assertIn('2560x1600', (self.root / 'report/report.md').read_text())

    def test_legacy_viewport_abort_excluded_without_rewriting_evidence(self):
        run = self.run_fixture(returncode=1)
        log = run.parent / 'godot.log'
        log.write_text('ERROR: HITCH TRACE: Deck viewport drift\n')
        original = run.read_bytes()
        result = report.generate([run], self.root / 'report')
        self.assertEqual(result['situations'], [])
        self.assertIn('legacy Deck viewport drift', result['rejected'][0]['reason'])
        self.assertEqual(run.read_bytes(), original)

    def test_schema2_attribution_catalog_and_loading(self):
        run = self.run_fixture()
        (run.parent / 'frames.jsonl').write_text(
            FIXTURE.with_name('report_trace_v2.jsonl').read_text())
        result = report.generate([run], self.root / 'report')
        self.assertEqual(len(result['named_hitch_catalog']), 1)
        row = result['named_hitch_catalog'][0]
        self.assertEqual(row['hitch_id'], 'combat/controller:A')
        self.assertEqual(row['count'], 4)
        self.assertEqual(row['over_ms'], {'50.0': 2, '100.0': 2})
        self.assertEqual(row['max'], 160)
        self.assertEqual(row['p99.9'], 160)
        self.assertEqual(row['raw_interval_ms']['max'], 160)
        self.assertEqual(row['mean_buckets_over50_ms'], dict(
            process=None, physics=None, pre_process=None, draw=None, subviewports=7,
            driver=5, observer=0.0))
        self.assertEqual(row['dominant_bucket'], 'n/a')
        self.assertEqual(row['pipeline_compiles'], 2)
        self.assertEqual(row['instances_added'], 3)
        # Full trace: frame 3 follows the filtered driver-only frame 2,
        # frame 5 follows the fast frame 4 (neither is a slow gameplay frame).
        self.assertEqual(row['mean_video_mem_delta_mb'], (3 + 2 + 5) / 3)
        self.assertEqual(row['worst']['frame'], 5)
        self.assertEqual(row['worst']['replay'], 'cd /repo && census replay')
        self.assertEqual(sum(r['count'] for r in result['loading']), 3)
        self.assertEqual(sum(r['count'] for r in result['situations']), 5)
        driver_situation = next(r for r in result['situations'] if r['screen'] == 'driver_only')
        self.assertEqual(driver_situation['max'], 8)
        self.assertEqual(driver_situation['raw_interval_ms']['max'], 1067)
        slow = [json.loads(line) for line in (self.root / 'report/slow_frames.jsonl').read_text().splitlines()]
        self.assertNotIn(2, [f['frame'] for f in slow])
        self.assertEqual(slow[0]['game_ms'], 130)
        self.assertEqual(slow[0]['video_mem_delta_mb'], 3)
        self.assertNotIn('RENDER_TEXTURE_MEM_USED', (self.root / 'report/report.md').read_text())
        saved = json.loads((self.root / 'report/report.json').read_text())
        self.assertEqual(saved['named_hitch_catalog'][0]['hitch_id'], 'combat/controller:A')

    def test_schema3_signal_buckets_fresh_phases_and_load_proxy(self):
        run = self.run_fixture()
        (run.parent / 'frames.jsonl').write_text(FIXTURE.with_name('report_trace_v3.jsonl').read_text())
        result = report.generate([run], self.root / 'report')
        row = result['named_hitch_catalog'][0]
        self.assertEqual(row['mean_buckets_over50_ms'], dict(process=15, physics=5, pre_process=20, draw=17.5, driver=2.5, subviewports=None, observer=0.0))
        self.assertEqual(row['top_load_paths_over50_us'], [('load:res://fixture.png', 22000)])
        self.assertEqual(row['top_post_draw_input_over50_us'], [('post_draw:fixture:resume', 10000), ('input:dispatch', 2000)])
        self.assertEqual(row['mean_explained_pre_process_over50_ms_estimate'], 6)
        self.assertEqual(row['resource_count_delta_proxy'], dict(net=1, positive=3, samples=2))
        text = (self.root / 'report/report.md').read_text()
        self.assertIn('Explained pre_process', text)
        self.assertIn('rolling-peak monitors: not frame-accurate', text)
        rows = list(report.frames(run.parent / 'frames.jsonl'))
        self.assertEqual(rows[1][1]['phase_times_us'], {})
        self.assertTrue(rows[1][1]['phase_map_was_stale'])
        self.assertEqual(rows[1][1]['resource_count_delta'], 3)
        self.assertIsNone(rows[1][1]['first_physics_frame_us'])

    def test_headless_and_legacy_phase_freshness(self):
        path = self.root / 'phases.jsonl'
        for schema in (1, 2, 3):
            for native in (True, False):
                expected = 8 if native else 7
                header = dict(schema=schema, native=native, columns=['frame', 'phase_frame', 'phase_times_us', 'monitors'])
                path.write_text('\n'.join(json.dumps(r) for r in [header, [8, expected, {'fresh': 1}, {}], [9, expected, {'stale': 100}, {}]]) + '\n')
                rows = [r for _, r in report.frames(path)]
                self.assertEqual(rows[0]['phase_times_us'], {'fresh': 1})
                self.assertEqual(rows[1]['phase_times_us'], {})

    def test_schema1_peaks_are_not_bucket_inputs_and_driver_floor(self):
        from attribution import attribute
        frame = dict(draw_interval_ms=120, cpu_ms=90, physics_ms=5, monitors={})
        buckets = attribute(frame, None)[0]['buckets_ms']
        for key in ('process', 'physics', 'pre_process', 'draw'):
            self.assertIsNone(buckets[key])
        frame['driver_cpu_us'] = {'bot_choose': 200000}
        self.assertEqual(attribute(frame, None)[0]['game_ms'], 0)
        result = report.generate([self.run_fixture()], self.root / 'report')
        row = next(r for r in result['named_hitch_catalog'] if r['hitch_id'] == 'combat/pass')
        self.assertIsNone(row['mean_buckets_over50_ms']['process'])
        self.assertIsNone(row['mean_buckets_over50_ms']['draw'])

    def test_whole_survival_defaults_are_recorded_and_forwarded(self):
        from types import SimpleNamespace
        args = SimpleNamespace(output=self.root, disk_cap_gb=10, tag='test', seconds=1800, first_boss=False, stop_after=0)
        command = census.command(args, 'whole', 84, 'normal', 'example', self.root / 'run', 'on')
        self.assertIn('--starting-health=9999', command)
        self.assertNotIn('--allow-voluntary-ends', command)
        def launch(*unused, **kwargs):
            directory = next((self.root / 'runs').iterdir())
            kwargs['stdout'].write('HITCH CENSUS RESULT: whole outcome=time_limit\n')
            (directory / 'receipt.json').write_text(json.dumps(dict(outcome='time_limit', errors=[])))
            return SimpleNamespace(returncode=0, poll=lambda: 0)
        with patch.object(census, 'guard'), patch.object(census, 'subprocess') as process:
            process.Popen.side_effect = launch
            directory = census.run_one(args, 'whole', 84, 'normal', 'cold', 'example')
        run = json.loads((directory / 'run.json').read_text())
        self.assertEqual(run['whole_settings']['starting_health'], 9999)
        self.assertTrue(run['whole_settings']['no_embrace_abandonment_voluntary_ends'])
        self.assertEqual(run['whole_settings']['time_scale'], 1)
        report.generate([directory / 'run.json'], self.root / 'report')
        self.assertIn('starting_health', (self.root / 'report/report.md').read_text())

    def test_catalog_ids_merge_across_events_and_sort_by_count_then_max(self):
        from attribution import hitch_id
        a = {'context': {'screen': 'combat', 'action': 'controller:Joypad Button 0 (A, Cross)'}}
        b = {'context': {'screen': 'combat', 'action': 'controller:Joypad Button 0 (Bottom Action, Sony Cross, Xbox A, Nintendo B)'}}
        self.assertEqual(hitch_id(a), hitch_id(b))
        result = report.generate([self.run_fixture()], self.root / 'report')
        self.assertEqual([r['hitch_id'] for r in result['named_hitch_catalog']], ['combat/pass', 'map/open'])
        self.assertEqual(result['named_hitch_catalog'][0]['count'], 3)

    def test_result_receipt_accounting_continues_after_abort_and_demo_loss(self):
        from types import SimpleNamespace
        args = SimpleNamespace(output=self.root, disk_cap_gb=10, tag='test',
                               seconds=900, first_boss=False, stop_after=0)
        for code, outcome, errors in ((250, 'time_limit', []), (1, 'demo_incomplete', ['Run ended without full demo clear'])):
            def launch(*unused, **kwargs):
                directory = max((self.root / 'runs').iterdir(), key=lambda p: p.name)
                kwargs['stdout'].write('HITCH CENSUS RESULT: demo outcome=' + outcome + '\n')
                if code == 250:
                    kwargs['stdout'].write('libc++abi: recursive_mutex lock failed\n')
                (directory / 'receipt.json').write_text(json.dumps(dict(
                    outcome=outcome, errors=errors, trace={'native': True})))
                return SimpleNamespace(returncode=code, poll=lambda: code)
            with patch.object(census, 'guard'), patch.object(census, 'subprocess') as process:
                process.Popen.side_effect = launch
                directory = census.run_one(args, 'demo', 7, 'normal', 'cold', 'test-run')
            metadata = json.loads((directory / 'run.json').read_text())
            self.assertTrue(metadata['measured'])
            self.assertEqual(metadata['returncode'], code)
            self.assertEqual(metadata['outcome'], outcome)
            self.assertEqual(metadata['errors'], errors)
            result = report.generate([directory / 'run.json'], self.root / ('report-' + str(code)))
            text = (self.root / ('report-' + str(code)) / 'report.md').read_text()
            self.assertIn(str(code) + ' / ' + outcome, text)
            if errors: self.assertIn(errors[0], text)

    def test_script_errors_override_result_and_missing_receipt_is_unmeasured(self):
        (self.root / 'godot.log').write_text('SCRIPT ERROR: broken\nHITCH CENSUS RESULT: demo\n')
        (self.root / 'receipt.json').write_text('{}')
        result = census.run_accounting(self.root, 250)
        self.assertTrue(result['script_error'])
        self.assertFalse(result['measured'])
        (self.root / 'receipt.json').unlink()
        (self.root / 'godot.log').write_text('HITCH CENSUS RESULT: demo\n')
        self.assertFalse(census.run_accounting(self.root, 0)['measured'])
        (self.root / 'godot.log').write_text('exited early\n')
        self.assertFalse(census.run_accounting(self.root, 0)['result_printed'])

    def test_redraw_thresholds_counts_remainder_and_legacy(self):
        run = self.run_fixture()
        source = FIXTURE.with_name('report_trace_v3.jsonl')
        data = [json.loads(line) for line in source.read_text().splitlines()]
        header, rows = data[0], data[1:]
        header['redraw_version'] = 1
        header['columns'] += ['redraws', 'redraw_ms_estimate', 'redraw_span_ms',
                              'redraw_polygons', 'redraw_frame']
        # First two are >50, last is ordinary; second is also >100.
        rows[1][1] = 120
        for index, row in enumerate(rows):
            row += [{'res://fixture.gd': index + 1, 'builtin:Polygon2D': 1},
                    {'res://fixture.gd': 2.5}, 4.0,
                    {'builtin:Polygon2D': {'vertices': 12, 'internal_polygons': 2}}, row[0]]
        (run.parent / 'frames.jsonl').write_text('\n'.join(json.dumps(r) for r in data) + '\n')
        result = report.generate([run], self.root / 'report')
        over50, over100 = result['redraw']
        self.assertEqual(over50['slow']['frames'], 2)
        self.assertEqual(over50['ordinary']['frames'], 1)
        self.assertEqual(over50['slow']['mean_redraws_per_frame'], 2.5)
        self.assertEqual(over50['ordinary']['mean_redraws_per_frame'], 4)
        self.assertEqual(over50['slow']['frames_with_redraw']['res://fixture.gd'], 2)
        self.assertEqual(over50['slow']['top_by_ms_estimate'], [('res://fixture.gd', 5.0)])
        self.assertEqual(over50['slow']['polygon_totals']['builtin:Polygon2D:vertices'], 24)
        self.assertEqual(over50['slow']['process_minus_outermost_phase_ms_estimate'], 30)
        self.assertEqual(over50['slow']['process_minus_outermost_phase_and_redraw_ms_estimate'], 22)
        self.assertEqual(over50['slow']['resume_phase_frames'], {'post_draw:fixture:resume': 1})
        self.assertEqual(over100['slow']['redraw_totals']['res://fixture.gd'], 2)
        self.assertEqual(result['named_hitch_catalog'][0]['redraw_span_ms'], 4)
        self.assertIn('## Redraw', (self.root / 'report/report.md').read_text())
        self.assertIn('redraw_span_ms', (self.root / 'report/report.md').read_text())
        # A stale redraw map cannot leak into either slow or ordinary totals.
        rows[1][-1] = -1
        (run.parent / 'frames.jsonl').write_text('\n'.join(json.dumps(r) for r in data) + '\n')
        result = report.generate([run], self.root / 'stale-report')
        self.assertEqual(result['redraw'][0]['slow']['frames'], 1)
        legacy = self.run_fixture('legacy')
        result = report.generate([legacy], self.root / 'legacy-report')
        self.assertEqual(result['redraw'], [])
        self.assertIsNone(result['named_hitch_catalog'][0]['redraw_span_ms'])

    def test_disk_guard(self):
        with self.assertRaisesRegex(RuntimeError, 'cap'):
            (self.root / 'payload').write_text('too large')
            census.guard(self.root, 1)

    def first_session_fixture(self, label, cache, driver, *, native=True):
        directory = self.root / label
        directory.mkdir()
        demo = driver == 'demo'
        cold = cache == 'cold'
        run = {'take': label, 'driver': driver, 'seed': 7 if demo else 83, 'cache': cache,
               'profile': 'normal', 'outcome': 'tharokh_fight_end' if demo else 'tour_complete',
               'measured': True, 'headless_standin': not native, 'wall_seconds': 12,
               'home': 'demo-home' if demo else 'tour-home', 'bundle_id': 'demo-app' if demo else 'tour-app'}
        cases = [(151, 'visible', int(native and cold)), (100, 'visible', 0),
                 (104, 'visible', 0), (1001, 'door_cover', 0)]
        pipeline_total = sum(pipelines for _, _, pipelines in cases)
        draw = {'shader_source': 'res://shaders/example.gdshader', 'command': 'rect',
                'blend': 'blend_mix', 'target': {'hdr_2d': False}, 'first_observed': True}
        frames = [dict(frame=index, beat_index=0, wall_ms=wall, visibility=visibility, canvas_pipelines=pipelines,
                       draw_candidates=[draw] if pipelines else [], texture_submissions=[],
                       prewarm={'active_phases': [], 'events': []}, room='(1, 2)', beat='combat/begin_combat',
                       new_shader_cache_files=['CanvasShaderRD/hash/cache'] if pipelines else [])
                  for index, (wall, visibility, pipelines) in enumerate(cases)]
        beat = {'index': 0, 'beat': 'combat/begin_combat', 'room': '(1, 2)', 'room_depth': 2, 'room_type': 'combat',
                'tour_stop': '', 'frames': 4, 'longest_ms': 1001, 'over_100_ms': 3, 'over_50_ms': 4,
                'canvas_pipelines': pipeline_total, 'visibilities': ['visible', 'door_cover'],
                'phase_cache_files': ['CanvasShaderRD/hash/cache'] if pipeline_total else []}
        for name, obj in {'run': run,
                          'receipt': {'coverage': {}, 'trace': {'frames': 4}},
                          'first-use': {'schema': 1, 'native': native, 'beats': [beat], 'frames': frames},
                          'shader-cache-before': {} if cold or not native else {'CanvasShaderRD/hash/cache': 10}}.items():
            (directory / f'{name}.json').write_text(json.dumps(obj))
        (directory / 'decisions.jsonl').write_text(json.dumps({'kind': 'route_travel_committed',
                                                               'data': {'destination': '(1, 2)'}}) + '\n')
        analytics = directory / 'analytics'
        analytics.mkdir()
        (analytics / 'events-2026-12-03.jsonl').write_text(json.dumps({
            'event_type': 'route_choice_committed', 'payload': {'destination': {'x': 1, 'y': 2}},
        }) + '\n')
        return directory

    def test_first_session_catalog_pairs_homes_and_names_first_use(self):
        paths = [self.first_session_fixture('demo-cold', 'cold', 'demo'),
                 self.first_session_fixture('demo-warm', 'warm', 'demo'),
                 self.first_session_fixture('tour-cold', 'cold', 'tour')]
        result = report.generate_first_session(paths, self.root / 'catalog', paired=True)
        self.assertEqual(result['route_match'], {'status': 'matched', 'rooms': 1, 'choices': 1})
        self.assertEqual([row['take'] for row in result['fix_list']], ['demo-cold', 'tour-cold'])
        self.assertEqual(len(result['covered_stalls']), 3)
        self.assertEqual([row['wall_ms'] for row in result['visible_other']], [104, 151, 104, 104])
        draws = result['fix_list'][0]['pipeline_draws']
        self.assertEqual([draw['shader_source'] for draw in draws], ['res://shaders/example.gdshader'])
        self.assertEqual(result['fix_list'][0]['warm_game_ms'], 151)
        self.assertTrue(result['fix_list'][0]['warm_too'])
        self.assertEqual(result['demo_comparison'][0]['warm']['phase_cache_files'], [])
        self.assertIn('res://shaders/example.gdshader', (self.root / 'catalog/first-session.md').read_text())

    def test_first_use_subtracts_driver_and_distinguishes_uploads_and_cache_writes(self):
        frame = dict(beat='combat/play', visibility='visible', wall_ms=317, known_driver_us={'bot_choose': 290000},
                     draw_candidates=[], texture_submissions=[], canvas_pipelines=0, new_shader_cache_files=[])
        self.assertEqual(annotate(frame, True)['game_ms'], 27)
        upload = dict(source='res://scripts/example.gd:51', bytes=1000000, first_observed=False)
        frame['texture_submissions'] = [upload]
        self.assertEqual(annotate(frame, True)['first_use_evidence'], [])
        self.assertEqual(frame['reupload_sites'], ['res://scripts/example.gd:51'])
        upload.update(first_observed=True, bytes=999999)
        self.assertEqual(annotate(frame, True)['first_use_evidence'], [])
        upload.update(bytes=1000000)
        self.assertEqual(annotate(frame, True)['first_use_evidence'], ['texture_submission'])
        frame['texture_submissions'] = []
        frame['new_shader_cache_files'] = ['CanvasShaderRD/example.cache']
        self.assertEqual(annotate(frame, True)['first_use_evidence'], ['shader_cache_write'])

    def test_translucent_cover_and_title_flow_are_visible(self):
        shared = dict(wall_ms=144, draw_candidates=[], texture_submissions=[],
                      canvas_pipelines=0, new_shader_cache_files=[])
        reveal = dict(shared, beat='loading/prepare', visibility='loading_cover',
                      cover={'visible': True, 'alpha': .75, 'active': False})
        self.assertEqual(annotate(reveal, True)['visibility'], 'visible')
        opaque = dict(shared, beat='loading/prepare', visibility='loading_cover',
                      cover={'visible': True, 'alpha': 1.0, 'active': True})
        self.assertEqual(annotate(opaque, True)['visibility'], 'loading_cover')
        screen = dict(shared, beat='difficulty_table/open', visibility='title')
        self.assertEqual(annotate(screen, True)['visibility'], 'visible')

    def test_headless_catalog_has_no_native_fix_list(self):
        path = self.first_session_fixture('demo-cold', 'cold', 'demo', native=False)
        result = report.generate_first_session([path], self.root / 'catalog')
        self.assertFalse(result['native'])
        self.assertEqual(result['takes'][0]['canvas_pipelines'], 0)
        self.assertEqual(result['fix_list'], [])
        self.assertIn('Headless dry run', (self.root / 'catalog/first-session.md').read_text())

    def test_route_comparison_accepts_only_matching_capped_prefixes(self):
        cold = {'outcome': 'time_limit', 'route': {'rooms': [1], 'choices': ['a']}}
        warm = {'outcome': 'tharokh_fight_end', 'route': {'rooms': [1, 2], 'choices': ['a', 'b']}}
        self.assertEqual(compare_route(cold, warm)['status'], 'matched_prefix')
        warm['route']['choices'][0] = 'c'
        with self.assertRaisesRegex(ValueError, 'diverged at choice 1'):
            compare_route(cold, warm)

    def test_covered_ab_excludes_title_and_applies_exact_budget(self):
        candidate = {'seed': 7, 'profile': 'normal', 'seconds_cap': 480, 'native': True,
                     'bundle_id': 'candidate', 'home': 'candidate-home', 'cache': 'cold',
                     'shader_cache_files_at_launch': [], 'outcome': 'time_limit',
                     'route': {'rooms': [1], 'choices': ['a']}, 'begin_to_first_reveal_ms': 5400,
                     'cover_times_ms': {'loading_cover': 5000, 'door_cover': 200, 'title_idle': 6000},
                     'cover_max_game_ms': {'loading_cover': 1250, 'door_cover': 300, 'title': 1251, 'title_idle': 1251}}
        release = dict(candidate, bundle_id='release', home='release-home',
                       cover_times_ms={'loading_cover': 3000, 'door_cover': 200, 'title_idle': 100},
                       begin_to_first_reveal_ms=3300)
        result = compare_covered_time(candidate, release)
        self.assertEqual(result['delta_game_ms'], 2000)
        self.assertTrue(result['budget_met'])
        self.assertTrue(result['candidate']['frame_limit_met'])
        self.assertFalse(result['candidate']['title_frame_limit_met'])
        self.assertEqual(result['candidate']['title_idle_game_ms'], 6000)
        self.assertEqual(result['release']['begin_to_first_reveal_wall_ms'], 3300)
        candidate['cover_times_ms']['loading_cover'] += .01
        candidate['cover_max_game_ms']['loading_cover'] += .01
        result = compare_covered_time(candidate, release)
        self.assertFalse(result['budget_met'])
        self.assertFalse(result['candidate']['frame_limit_met'])

    def test_covered_ab_rejects_reused_home(self):
        candidate = {'seed': 7, 'profile': 'normal', 'seconds_cap': 480, 'native': True,
                     'bundle_id': 'candidate', 'home': 'shared'}
        with self.assertRaisesRegex(ValueError, 'independent bundles and HOMEs'):
            compare_covered_time(candidate, dict(candidate, bundle_id='release'))

    def test_ranked_cover_catalog_keeps_title_spill_out_of_free_time(self):
        ranked = [
            {'game_ms': 150.0, 'recipes': ['unreached']},
            {'game_ms': 900.0, 'recipes': ['in dwell', 'spill']},
        ]
        candidate = {'frames': [
            {'visibility': 'title', 'prewarm': {'active_phases': ['title_idle']},
             'draw_ms': 450, 'canvas_pipelines': 1, 'prewarm_submissions': [{'name': 'in dwell'}]},
            {'visibility': 'loading_cover', 'prewarm': {'active_phases': ['loading_cover']},
             'draw_ms': 300, 'canvas_pipelines': 1, 'prewarm_submissions': [{'name': 'spill'}]},
        ]}
        first, second = rank_covered_moves(ranked, candidate)
        self.assertEqual(first['rank'], 1)
        self.assertEqual(first['placements'], {'in dwell': 'title_idle', 'spill': 'loading_cover'})
        self.assertEqual(first['title_cost_ms'], 450)
        self.assertEqual(first['covered_cost_ms'], 300)
        self.assertEqual(second['placements'], {'unreached': 'left_visible'})

    def test_covered_ab_requires_both_arms_to_reach_six_second_dwell(self):
        candidate = {'seed': 7, 'profile': 'normal', 'seconds_cap': 480, 'native': True,
                     'bundle_id': 'candidate', 'home': 'candidate-home', 'cache': 'cold',
                     'shader_cache_files_at_launch': [],
                     'title_dwell': {'requested_ms': 6000, 'observed_ms': 6001}}
        release = dict(candidate, bundle_id='release', home='release-home',
                       title_dwell={'requested_ms': 6000, 'observed_ms': 5999})
        with self.assertRaisesRegex(ValueError, 'completed 6,000 ms'):
            compare_covered_time(candidate, release)

    def test_recipe_catalog_reports_baseline_added_and_continue_only(self):
        recipes = {
            'opening dialogue portrait clip': {'class': 'baseline', 'baseline_continue_only': False},
            'wisp straight alpha conversion': {'class': 'baseline', 'baseline_continue_only': True},
            'masked exit fill': {'class': 'added', 'baseline_continue_only': False},
        }
        for row in recipes.values():
            row['estimate'] = {'usec': 470000}
        catalog = {'recipes': recipes, 'defer_when_budget_short': {}, 'estimate_source': 'native-1203g'}
        frames = [{'prewarm_submissions': [{'name': name} for name in recipes]}]
        validate_recipe_catalog(catalog, frames)
        markdown = recipe_catalog_markdown(catalog)
        self.assertIn('| opening dialogue portrait clip | baseline | — |', markdown)
        self.assertIn('| wisp straight alpha conversion | baseline | Yes |', markdown)
        self.assertIn('| masked exit fill | added | — |', markdown)
        with self.assertRaisesRegex(ValueError, 'no catalog class'):
            validate_recipe_catalog(catalog, [{'prewarm_submissions': [{'name': 'unclassified'}]}])
        recipes['masked exit fill']['class'] = ['baseline', 'added']
        with self.assertRaisesRegex(ValueError, 'expected one baseline or added class'):
            validate_recipe_catalog(catalog, frames)

    def test_recipe_estimates_have_single_submission_provenance(self):
        costs = json.loads((census.ROOT / 'scripts/canvas_pipeline_costs.json').read_text())
        self.assertIn('native-1203g', costs['source'])
        estimates = costs['estimates']
        rectangle, textured = (estimates[name] for name in (
            'board cel colour rectangles', 'board cel textured polygons'))
        self.assertEqual(rectangle, {'take': 'demo-cold', 'frame': 401, 'usec': 419421})
        self.assertEqual(textured, {'take': 'demo-cold', 'frame': 402, 'usec': 34601})
        self.assertLess(rectangle['usec'] + textured['usec'], 700000)
        self.assertEqual(estimates['board floor bake shade and grid']['frame'], 406)
        self.assertEqual(estimates['board cel primitive'],
                         {'take': 'demo-cold@1s', 'frame': 322, 'usec': 45211, 'source': 'native-1203q'})
        self.assertNotIn('section map fog', estimates)  # Only shared submissions in native-1203q.
        self.assertNotIn('atmosphere additive particles', estimates)  # The singleton recorded zero compiles.
        self.assertIn('atmosphere additive particles', costs['fallback'])
        self.assertTrue(set(costs['fallback']).isdisjoint(estimates))
        self.assertIn('COLD_PIPELINE_USEC := 470000', (
            census.ROOT / 'scripts/canvas_pipeline_recipes.gd').read_text())
        receipts = json.loads(FIXTURE.with_name('native-recipe-costs.json').read_text())
        for name, row in estimates.items():
            self.assertGreater(row['usec'], 0)
            if 'source' not in row:
                self.assertIn(row['take'], ('demo-cold', 'release-cold'))
                continue
            frame = receipts[row['source']][row['take']][str(row['frame'])]
            self.assertGreater(frame['canvas_pipelines'], 0, name)
            self.assertEqual(row['usec'], round(frame['draw_ms'] * 1000), name)
            if 'recipes' in frame:
                self.assertIn(frame['visibility'], ('title', 'loading_cover'), name)
                self.assertEqual(frame['recipes'], [name])
            else:
                self.assertEqual(frame['visibility'], 'visible', name)
                self.assertEqual(frame['canvas_pipelines'], 1, name)
                self.assertEqual(frame['live_recipe'], name)
                self.assertTrue(frame['shader_sources'], name)
        expensive = costs['defer_when_budget_short']['occluded tile attack marker']
        self.assertGreater(expensive['covered_game_ms'], expensive['release_game_ms'])

        first_run = costs['first_run_estimates']
        receipts = json.loads(FIXTURE.with_name('native-first-run-keys.json').read_text())
        self.assertEqual(first_run.keys(), receipts.keys())
        for name, row in first_run.items():
            frame = receipts[name]
            self.assertEqual((row['source'], row['take'], row['frame']),
                             (frame['source'], frame['take'], frame['frame']), name)
            self.assertGreaterEqual(frame['canvas_pipelines'], len(frame['keys']), name)
            self.assertTrue(frame['keys'], name)
            self.assertEqual(row['usec'], round(frame['game_ms'] * 1000), name)
            for key in frame['keys']:
                self.assertEqual(set(key), {'shader_source', 'command', 'blend', 'target'}, name)
                self.assertEqual(set(key['target']), {'canvas_filter', 'hdr_2d', 'msaa_2d', 'transparent_bg'}, name)

    def test_covered_ab_accepts_both_default_dwells_with_variance_margin(self):
        self.assertEqual(AB_TITLE_DWELLS, (1.0, 6.0))
        for dwell in AB_TITLE_DWELLS:
            with self.subTest(dwell=dwell):
                requested = dwell * 1000
                candidate = {'seed': 7, 'profile': 'normal', 'seconds_cap': 480, 'native': True,
                             'bundle_id': 'candidate', 'home': 'candidate-home', 'cache': 'cold',
                             'shader_cache_files_at_launch': [], 'outcome': 'time_limit',
                             'route': {'rooms': [1], 'choices': ['a']}, 'begin_to_first_reveal_ms': 5400,
                             'cover_times_ms': {'loading_cover': 4801},
                             'cover_max_game_ms': {'loading_cover': 1100},
                             'title_dwell': {'requested_ms': requested, 'observed_ms': requested + 5}}
                release = dict(candidate, bundle_id='release', home='release-home',
                               cover_times_ms={'loading_cover': 3000})
                result = compare_covered_time(candidate, release, dwell)
                self.assertEqual(result['dwell_seconds'], dwell)
                self.assertEqual(result['budget_ms'], 1800)
                self.assertFalse(result['budget_met'])
                release['cover_times_ms']['loading_cover'] += 1
                self.assertTrue(compare_covered_time(candidate, release, dwell)['budget_met'])
                pinned = compare_covered_time(candidate, release, dwell, cold_budget_ms=1500)
                self.assertEqual(pinned['budget_ms'], 1500)
                self.assertFalse(pinned['budget_met'])

    def test_loading_accounting_keeps_unbilled_remainder(self):
        candidate = {'seed': 7, 'profile': 'normal', 'seconds_cap': 480, 'native': True,
                     'bundle_id': 'candidate', 'home': 'candidate-home', 'cache': 'cold',
                     'shader_cache_files_at_launch': [], 'outcome': 'time_limit',
                     'title_dwell': {'requested_ms': 6000, 'observed_ms': 6001},
                     'route': {'rooms': [1], 'choices': ['a']}, 'begin_to_first_reveal_ms': 6000,
                     'cover_times_ms': {'loading_cover': 6100, 'door_cover': 250},
                     'cover_max_game_ms': {'loading_cover': 900},
                     'loading_prewarm_us': {'billed_draws': 900000, 'setup': 15000, 'waits': 100000}}
        release = dict(candidate, bundle_id='release', home='release-home',
                       cover_times_ms={'loading_cover': 5000, 'door_cover': 200})
        result = compare_covered_time(candidate, release, 6.0)
        self.assertEqual(result['loading_accounting'], {
            'billed_draws_ms': 900, 'setup_ms': 15, 'waits_ms': 100, 'unbilled_remainder_ms': 85})

    def test_warm_ab_requires_warm_caches_and_enforces_100_ms_delta(self):
        candidate = {'seed': 7, 'profile': 'normal', 'seconds_cap': 480, 'native': True,
                     'bundle_id': 'candidate', 'home': 'candidate-home', 'cache': 'warm',
                     'shader_cache_files_at_launch': ['candidate-cache'], 'outcome': 'time_limit',
                     'title_dwell': {'requested_ms': 6000, 'observed_ms': 6001},
                     'route': {'rooms': [1], 'choices': ['a']}, 'begin_to_first_reveal_ms': 3500,
                     'cover_times_ms': {'loading_cover': 3100, 'door_cover': 200},
                     'cover_max_game_ms': {'loading_cover': 115, 'door_cover': 240}}
        release = dict(candidate, bundle_id='release', home='release-home',
                       shader_cache_files_at_launch=['release-cache'],
                       cover_times_ms={'loading_cover': 3000, 'door_cover': 200})
        result = compare_covered_time(candidate, release, 6.0, warm=True)
        self.assertTrue(result['budget_met'])
        self.assertEqual(result['budget_ms'], 100)
        self.assertEqual(result['candidate']['budget_game_ms'], 3300)
        self.assertEqual(result['candidate']['longest_covered_game_ms'], 240)
        candidate['cover_times_ms']['loading_cover'] += 1
        self.assertFalse(compare_covered_time(candidate, release, 6.0, warm=True)['budget_met'])
        release['shader_cache_files_at_launch'] = []
        with self.assertRaisesRegex(ValueError, 'matching warm demo arms'):
            compare_covered_time(candidate, release, 6.0, warm=True)

    def test_matching_pipeline_signatures_are_compile_variance(self):
        draw = {'shader_source': 'res://shaders/example.gdshader', 'command': 'rect',
                'blend': 'blend_mix', 'target': {'hdr_2d': False}}
        def take(ms, draw):
            return {'beats': [{'index': 0, 'beat': 'room/traverse', 'room': '(0, 0)',
                               'tour_stop': '', 'visible_game_longest_ms': ms}],
                    'frames': [{'visibility': 'visible', 'beat_index': 0, 'game_ms': ms,
                                'canvas_pipelines': 1, 'pipeline_draws': [draw]}]}
        candidate = take(300, draw)
        release = take(200, dict(draw, shader_source=draw['shader_source'] + ' (res://scripts/site.gd:1779)'))
        totals, rows = compare_visible(candidate, release)
        self.assertEqual(totals['candidate'], {'frames': 1, 'game_ms': 300})
        self.assertEqual(totals['release'], {'frames': 1, 'game_ms': 200})
        self.assertTrue(rows[0]['compile_variance'])
        self.assertIn('example.gdshader · rect', rows[0]['candidate_pipelines'][0])
        release['frames'][0]['pipeline_draws'][0]['command'] = 'polygon_solid'
        self.assertFalse(compare_visible(candidate, release)[1][0]['compile_variance'])

    def test_covered_ab_catalog_keeps_release_frames_in_the_release_take(self):
        paths = [self.first_session_fixture(label, cache, driver) for label, cache, driver in (
            ('demo-cold', 'cold', 'demo'), ('demo-warm', 'warm', 'demo'),
            ('tour-cold', 'cold', 'tour'), ('release-cold', 'cold', 'demo'))]
        release_run = paths[3] / 'run.json'
        release_run.write_text(json.dumps(dict(json.loads(release_run.read_text()),
                                               bundle_id='release-app', home='release-home')))
        for index in (0, 3):
            ledger = paths[index] / 'first-use.json'
            ledger.write_text(json.dumps(dict(json.loads(ledger.read_text()),
                                              cover_times_ms={'loading_cover': 2300},
                                              cover_max_game_ms={'loading_cover': 1100},
                                              begin_to_first_reveal_ms=2500)))
        result = report.generate_first_session(paths, self.root / 'catalog', paired=True)
        self.assertEqual(result['takes'][3]['take'], 'release-cold')
        self.assertEqual(result['takes'][3]['canvas_pipelines'], 1)
        self.assertEqual([row['take'] for row in result['fix_list']], ['demo-cold', 'tour-cold'])
        self.assertEqual(result['covered_ab']['delta_game_ms'], 0)
        self.assertIn('## Covered-time A/B', (self.root / 'catalog/first-session.md').read_text())


if __name__ == '__main__':
    unittest.main()
