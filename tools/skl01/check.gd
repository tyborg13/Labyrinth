extends SceneTree

const SkillFixture = preload("res://tools/skl03/fixture.gd")
const Analytics = preload("res://scripts/analytics_store.gd")
const Skills = preload("res://scripts/skill_tree_library.gd")
const Store = preload("res://scripts/progression_store.gd")
const Run = preload("res://scripts/run_engine.gd")
const Combat = preload("res://scripts/combat_engine.gd")
const RunScene = preload("res://scenes/run_scene.tscn")
const Fixture = preload("res://tests/suites/chain_attack_suite.gd")
const Display = preload("res://scripts/card_display_overrides.gd")
const Icons = preload("res://scripts/action_icon_library.gd")
const Glossary = preload("res://scripts/glossary.gd")
const Surfaces = preload("res://scripts/board_surface_rules.gd")
const PassTurnStart = preload("res://scripts/pass_forecast_turn_start.gd")
const Reflect = preload("res://scripts/enemy_mechanics/reflect.gd")
const Rites = preload("res://scripts/rite_rules.gd")
const YokeFixture = preload("res://tests/suites/relic_u3_suite.gd")
const SEED: int = 84301
const DEMO_ENV: String = "LABYRINTH_DEMO"
const OLD_SIX = [
	"quick_wits", "measured_breath", "ghost_stride", "discerning_eye", "deferred_choice", "rehearsed_escape",
]
const OLD_COMPLETE = [
	"quick_wits", "measured_breath", "ghost_stride", "discerning_eye", "rehearsed_escape",
	"makeshift_tool", "carry_the_guard", "pain_remembers", "sure_footed", "afterimage", "deferred_choice",
	"salvager", "borrowed_time", "last_reserve", "plunderers_step", "prismatic_instinct",
	"curators_patience", "living_shadow", "encore",
]
var _checks: int = 0
var _failures: Array[String]

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	call_deferred("_run")

func _run() -> void:
	OS.set_environment(DEMO_ENV, "0")
	_check_rules()
	_check_migration()
	_check_dials()
	_check_review_regressions()
	await _check_placeholder()
	for failure: String in _failures:
		push_error(failure)
	print("SKL01 CHECK %s checks=%d failures=%d" % ["PASS" if _failures.is_empty() else "FAIL", _checks, _failures.size()])
	quit(0 if _failures.is_empty() else 1)

func _check_placeholder() -> void:
	Analytics.set_storage_dir("user://skl01_analytics")
	Store.set_storage_path("user://skl01_placeholder.json")
	Store.set_run_storage_path("user://skl01_placeholder.save")
	var profile: Dictionary = Store.default_data()
	profile["level"] = 7
	profile["skill_ranks"] = {"reavers_edge": 2}
	profile["moltshards"] = 1
	_expect(Store.save_data(profile), "placeholder profile saved")
	var scene: Node = RunScene.instantiate()
	root.add_child(scene)
	for _frame: int in 12: await process_frame
	scene.call("_close_dialogue")
	scene.call("_open_character_overlay", "skills")
	await process_frame
	var tree: SkillTreeView = scene.get("_skill_tree_view")
	var learn: Button = tree.find_child("Learn_reavers_edge", true, false) as Button
	var reset: Button = scene.get("_skill_reset_button")
	for id: String in Skills.ordered_ids():
		tree.sigil.sockets[id].grab_focus()
		_expect(not tree.plate.rules.get_parsed_text().contains("+0"), "Rendered skill card has no +0: " + id)
	tree.sigil.sockets["reavers_edge"].grab_focus()
	_expect(learn != null and not learn.disabled and reset != null and not reset.disabled, "Learn and Reset available outside combat")
	if learn != null and reset != null:
		learn.grab_focus()
		_expect(learn.has_focus() and not learn.focus_neighbor_bottom.is_empty(), "Learn participates in directional focus")
		SkillFixture.accept_button(learn)
		tree.finish_motion()
		_expect(Store.skill_ranks(Store.load_data()).get("reavers_edge") == 3, "placeholder Learn saves a rank")
		var profile_before_cancel: Dictionary = Store.load_data()
		var reset_events_before_cancel: int = _reset_event_count()
		SkillFixture.accept_button(reset)
		_expect(tree.confirmation_open(), "Reset opens confirmation")
		scene.call("_close_skill_reset_confirmation")
		_expect(Store.load_data() == profile_before_cancel and _reset_event_count() == reset_events_before_cancel, "Cancel keeps the entire saved profile and reset-event count")
		SkillFixture.accept_button(reset)
		scene.call("_confirm_skill_reset")
		var cleared: Dictionary = Store.load_data()
		_expect(Store.skill_ranks(cleared).is_empty() and Store.moltshard_count(cleared) == 0, "confirmed Reset clears all ranks and spends one shard")
	var learned_event: Dictionary = {}
	var reset_event: Dictionary = {}
	for event: Dictionary in Analytics.load_all_events():
		match event.get("event_type"):
			"progression_skill_learned": learned_event = event
			"progression_skill_reset": reset_event = event
	_expect(learned_event.get("payload", {}).get("rank") == 3, "production Learn payload contains resulting rank")
	var recorded_ranks: Dictionary = learned_event.get("progression_skill_ranks", {})
	_expect(recorded_ranks.size() == 1 and int(recorded_ranks.get("reavers_edge", 0)) == 3, "snapshot contains rank map")
	_expect(reset_event.get("payload", {}).get("skill_points_refunded") == 3, "Reset reports ranks refunded")
	_expect(reset_event.get("progression_skill_ranks") == {}, "Reset snapshot has an empty rank map")
	scene.call("_close_card_upgrade_overlay")
	scene.queue_free()
	await process_frame
	print("SKL01 PLACEHOLDER learn/reset/confirmation/focus")

func _reset_event_count() -> int:
	var count: int = 0
	for event: Dictionary in Analytics.load_all_events():
		if event.get("event_type") == "progression_skill_reset": count += 1
	return count

func _check_rules() -> void:
	for level: int in [1, 2, 10, 20]:
		var profile: Dictionary = Store.default_data()
		profile["level"] = level
		profile["moltshards"] = 1
		_expect(Store.unspent_skill_points(profile) == level - 1, "point count at level %d" % level)
		if level > 1:
			var learned: Dictionary = Store.learn_skill(profile, "reavers_edge")
			_expect(learned["skill_ranks"] == {"reavers_edge": 1} and Store.unspent_skill_points(learned) == level - 2, "learn spends one at level %d" % level)
			var reset: Dictionary = Store.reset_skills(learned)
			_expect(reset["moltshards"] == 0 and reset["skill_ranks"].is_empty() and Store.unspent_skill_points(reset) == level - 1, "reset restores points for one Moltshard")
			_expect(Store.reset_skills(reset) == reset, "repeated reset has no second charge")
	_expect(Skills.description("conductor", 0) == Skills.description("conductor", 1), "rank-zero row shows the next rank's value")
	_expect(Skills.description("conductor", 1).ends_with("+1 tile."), "rank-one copy uses the singular template")
	_check_matrix({}, false)
	for path: Dictionary in Skills.paths():
		var dial: String = ""
		var twist: String = ""
		var mastery: String = ""
		for id: String in Skills.ordered_ids():
			var skill: Dictionary = Skills.definition(id)
			if skill["path"] == path["id"]:
				match skill["kind"]:
					"dial": dial = id
					"twist": twist = id
					"mastery": mastery = id
		var ranks: Dictionary = {}
		for _step: int in 3:
			ranks = Skills.learn(ranks, 20, dial)
			_check_matrix(ranks, false)
		ranks = Skills.learn(ranks, 20, twist)
		_check_matrix(ranks, false)
		for _step: int in 3:
			ranks = Skills.learn(ranks, 20, "reavers_edge")
		_check_matrix(ranks, false)
		_expect(Skills.can_learn(ranks, 20, mastery)["reason"] == "Needs 8 points spent (7 so far).", "7 points blocks %s" % mastery)
		var filler: String = "granite" if dial == "kindling" else "kindling"
		ranks = Skills.learn(ranks, 20, filler)
		_check_matrix(ranks, false)
		_expect(Skills.can_learn(ranks, 20, mastery)["allowed"], "8 points unlocks %s" % mastery)
		OS.set_environment(DEMO_ENV, "1")
		_check_matrix(ranks, true)
		_expect(Skills.learn(ranks, 20, mastery) == ranks, "demo cannot learn %s" % mastery)
		OS.set_environment(DEMO_ENV, "0")
		ranks = Skills.learn(ranks, 20, mastery)
		_expect(Skills.chosen_mastery(ranks) == mastery, "chosen mastery %s" % mastery)
		_check_matrix(ranks, false)
	print("SKL01 MODEL paths=6 skills=%d levels=1,2,10,20" % Skills.ordered_ids().size())

func _check_matrix(ranks: Dictionary, demo: bool) -> void:
	var spent: int = 0
	var has_mastery: bool = false
	for key: String in ranks:
		spent += int(ranks[key])
		has_mastery = has_mastery or Skills.definition(key)["kind"] == "mastery"
	for id: String in Skills.ordered_ids():
		var entry: Dictionary = Skills.definition(id)
		var dial_rank: int = 0
		var twist_rank: int = 0
		for key: String in ranks:
			var known: Dictionary = Skills.definition(key)
			if known["path"] == entry["path"]:
				if known["kind"] == "dial": dial_rank = ranks[key]
				if known["kind"] == "twist": twist_rank = ranks[key]
		var allowed: bool = int(ranks.get(id, 0)) < int(entry["max_rank"])
		match entry["kind"]:
			"twist": allowed = allowed and dial_rank > 0
			"mastery": allowed = allowed and not demo and not has_mastery and spent >= 8 and dial_rank == 3 and twist_rank == 1
		var result: Dictionary = Skills.can_learn(ranks, 20, id)
		_expect(result["allowed"] == allowed and str(result["reason"]).is_empty() == allowed, "matrix %s %s demo=%s" % [id, ranks, demo])
		if demo and entry["kind"] == "mastery":
			_expect(result["reason"] == "Full game", "demo reason %s" % id)

func _check_migration() -> void:
	var engine := Run.new()
	var combat := Combat.new()
	for demo: bool in [false, true]:
		OS.set_environment(DEMO_ENV, "1" if demo else "0")
		for level: int in [1, 7, 20]:
			var profile: Dictionary = Store.default_data()
			profile.erase("skill_ranks")
			profile["progression_schema"] = 7
			profile["level"] = level
			profile["skill_ids"] = OLD_COMPLETE if level == 20 else (OLD_SIX if level == 7 else [])
			var run: Dictionary = engine.create_new_run(SEED, profile)
			run["progression"] = profile
			if level == 7:
				run["skill_state"]["pending_card"] = "rime_shard"
			if level == 20:
				run["mode"] = "combat"
				run["combat_state"] = Fixture.fixture(combat)
				run["combat_state"].erase("skill_ranks")
				run["combat_state"]["skill_ids"] = OLD_COMPLETE
				run["combat_state"]["skill_flags"] = {"used:encore": true, "guard_carry_armed": true}
				run["combat_state"]["banked_play_active"] = 1
			var path: String = "user://skl01_legacy_%s_%d.json" % [demo, level]
			var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
			file.store_string(JSON.stringify(profile))
			file.close()
			Store.set_storage_path(path)
			var migrated: Dictionary = Store.load_data()
			var notice: String = Store.SKILL_MIGRATION_NOTICE_KEY
			_expect(migrated["skill_ranks"].is_empty() and Store.unspent_skill_points(migrated) == level - 1, "legacy points level %d demo=%s" % [level, demo])
			_expect(migrated.get(notice, false) and Store.normalized_data(migrated) == migrated, "migration revision and notice are idempotent")
			Store.set_run_storage_path(path + ".run")
			_expect(Store.save_run_state(run), "legacy run snapshot written")
			var saved: Dictionary = Store.load_saved_run()
			_expect(not saved.is_empty(), "legacy run snapshot read")
			var resumed: Dictionary = engine.repair_loaded_run_state(engine.reconcile_progression_revision(saved, migrated))
			_expect(resumed["mode"] == run["mode"], "Continue keeps saved mode")
			if level == 7:
				resumed["pending_reward"] = {"cards": ["pale_spark", "brace", "quick_stab"]}
				engine._apply_deferred_card_reward(resumed)
				_expect(resumed["pending_reward"]["cards"].count("rime_shard") == 1 and resumed["skill_state"]["pending_card"] == "", "pending card appears once")
				resumed["pending_reward"]["cards"] = ["pale_spark", "brace", "quick_stab"]
				engine._apply_deferred_card_reward(resumed)
				_expect(not resumed["pending_reward"]["cards"].has("rime_shard"), "pending card is consumed")
			if level == 20:
				var saved_combat: Dictionary = resumed["combat_state"]
				_expect(not saved_combat.has("skill_flags") and not saved_combat.has("banked_play_active") and not saved_combat.has("skill_ids"), "combat Continue clears retired flags and banks")
			var host: Node = RunScene.instantiate()
			host.set("_progression", migrated)
			host.set("_run_state", resumed)
			host.call("_consume_skill_migration_notice")
			var acknowledged: Dictionary = Store.load_data()
			_expect(not acknowledged.get(notice, false), "notice acknowledgment survives profile reload")
			host.call("_consume_skill_migration_notice")
			_expect(Store.load_data() == acknowledged, "repeated acknowledgement does not change the refund")
			host.free()
	OS.set_environment(DEMO_ENV, "0")
	print("SKL01 MIGRATION profiles=6 full=3 demo=3")

func _check_dials() -> void:
	var host: Node = RunScene.instantiate()
	var engine: Combat = host.get("_combat_engine")
	var base: Dictionary = Fixture.fixture(engine)
	for rank: int in range(4):
		var state: Dictionary = base.duplicate(true)
		var ranks: Dictionary = {}
		for id: String in Skills.ordered_ids():
			if Skills.definition(id)["kind"] == "dial" and rank > 0: ranks[id] = rank
		state["skill_ranks"] = ranks
		host.set("_combat_state", state)
		var melee: Dictionary = {"type": "melee", "damage": 4}
		_expect(engine.final_damage_for_player_action(state, melee) == 4 + rank, "Melee engine rank %d" % rank)
		_expect(_face_value("quick_stab", state, "melee") == _face_value("quick_stab", base, "melee") + rank, "Melee face rank %d" % rank)
		_expect(_face_value("chain_bolt", state, "chain") == _face_value("chain_bolt", base, "chain") + rank, "Chain face rank %d" % rank)
		var chain: Dictionary = {"type": "ranged", "damage": 1, "range": 7, "chain": 2}
		var lane: Dictionary = state.duplicate(true)
		lane["enemies"] = lane["enemies"].slice(0, 2)
		lane["enemies"][1]["pos"] = Vector2i(6 + rank, 4)
		_expect(Fixture.hp(engine.apply_player_action(lane, chain, Vector2i(4, 4)), 3) == Fixture.hp(lane, 3) - 1, "Chain reaches exact rank %d distance" % rank)
		var hardened: Dictionary = engine.apply_player_action(state, {"type": "stoneskin", "amount": 3})
		_expect(int(hardened["player"]["stoneskin"]) == 3 + rank, "Stoneskin engine rank %d" % rank)
		var stoneskin_card: String = _card_with_action("stoneskin")
		_expect(_face_value(stoneskin_card, state, "stoneskin") == _face_value(stoneskin_card, base, "stoneskin") + rank, "Stoneskin face rank %d" % rank)
		var lit: Dictionary = engine._create_umbra_light_source(state.duplicate(true), Vector2i(2, 4), {"radius": 2})
		_expect(lit["umbra"]["light_sources"][0]["radius"] == 2 + rank, "Light engine rank %d" % rank)
		var light_card: String = _card_with_action("illuminate")
		_expect(_face_value(light_card, state, "illuminate") == _face_value(light_card, base, "illuminate") + rank, "Light face rank %d" % rank)
		_check_contact(engine, state, rank)
		var crash: Dictionary = state.duplicate(true)
		crash["damage_context"] = {"actor_kind": "player", "source_kind": "card"}
		var hp: int = Fixture.hp(crash, 1)
		crash = engine._apply_force_collision(crash, "enemy", 1, {"blocked_tile": Vector2i(5, 4), "blockers": []}, Vector2i.RIGHT, 2, true)
		_expect(Fixture.hp(crash, 1) == hp - (2 + rank) * 2, "Collision engine rank %d" % rank)
		var collision_text: String = Glossary.combat_definition("collision", crash)
		var expected: String = "2 damage per unmoved tile" if rank == 0 else "%d damage to enemies per unmoved tile" % (2 + rank)
		_expect(expected in collision_text, "Collision tooltip rank %d" % rank)
	host.free()
	print("SKL01 DIALS skills=7 ranks=0,1,2,3")

func _check_review_regressions() -> void:
	var engine := Combat.new()
	var target := Vector2i(4, 4)
	var before: Dictionary = YokeFixture.fixture(engine, [], [YokeFixture.enemy(1, target)], [], Vector2i(2, 4))
	before["enemies"][0]["type"] = "glacial_mirror"
	before["skill_ranks"] = {"reavers_edge": 3}
	var grasp: Dictionary = GameData.card_def("cold_grasp")["actions"][0]
	var reflected: Dictionary = engine.apply_player_action(before, grasp, target)
	var reflected_preview: Dictionary = engine.surface_preview_for_player_action(before, grasp, target)["state"]
	var bounces: Array[Dictionary] = Reflect.bounces_between(before, reflected)
	_expect(bounces.size() == 1 and bounces[0]["damage"] == 7 and reflected["player"]["hp"] == before["player"]["hp"] - 7 and Fixture.hp(reflected, 1) == Fixture.hp(before, 1), "Cold Grasp at range 2 reflects 7 at Reaver's Edge rank 3")
	_expect(Reflect.bounces_between(before, reflected_preview) == bounces and _pass_player_loss(engine, before, reflected_preview) == 7, "Reflect preview and Pass loss projection use the unboosted hit")

	before = YokeFixture.fixture(engine, ["battering_yoke"], [YokeFixture.enemy(1, target), YokeFixture.enemy(2, Vector2i(3, 4))], [], Vector2i(2, 4))
	before["skill_ranks"] = {"battering_wind": 3}
	var pull: Dictionary = GameData.card_def("vacuum_line")["actions"][0]
	var pushed: Dictionary = engine.apply_player_action(before, pull, target)
	var push_preview: Dictionary = engine.surface_preview_for_player_action(before, pull, target)["state"]
	var collisions: Array = pushed.get("surface_events", []).filter(func(event: Dictionary) -> bool: return event.get("kind") == "force_collision")
	_expect(collisions.size() == 2 and collisions[0]["target_damage"] == 15 and collisions[0]["blocker_damage"] == 15 and collisions[1]["target_damage"] == 5 and collisions[1]["blocker_damage"] == 2, "Yoke collision boosts both enemies and keeps the hero at 2")
	_expect(pushed["player"]["hp"] == before["player"]["hp"] - 2 and push_preview["surface_events"] == pushed["surface_events"] and _pass_player_loss(engine, before, push_preview) == 2, "Yoke preview and Pass loss projection use the split damage")
	var hero_mover: Dictionary = before.duplicate(true)
	hero_mover["damage_context"] = {"actor_kind": "player", "player_card": true}
	hero_mover = engine._apply_force_collision(hero_mover, "player", -1, {"blocked_tile": Vector2i(3, 4), "blockers": [{"kind": "enemy", "id": 2}]}, Vector2i.RIGHT, 1, true)
	_expect(hero_mover["player"]["hp"] == before["player"]["hp"] - 2 and Fixture.hp(hero_mover, 2) == Fixture.hp(before, 2) - 5, "A hero mover takes base damage and the enemy blocker takes the rank bonus")

	var state: Dictionary = Fixture.fixture(engine)
	state["skill_ranks"] = {"kindling": 2, "bitter_cold": 3, "lamplight": 2, "granite": 2}
	_expect(_keyword_panel("rime_shard", state, "surface_ice").contains("Expose 5"), "Rime Shard opens a ranked Ice keyword popup")
	_expect(_keyword_panel("firebrand_volley", state, "surface_fire").contains("4 damage"), "Fire placement keeps its ranked keyword popup")
	for card_id: String in ["rite_of_noon", "rite_of_the_mountain", "salamander_heart"]:
		var printed: String = "Light 4" if card_id == "rite_of_noon" else "5 Stoneskin"
		var rows: Array = Display.for_card(card_id, state)["summary_rows"]
		_expect(Icons.plain_text_for_rows(rows).replace("\u00a0", " ").contains(printed), "%s face shows %s" % [card_id, printed])
		_expect(Display.resolved_rules_text(card_id, state).replace("\u00a0", " ").contains(printed), "%s inspection shows %s" % [card_id, printed])
	Rites.start(state, "rite_of_the_pyre", GameData.card_def("rite_of_the_pyre"))
	var popup: String = _keyword_panel("firebrand_volley", state, "surface_fire")
	_expect(popup.contains("An enemy entering Fire takes 6 damage, and an enemy starting on Fire takes 7."), "Firebrand Volley uses the player's Fire source for the active Pyre bonus")
	Surfaces.place(state, target, "fire", {"actor_kind": "player"})
	var fire_text: String = preload("res://scripts/board_surface_presentation.gd").tooltip(state, target)
	_expect(fire_text.contains("takes 6 damage") and fire_text.contains("takes 7."), "Player Fire tile prints Kindling plus Pyre as 6 entry and 7 start")
	for start: bool in [false, true]:
		var burned: Dictionary = engine._surface_contact(state.duplicate(true), "enemy", 1, engine.INVALID_TILE, start)
		_expect(Fixture.hp(state, 1) - Fixture.hp(burned, 1) == (7 if start else 6), "Fire tile and combat agree with all active modifiers")
	for card_id: String in ["rite_of_noon", "rite_of_the_mountain", "salamander_heart"]:
		Rites.start(state, card_id, GameData.card_def(card_id))
		var entries: Array[Dictionary] = Rites.hud_entries(state)
		var expected: String = "Light 4" if card_id == "rite_of_noon" else "5 Stoneskin"
		_expect(str(entries.back().get("tooltip")).contains(expected), "%s active HUD badge shows %s" % [card_id, expected])
	var split_text: String = Glossary.combat_definition("surface_fire", state, {"actor_kind": "player"})
	_expect(split_text == "You take 0 damage entering Fire, and 0 starting on Fire.\nAn enemy entering Fire takes 6 damage, and an enemy starting on Fire takes 7.", "Fire tooltip names only the immune hero and preserves the enemy's resolved amounts")
	_expect(Glossary.combat_definition("surface_fire", {}) == Glossary.definition("surface_fire"), "Equal Fire values keep the base sentence")
	var context: Dictionary = preload("res://scripts/run_score_rules.gd").analytics_context({"progression": {"skills": ["quick_wits"]}})
	_expect(context["progression_skills"] == ["quick_wits"] and context["progression_skill_ranks"] == {}, "Score context reads the legacy skills list without fabricating ranks")
	print("SKL01 REVIEW reflect, Yoke, ground, Rite rows and legacy score context")
	_check_fire_condition_creator(engine, target)

func _check_fire_condition_creator(engine: Combat, target: Vector2i) -> void:
	var state: Dictionary = Fixture.fixture(engine)
	var host: Node = RunScene.instantiate()
	host.set("_combat_state", state)
	state["deck"]["hand"] = ["scorch"]
	Rites.start(state, "rite_of_the_pyre", GameData.card_def("rite_of_the_pyre"))
	_expect(_keyword_panel("scorch", state, "surface_fire") == Glossary.definition("surface_fire"), "Unaimed Scorch uses authored base Fire")
	for actor: String in ["enemy", "player"]:
		Surfaces.place(state, target, "fire", {"actor_kind": actor})
		state["card_display_fire_condition_tile"] = target
		var line: String = _keyword_panel("scorch", state, "surface_fire")
		var tile_rules: Array[Dictionary] = preload("res://scripts/board_surface_presentation.gd").tooltip_entries(state, target)
		_expect(line == tile_rules[0]["description"], "Scorch popup matches the aimed tile's %s-created Fire" % actor)
		var entry_damage: int = 4 if actor == "player" else 2
		var start_damage: int = entry_damage + 1
		for start: bool in [false, true]:
			var burned: Dictionary = engine._surface_contact(state.duplicate(true), "enemy", 1, engine.INVALID_TILE, start)
			_expect(Fixture.hp(state, 1) - Fixture.hp(burned, 1) == (start_damage if start else entry_damage), "%s-created Fire contact matches popup" % actor)
		print("SKL01 SCORCH creator=%s entry=%d start=%d popup=%s" % [actor, entry_damage, start_damage, line.replace("\n", " / ")])
		state["surfaces"].erase(Surfaces.tile_key(target))
	host.free()

func _pass_player_loss(engine: Combat, before: Dictionary, after: Dictionary) -> int:
	for loss: Dictionary in PassTurnStart.player_losses(engine, before, after):
		if loss.get("kind") == "player": return int(loss["amount"])
	return 0

func _keyword_panel(card_id: String, state: Dictionary, icon: String) -> String:
	for entry: Dictionary in Icons.tooltip_entries_for_rows(Display.for_card(card_id, state)["summary_rows"]):
		if entry.get("icon") == icon: return str(entry.get("description", ""))
	return ""

func _check_contact(engine: Combat, state: Dictionary, rank: int) -> void:
	var fire: Dictionary = state.duplicate(true)
	var ice: Dictionary = state.duplicate(true)
	for tile: Vector2i in [Vector2i(4, 4), Vector2i(2, 4)]:
		Surfaces.place(fire, tile, "fire")
		Surfaces.place(ice, tile, "ice")
	var hero_hp: int = state["player"]["hp"]
	var enemy_hp: int = Fixture.hp(state, 1)
	for start: bool in [false, true]:
		var base_damage: int = 3 if start else 2
		var after: Dictionary = engine._surface_contact(fire.duplicate(true), "enemy", 1, engine.INVALID_TILE, start)
		_expect(Fixture.hp(after, 1) == enemy_hp - base_damage - rank, "Fire enemy rank %d start=%s" % [rank, start])
		after = engine._surface_contact(fire.duplicate(true), "player", -1, engine.INVALID_TILE, start)
		_expect(after["player"]["hp"] == hero_hp - base_damage, "Fire hero unaffected rank %d" % rank)
		after = engine._surface_contact(ice.duplicate(true), "enemy", 1, engine.INVALID_TILE, start)
		_expect(engine._surface_actor(after, "enemy", 1)["expose"] == 2 + rank, "Ice enemy rank %d" % rank)
		after = engine._surface_contact(ice.duplicate(true), "player", -1, engine.INVALID_TILE, start)
		_expect(after["player"]["expose"] == 2, "Ice hero unaffected rank %d" % rank)
	var floor_tooltip: GDScript = preload("res://scripts/board_surface_presentation.gd")
	var fire_text: String = floor_tooltip.tooltip(fire, Vector2i(4, 4))
	_expect("%d damage" % (2 + rank) in fire_text and "takes %d." % (3 + rank) in fire_text, "Fire tooltip rank %d" % rank)
	_expect("Expose %d" % (2 + rank) in floor_tooltip.tooltip(ice, Vector2i(4, 4)), "Ice tooltip rank %d" % rank)

func _face_value(card_id: String, state: Dictionary, icon: String) -> int:
	for row: Array in Display.for_card(card_id, state)["summary_rows"]:
		for token: Dictionary in row:
			if token.get("icon") == icon and token.get("value") != null:
				return int(token["value"])
	return -100

func _card_with_action(action_type: String) -> String:
	for id: String in GameData.cards():
		for action: Dictionary in GameData.card_def(id).get("actions", []):
			if action.get("type") == action_type:
				return id
	return ""

func _expect(ok: bool, message: String) -> void:
	_checks += 1
	if not ok:
		_failures.append(message)
