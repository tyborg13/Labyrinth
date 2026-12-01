extends SceneTree

const Checks = preload("event_checks.gd")
const View = preload("res://scripts/event_view.gd")

func _initialize() -> void:
	preload("res://scripts/parallel_runtime.gd").apply_from_environment()
	_run.call_deferred()

func _run() -> void:
	var canvas := SubViewport.new()
	canvas.size = Checks.PROOF_SIZE
	root.add_child(canvas)
	var view := View.new()
	canvas.add_child(view)
	var defects: Array[String]
	for inventory: String in Checks.INVENTORIES:
		await Checks.door_rows(view, inventory, defects)
	var audited: int = await Checks.audit(view, defects)
	print("PTF10 EVENTS audited=%d defects=%s" % [audited, JSON.stringify(defects)])
	canvas.queue_free()
	await process_frame
	quit()
