@tool
extends EditorExportPlugin
## At export, takes the short commit hash from RELAY_BUILD_COMMIT or asks git for it, and adds it to the pack as
## res://build_info.cfg, so the exported game's main menu can show it.
## Also makes sure the Feedback / Report bug form has somewhere to send: if the
## project folder has no feedback.cfg (a cloud build from a fresh checkout), it
## bundles the one FeedbackReport.export_config_path() finds. The URL is never
## printed.


func _get_name() -> String:
	return "BuildInfo"


func _export_begin(features: PackedStringArray, _is_debug: bool, _path: String, _flags: int) -> void:
	# A release pipeline (the launcher's GitHub build) sets RELAY_BUILD_COMMIT to
	# the commit it checked out, so files the import step rewrites can't mark
	# the build "-dirty". Local exports still ask git.
	var hash := OS.get_environment("RELAY_BUILD_COMMIT").strip_edges()
	if hash == "":
		hash = BuildInfo.git_commit(ProjectSettings.globalize_path("res://"))
	if hash == "":
		hash = "unknown"
		push_warning("Build info: git not found, the menu will show commit \"unknown\".")
	var cfg := ConfigFile.new()
	cfg.set_value("build", "commit", hash)
	cfg.set_value("build", "exported", Time.get_datetime_string_from_system(true))
	add_file(BuildInfo.FILE, cfg.encode_to_text().to_utf8_buffer(), false)
	print("Build info: commit %s" % hash)
	_bundle_feedback_config(features)


func _bundle_feedback_config(features: PackedStringArray) -> void:
	if features.has("dedicated_server"):
		return
	if FeedbackReport.config_has_url("res://feedback.cfg"):
		print("Feedback: bug reports go to the webhook in the project's feedback.cfg.")
		return
	var src := FeedbackReport.export_config_path()
	if src == "":
		push_warning("Feedback: no feedback.cfg found, so bug reports are OFF in this build. Put it in the project folder or set %s." % FeedbackReport.EXPORT_CONFIG_ENV)
		return
	add_file("res://feedback.cfg", FileAccess.get_file_as_bytes(src), false)
	print("Feedback: bundled feedback.cfg from %s, so bug reports reach Discord." % src)
