extends RefCounted
## Contact-playback rigs publish impact FX only at contact. Their trail has a
## separate presentation clock, so the actual pre-contact swing can emit light.
const Trail = preload("res://scripts/strike_trail_fx.gd")
const Points = preload("res://scripts/enemy_strike_points.gd")
const Action = preload("res://scripts/maquette_cutout_runtime/action.gd")
const SavedPose = preload("res://scripts/maquette_cutout_runtime/strike_points.gd")
const SWING_SPEED_FRACTION: float = 0.25
const CONTACT_TAIL: float = 0.10
const SWEEP_LEAD_SECONDS: float = float(Trail.SWEEP_LEAD_FRAMES) / 60.0

static func sweep_clock(source: Dictionary, effect: Dictionary, shown: Dictionary, boundary: float,
		window: Vector2, adapter: Dictionary) -> Dictionary:
	var frames: int = int(shown.get("effect_frame_count", 0))
	var step: float = 1.0 / float(maxi(1, frames))
	var contact_frame: int = ceili((boundary - 0.0001) * frames)
	var peak: float = float(contact_frame) * step if frames > 0 else boundary
	var earliest: float = 0.0
	if not adapter.is_empty():
		# The adapter already maps its exact authored contact to the effect boundary.
		peak = boundary
		var clip: String = Action.clip_for(effect, source)
		var frame_seconds: float = Action.seconds_for(source["type"], clip) / int(adapter["clip_frames"])
		var prior_frames: int = _lead_samples(frame_seconds)
		var intervals: int = int(adapter["contact_frame"])
		if intervals > 0:
			earliest = peak * float(maxi(0, intervals - prior_frames)) / float(intervals)
	elif frames > 0:
		# Ordinary sweeps use the production pose cadence. The legacy Warden
		# and maquette attacks submit one authored pose per 60 Hz step.
		var frame_seconds: float = 1.0 / Action.FPS
		if str(source["type"]) == "warden":
			frame_seconds = Points.MODELS["warden"].ATTACK_FRAME_SECONDS
		var prior_frames: int = _lead_samples(frame_seconds)
		earliest = float(maxi(0, contact_frame - prior_frames)) * step
	return {"window": Vector2(maxf(window.x, earliest), window.y), "peak": peak}

static func _lead_samples(frame_seconds: float) -> int:
	# The first eligible pose may be held through a display boundary.
	# Leave that boundary between the envelope start and its first light.
	return maxi(0, floori((SWEEP_LEAD_SECONDS + 0.000001) / frame_seconds) - 1)

static func visual_progress(progress: float, peak: float) -> float:
	return Action.contact_phase(progress, peak, Trail.CONTACT)

var _profiles: Dictionary = {}

static func decorate(shown: Dictionary, effect: Dictionary, actor: Dictionary,
		phase: float, authored_contact: float) -> void:
	if str(effect.get("kind","")) not in ["melee","aoe"]: return
	if not bool(Points.settings(str(actor["type"]),effect).get("live_weapon",false)): return
	var contact: float = Points.contact(effect)
	shown["strike_trail_effect"] = effect
	shown["strike_trail_progress"] = contact * phase / authored_contact if phase < authored_contact else contact + (1.0-contact) * (phase-authored_contact) / (1.0-authored_contact)

func profile(renderer: Node, actor: Dictionary, effect: Dictionary, settings: Dictionary, boundary: float) -> Dictionary:
	var clip: String = Action.clip_for(effect,actor)
	if clip.is_empty(): return {}
	var key: Array = [renderer.get_instance_id(),renderer.facing,renderer.mirrored,clip,boundary]
	if _profiles.has(key): return _profiles[key]
	var definition: Dictionary = Action.data_for(str(actor["type"]))["clips"][clip]
	var contact: float = float(definition["contact"])
	var intervals: int = Action.frames_for(str(actor["type"]),clip)-1
	var contact_frame: int = ceili(contact*intervals)
	var rig: Node2D = renderer.rigs[renderer.facing]
	var saved: Array[Dictionary] = SavedPose.save_nodes(rig)
	var angles: Dictionary = rig.precise_angles.duplicate(true)
	var speeds: Array[float]
	var phases: Array[float]
	var previous := Vector2.ZERO
	var peak: float = 0.0
	for frame: int in range(contact_frame+1):
		var phase: float = Action.contact_phase(float(frame)/intervals,float(contact_frame)/intervals,contact)
		rig.apply_pose(clip,phase)
		var tip: Vector2 = Points.live_sample(renderer,settings,phase)["tip"]
		var speed: float = 0.0 if frame==0 else tip.distance_to(previous)
		speeds.append(speed)
		phases.append(phase)
		peak = maxf(peak,speed)
		previous = tip
	SavedPose.restore_nodes(saved)
	rig.precise_angles = angles
	var start: int = 0
	for frame: int in range(1,speeds.size()):
		if speeds[frame]>peak*SWING_SPEED_FRACTION and speeds[frame-1]<=peak*SWING_SPEED_FRACTION:
			start = frame-1
	var result: Dictionary = {"window":Vector2(boundary*phases[start]/contact,boundary+CONTACT_TAIL),
		"contact_tail":CONTACT_TAIL,"swing_start_frame":start,"contact_frame":contact_frame,
		"clip_frames":intervals+1,"contact_tip":previous,"peak_source_speed":peak,"clock":"contact_playback_swing"}
	_profiles[key] = result
	return result
