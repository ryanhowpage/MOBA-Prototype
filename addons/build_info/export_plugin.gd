@tool
extends EditorExportPlugin
## At export, asks git for the short commit hash and adds it to the pack as
## res://build_info.cfg, so the exported game's main menu can show it.


func _get_name() -> String:
	return "BuildInfo"


func _export_begin(_features: PackedStringArray, _is_debug: bool, _path: String, _flags: int) -> void:
	var hash := BuildInfo.git_commit(ProjectSettings.globalize_path("res://"))
	if hash == "":
		hash = "unknown"
		push_warning("Build info: git not found, the menu will show commit \"unknown\".")
	var cfg := ConfigFile.new()
	cfg.set_value("build", "commit", hash)
	cfg.set_value("build", "exported", Time.get_datetime_string_from_system(true))
	add_file(BuildInfo.FILE, cfg.encode_to_text().to_utf8_buffer(), false)
	print("Build info: commit %s" % hash)
