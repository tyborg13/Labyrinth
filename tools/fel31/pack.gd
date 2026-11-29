extends SceneTree

func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() != 1:
		quit(1)
		return
	var folder: String = args[0]
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(folder.path_join("pack.json")))
	var pack := PCKPacker.new()
	if pack.pck_start(folder.path_join("probe.pck")) != OK:
		quit(1)
		return
	for name: String in manifest:
		if pack.add_file(manifest[name], folder.path_join(name)) != OK:
			push_error("FEL31 cannot pack " + name)
			quit(1)
			return
	quit(pack.flush())
