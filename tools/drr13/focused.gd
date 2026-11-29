extends SceneTree

const Board = preload("res://scripts/combat_board_view.gd")
const Cache = preload("res://scripts/unit_shadow_cache_resource.gd")
const Fx = preload("res://scripts/dragon_body_fx/layer.gd")
const ParticleChecks = preload("res://tools/dfx03/particle_checks.gd")
const THAROKH := "tharokh"
const REAR_REST := "res://assets/units/tharokh_cutout/rear/rest.png"

var _checks: int
var _failures: int


func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	call_deferred("_run")


func _run() -> void:
	preload("res://tests/suites/actor_presentation_suite.gd").run(_expect)
	preload("res://tests/suites/dragon_boss_suite.gd").run(_expect)
	await preload("res://tests/suites/vyraketh_cutout_suite.gd").run(self, _expect)
	preload("res://tests/suites/cutout_render_gate_suite.gd").run(self, _expect)
	preload("res://tests/suites/enemy_surface_acceptance_suite.gd").run(_expect)
	_check_tharokh()
	print("DRR13 FOCUSED GODOT %s checks=%d failures=%d" % ["PASS" if _failures == 0 else "FAIL", _checks, _failures])
	quit(int(_failures > 0))


func _check_tharokh() -> void:
	var config: Dictionary = Fx.definition(THAROKH)
	_expect(not config.is_empty(), "Production data enables Tharokh")
	if not config.is_empty():
		_expect(not bool(config["glow"]["show"]), "Tharokh keeps the approved particle-only effect")
		ParticleChecks.falling_grit(config["systems"][0], _check)
	var cache: Cache = load("res://assets/generated/unit_shadow_cache.res") as Cache
	_expect(cache != null and cache.entries.has(REAR_REST), "Cache has a rear rest row")
	_expect(cache != null and cache.source_sha256.get(REAR_REST) == FileAccess.get_sha256(REAR_REST),
		"Rear cache row binds the current rear rest")
	var board := Board.new()
	var image: Image = Image.load_from_file(REAR_REST)
	if cache != null and image != null:
		_expect(cache.entries.get(REAR_REST) == board.call("_compute_unit_shadow_data_for_image", image),
			"Cached rear shadow uses the production rear visible-source extractor")
	board.free()


func _check(condition: bool, message: String) -> bool:
	_expect(condition, message)
	return condition


func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		printerr("DRR13 ASSERT FAILED: " + message)
