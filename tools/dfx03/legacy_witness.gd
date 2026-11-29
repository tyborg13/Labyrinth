extends "res://tools/dfx02/witness.gd"
## Preserve the original witness's undeclared-Tharokh fixture in this process.
## Production data on disk and the original witness are unchanged.

func _run() -> void:
	Fx.Data.data["dragons"].erase("tharokh")
	await super._run()
