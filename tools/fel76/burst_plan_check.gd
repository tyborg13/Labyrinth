extends RefCounted
## Exercise the contact planner and its later decal observer without a renderer.
const Settings = preload("res://scripts/settings_store.gd")
const Planner = preload("res://scripts/resolved_contact_bursts.gd")
const Burst = preload("res://scripts/tile_burst_fx.gd")
const Shot = preload("res://scripts/shot_fx.gd")
const Cases = preload("res://tools/fel75/cases.gd")
const Fixture = preload("res://tests/helpers/strike_trail_fixture.gd")

const PROOF_CASES := ["sword-front", "crawler-rake", "reduced-sweep", "fire"]

static func run(expect: Callable) -> void:
	for recipe: Dictionary in Cases.all():
		if recipe["id"] not in PROOF_CASES: continue
		var plan: Dictionary = fixture_plan(recipe)
		var element: String = "fire" if recipe["id"] == "fire" else ("steel" if recipe.get("reduced", false) else "")
		var intended: Array = [element + "_hit_rear", element + "_hit_front"] if not element.is_empty() else []
		print("FEL76 BURST AFTER %s: %s" % [recipe["id"], JSON.stringify(plan)])
		expect.call(plan["rows"] == intended, recipe["id"] + " selects its approved hit rows")
		expect.call(plan["no_loss_rows"] == ([element + "_floor_rear", element + "_floor_front"] if not element.is_empty() else []),
			recipe["id"] + " selects its approved floor rows")
		expect.call(plan["late_rows"].is_empty(), recipe["id"] + " cannot respawn the contact as a decal")
		expect.call(plan["covered"], recipe["id"] + " retains the contact tile claim")

	for recipe: Dictionary in Cases.all():
		if recipe["id"] not in ["reduced-sweep", "sword-front", "warden-sweep"]: continue
		recipe["reduced"] = true
		var plan: Dictionary = fixture_plan(recipe)
		print("FEL76 REDUCED AFTER %s: %s" % [recipe["id"], JSON.stringify(plan)])
		expect.call(plan["rows"] == ["steel_hit_rear", "steel_hit_front"], recipe["id"] + " retains release's still hit rows")
		expect.call(plan["no_loss_rows"] == ["steel_floor_rear", "steel_floor_front"], recipe["id"] + " retains release's still floor rows")
		expect.call(plan["late_rows"].is_empty(), recipe["id"] + " emits one reduced-motion contact")

	var state: Dictionary = Fixture.state()
	var to: Vector2i = state["enemies"][0]["pos"]
	var from: Vector2i = state["player"]["pos"]
	var effect: Dictionary = {"from": from, "to": to, "tiles": [to], "protagonist_melee": true, "element": "none"}
	for kind: String in ["ranged", "push", "pull", "aoe"]:
		var action: Dictionary = effect.merged({"kind": kind, "action_type": kind})
		var plan: Dictionary = _plan(state, state, action)
		var expected: Array = ["steel_floor_rear", "steel_floor_front"] if kind == "aoe" else []
		expect.call(plan["rows"] == expected, kind + " retains the existing contact plan")
	var ranged_without_shot: Dictionary = effect.merged({"kind": "ranged", Shot.RESOLVED_KEY: ""})
	expect.call(_plan(state, state, ranged_without_shot)["rows"] == ["steel_floor_rear", "steel_floor_front"],
		"Ranged without a shot retains its steel fallback")
	for element: String in ["fire", "ice", "lightning", "air", "earth", "shadow"]:
		var action: Dictionary = effect.merged({"kind": "melee", "element": element}, true)
		var plan: Dictionary = _plan(state, state, action, true)
		expect.call(plan["rows"] == [element + "_floor_rear", element + "_floor_front"],
			element + " retains elemental melee still rows")
	var ordinary: Dictionary = effect.merged({"kind": "melee", "protagonist_melee": false}, true)
	expect.call(_plan(state, state, ordinary)["rows"] == ["steel_floor_rear", "steel_floor_front"],
		"An untrailed melee retains its existing contact")
	for enemy: String in ["grave_surgeon", "veilbound_acolyte", "cinder_droplet", "cinder_ooze", "vyraketh"]:
		state["enemies"][0]["type"] = enemy
		var action: Dictionary = {"kind": "melee", "actor_key": "enemy_1", "enemy_type": enemy,
			"from": to, "to": from, "element": "none"}
		expect.call(_plan(state, state, action)["rows"] == ["steel_floor_rear", "steel_floor_front"],
			enemy + " retains the existing bespoke contact plan")
	for enemy: String in ["warden", "harrier", "lightning_wisp", "tharokh"]:
		state["enemies"][0]["type"] = enemy
		var action: Dictionary = {"kind": "melee", "actor_key": "enemy_1", "enemy_type": enemy,
			"from": to, "to": from, "element": "none"}
		expect.call(_plan(state, state, action)["rows"].is_empty(),
			enemy + " leaves its direct contact to the trail")
	state["enemies"][0]["type"] = "tharokh"
	var dragon_area: Dictionary = {"kind": "aoe", "actor_key": "enemy_1", "enemy_type": "tharokh",
		"from": to, "to": from, "tiles": [from], "element": "none"}
	expect.call(_plan(state, state, dragon_area)["rows"] == ["steel_floor_rear", "steel_floor_front"],
		"Dragon area retains its existing contact")

static func fixture_plan(recipe: Dictionary) -> Dictionary:
	var state: Dictionary = Fixture.state()
	state["enemies"][0]["type"] = recipe["enemy"]
	var enemy_hit: bool = recipe.has("intent")
	var from: Vector2i = state["enemies"][0]["pos"] if enemy_hit else state["player"]["pos"]
	var to: Vector2i = state["player"]["pos"] if enemy_hit else state["enemies"][0]["pos"]
	var effect: Dictionary = {"kind": "melee", "action_type": "melee", "from": from, "to": to,
		"element": recipe.get("element", "none"), "protagonist_melee": not enemy_hit,
		"protagonist_weapon_motion": recipe.get("motion", "sword")}
	if enemy_hit:
		effect["actor_key"] = "enemy_1"
		effect["intent_id"] = recipe["intent"]
	var after: Dictionary = state.duplicate(true)
	var victim: Dictionary = after["player"] if enemy_hit else after["enemies"][0]
	victim["hp"] = int(victim["hp"]) - 1
	var reduced: bool = recipe.get("reduced", false)
	var result: Dictionary = _plan(state, after, effect.duplicate(true), reduced)
	result["no_loss_rows"] = _plan(state, state, effect, reduced)["rows"]
	return result

static func _plan(before: Dictionary, after: Dictionary, effect: Dictionary, reduced: bool = false) -> Dictionary:
	var planner: RefCounted = Planner.new()
	var specs: Array[Dictionary]
	var visible: Callable = func(_tile: Vector2i) -> bool: return true
	var prior: bool = Settings.applied_reduced_motion_enabled()
	if prior != reduced: _apply_motion(reduced)
	planner.begin(before, effect)
	planner.append_attack(specs, effect, before, after, visible)
	if prior != reduced: _apply_motion(prior)
	var covered: bool = Planner.suppresses_decal(effect, effect["to"])
	var shown: Dictionary = {"impact_decals": [{"tile": effect["to"], "element": effect["element"]}]}
	var late: Array[Dictionary] = planner.observe(shown, after, visible)
	return {"rows": _rows(specs, after["grid"], visible, reduced), "covered": covered,
		"late_rows": _rows(late, after["grid"], visible, reduced)}

static func _apply_motion(reduced: bool) -> void:
	Settings.apply_settings(Settings.default_settings().merged({"reduced_motion": reduced}, true), null, false)

static func _rows(specs: Array[Dictionary], grid: Array, visible: Callable, reduced: bool) -> Array[String]:
	var result: Array[String]
	var row_names: Dictionary
	for key: String in Burst.metadata()["rows"]:
		row_names[int(Burst.metadata()["rows"][key])] = key
	for spec: Dictionary in specs:
		for entry: Dictionary in Burst.plan(spec, grid, spec.get("contact_hits", {}), visible, reduced):
			result.append(row_names[entry["rear"]])
			result.append(row_names[entry["front"]])
	return result
