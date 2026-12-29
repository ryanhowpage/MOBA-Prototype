@tool
extends EditorExportPlugin
## At export, takes the short commit hash from RELAY_BUILD_COMMIT or asks git for it, and adds it to the pack as
## res://build_info.cfg, so the exported game's main menu can show it.
## Also makes sure the Feedback / Report bug form has somewhere to send: if the
## project folder has no feedback.cfg (a cloud build from a fresh checkout), it
## bundles the one FeedbackReport.export_config_path() finds. The URL is never
## printed.
## With RELAY_SPLIT_PACKS=1 the game data goes into a .pck beside the exe instead
## of inside it, ready for tools/split_build.py. Only the launcher's workflow
## sets it: an export by hand stays one file that is easy to pass on.


func _get_name() -> String:
	return "BuildInfo"


func _supports_platform(platform: EditorExportPlatform) -> bool:
	return platform is EditorExportPlatformPC


func _get_export_options_overrides(_platform: EditorExportPlatform) -> Dictionary:
	return {"binary_format/embed_pck": false} if OS.get_environment("RELAY_SPLIT_PACKS") == "1" else {}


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
	# DEV launcher builds are numbered per patch (0.16.1, 0.16.2, ...): the
	# publish workflow passes the number. Main builds and local exports have none.
	var number := OS.get_environment("RELAY_BUILD_NUMBER").strip_edges()
	if number.is_valid_int() and int(number) > 0:
		cfg.set_value("build", "number", int(number))
	var fingerprint = preload("res://net/tournament_fingerprint.gd")
	cfg.set_value("build", "revision", fingerprint.revision())
	cfg.set_value("build", "source_sha256", fingerprint.source_digest())
	cfg.set_value("build", "exported", Time.get_datetime_string_from_system(true))
	add_file(BuildInfo.FILE, cfg.encode_to_text().to_utf8_buffer(), false)
	# The DEV server workflow passes its referee password from a repository
	# secret. Anyone can download that build, so it holds only a salted hash.
	# The variable is unset for client exports.
	var admin := OS.get_environment("RELAY_ADMIN_PASSWORD").strip_edges()
	if admin != "":
		var adm := ConfigFile.new()
		var salt := Crypto.new().generate_random_bytes(16).hex_encode()
		adm.set_value("server", "admin_salt", salt)
		adm.set_value("server", "admin_hash", preload("res://net/competition.gd").password_hash(admin, salt))
		add_file("res://server_admin.cfg", adm.encode_to_text().to_utf8_buffer(), false)
		print("Build info: hash of the referee password bundled for the server.")
	print("Build info: patch %s, build %s, commit %s" % [BuildInfo.patch(), number if number != "" else "-", hash])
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


## Keep gameplay definitions readable in the pack so the join check hashes
## the files the engine actually loads, on every export platform.
func _export_file(path: String, _type: String, _features: PackedStringArray) -> void:
	if path.begins_with("res://data/") and path.get_extension() in ["gd", "tres"]:
		add_file(path, FileAccess.get_file_as_bytes(path), false)
		skip()
