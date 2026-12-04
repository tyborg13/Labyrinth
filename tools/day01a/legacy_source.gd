extends SceneTree
## Run against 81af17a39 to produce a release checkpoint using the old writer.

const Run = preload("res://scripts/run_engine.gd")
const Store = preload("res://scripts/progression_store.gd")
const Boons = preload("res://scripts/opening_boon_rules.gd")
const PROOF_SEED: int = 71
const PROFILE_LEVEL: int = 8
const PATCH_14_SKILL_ID: String = "quick_wits"
const HELD_EMBERS: int = 47
const PROFILE_EMBERS: int = 35

func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() != 2:
		push_error("Expected output profile and save paths")
		quit(2)
		return
	Store.set_storage_path(args[0])
	Store.set_run_storage_path(args[1])
	var engine := Run.new()
	var profile: Dictionary = Store.default_data()
	profile["level"] = PROFILE_LEVEL
	var learned: Array[String]
	learned.append(PATCH_14_SKILL_ID)
	profile["skill_ids"] = learned
	profile["embers"] = PROFILE_EMBERS
	profile = Store.prepare_for_new_run(profile)
	var run: Dictionary = engine.create_new_run(PROOF_SEED, profile, true, 0)
	if not Boons.offer(run).is_empty(): run = Boons.choose(engine, run, "")
	run = engine.set_held_embers(run, HELD_EMBERS)
	for destination: Vector2i in engine.available_moves(run):
		var entered: Dictionary = engine.move_to_pre_battle(run, destination)
		if entered["mode"] != "pre_battle": continue
		run = engine.begin_pre_battle_combat(entered)
		break
	if run["mode"] != "combat" or not Store.save_data(profile) or not Store.save_run_state(run):
		push_error("Patch 14 failed to write the combat checkpoint")
		quit(1)
		return
	print("PATCH 14 SOURCE: seed=%d room=%s held=%d level=%d enemies=%d" % [
		PROOF_SEED, run["current_room"], HELD_EMBERS, PROFILE_LEVEL, run["combat_state"]["enemies"].size()])
	quit(0)
