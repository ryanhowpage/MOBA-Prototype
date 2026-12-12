extends SceneTree
## Prints the tournament join fingerprint of an exported build, so the client
## and server workflows can be compared in their logs:
##   godot --headless --main-pack <exported exe or pck> --script res://tools/ci/print_fingerprint.gd
## (run from the project folder so the script path resolves; the pack's own
## files are what it hashes).


func _init() -> void:
	var fp = load("res://net/tournament_fingerprint.gd")
	var cfg := ConfigFile.new()
	cfg.load("res://build_info.cfg")
	var info: Dictionary = Engine.get_version_info()
	print("Fingerprint stamp: revision=%s source=%s" % [cfg.get_value("build", "revision", ""), cfg.get_value("build", "source_sha256", "")])
	print("Fingerprint engine: %s %s" % [info.string, info.hash])
	var ids: PackedStringArray = fp.identity()
	print("Fingerprint identity: build=%s data=%s" % [ids[0], ids[1]])
	quit()
