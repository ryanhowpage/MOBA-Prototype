class_name FeedbackReport
extends RefCounted
## Builds a player's bug report or feedback and turns it into a Discord webhook
## message. The form that sends it is ui/feedback_form.gd.
##
## Where reports go: a Discord webhook URL, read from the first of these that
## has one:
##   1. the RELAY_FEEDBACK_WEBHOOK environment variable (handy while testing),
##   2. user://feedback.cfg (a per-machine override),
##   3. res://feedback.cfg (the project folder; exports bundle it).
## Both files look like feedback.example.cfg. feedback.cfg is in .gitignore, so
## the URL never goes into the repository. With no URL, the form says reports
## aren't set up in this build and Send stays off.
##
## Exports made where the project folder has no feedback.cfg (cloud builds from
## a fresh git checkout) still get one: the build_info export plugin bundles
## the first file export_config_path() finds (see EXPORT_CONFIG_*).
##
## A report is one embed (type, message, optional name, system info) plus,
## when system info is on, the last lines of the game's log as an attached
## log.txt. Mentions are switched off, so text like @everyone can't ping.
## Nothing here touches the simulation.

const KIND_BUG := "bug"
const KIND_FEEDBACK := "feedback"
const CONFIG_FILES := ["user://feedback.cfg", "res://feedback.cfg"]
const ENV_VAR := "RELAY_FEEDBACK_WEBHOOK"
## At export: an environment variable naming a feedback.cfg to bundle, then the
## project's shared secrets folder that cloud build sessions mount.
const EXPORT_CONFIG_ENV := "RELAY_FEEDBACK_CFG"
const EXPORT_CONFIG_FALLBACKS := ["/mnt/project-files/.secrets/feedback.cfg"]
const MAX_MESSAGE := 1500
const MAX_NAME := 64
const LOG_LINES := 50
## Bytes read from the end of the log file to find the last LOG_LINES lines.
const LOG_TAIL_BYTES := 16384
const COLOR_BUG := 0xFF5247
const COLOR_FEEDBACK := 0x4FC3F7

var kind := KIND_BUG
var message := ""
## Optional, so Ryan can follow up (a Discord name, for example).
var player_name := ""
var include_info := true
## Filled by collect(): name -> value, and the log tail (may be empty).
var info := {}
var log_text := ""


## The webhook URL, or "" when reports aren't set up in this build.
static func webhook_url() -> String:
	var env := OS.get_environment(ENV_VAR).strip_edges()
	if _looks_like_url(env):
		return env
	for path in CONFIG_FILES:
		var cfg := ConfigFile.new()
		if cfg.load(path) != OK:
			continue
		var url := str(cfg.get_value("discord", "webhook_url", "")).strip_edges()
		if _looks_like_url(url):
			return url
	return ""


## The feedback.cfg file an export should bundle when res://feedback.cfg is
## missing: the file named by RELAY_FEEDBACK_CFG, else the first fallback that
## exists and holds a webhook URL. "" when there is none.
static func export_config_path(fallbacks: Array = EXPORT_CONFIG_FALLBACKS) -> String:
	var candidates: Array = []
	var env := OS.get_environment(EXPORT_CONFIG_ENV).strip_edges()
	if env != "":
		candidates.append(env)
	candidates.append_array(fallbacks)
	for path in candidates:
		if config_has_url(str(path)):
			return str(path)
	return ""


## True when the ConfigFile at `path` holds a webhook URL.
static func config_has_url(path: String) -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return false
	return _looks_like_url(str(cfg.get_value("discord", "webhook_url", "")).strip_edges())


static func _looks_like_url(s: String) -> bool:
	return s.begins_with("https://") or s.begins_with("http://")


## The game's version as players see it: the project's version setting if one
## is set, otherwise "dev", the commit it was built from and the network
## protocol version (BuildInfo).
static func game_version() -> String:
	return "%s (commit %s, protocol %d)" % [BuildInfo.version(), BuildInfo.commit(), DedicatedServer.PROTOCOL_VERSION]


## Gathers system info and the log tail if include_info is on.
func collect(tree: SceneTree = null) -> void:
	info = {}
	log_text = ""
	if not include_info:
		return
	info["Game version"] = game_version()
	info["Build"] = "debug" if OS.is_debug_build() else "release"
	info["Godot"] = Engine.get_version_info().get("string", "?")
	var os_name := OS.get_name()
	var os_version := OS.get_version()
	info["OS"] = (os_name + " " + os_version).strip_edges()
	info["CPU"] = "%s (%d threads)" % [OS.get_processor_name(), OS.get_processor_count()]
	var gpu := RenderingServer.get_video_adapter_name()
	if gpu != "":
		info["GPU"] = gpu
	if DisplayServer.get_name() != "headless":
		var screen := DisplayServer.screen_get_size()
		var window := DisplayServer.window_get_size()
		info["Screen"] = "%dx%d" % [screen.x, screen.y]
		info["Window"] = "%dx%d %s" % [window.x, window.y, "fullscreen" if Display.is_fullscreen() else "windowed"]
	info["Locale"] = OS.get_locale()
	if tree != null and tree.current_scene != null:
		info["Screen open"] = tree.current_scene.name
	log_text = recent_log(LOG_LINES)


## The last `lines` lines of the game's log file, with the player's home
## folder replaced by ~ so their username isn't sent. "" if there is no log.
static func recent_log(lines: int) -> String:
	var path := str(ProjectSettings.get_setting_with_override("debug/file_logging/log_path"))
	if path == "" or not FileAccess.file_exists(path):
		return ""
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return ""
	var size := f.get_length()
	var start := maxi(0, size - LOG_TAIL_BYTES)
	f.seek(start)
	var text := f.get_buffer(size - start).get_string_from_utf8()
	f.close()
	var all := text.replace("\r\n", "\n").split("\n")
	if start > 0 and all.size() > 0:
		all.remove_at(0)  # Probably a partial line.
	while all.size() > 0 and all[all.size() - 1].strip_edges() == "":
		all.remove_at(all.size() - 1)
	var tail := all.slice(maxi(0, all.size() - lines))
	return scrub("\n".join(tail))


## Replaces the home folder (and its forward-slash form) with ~.
static func scrub(text: String) -> String:
	for key in ["USERPROFILE", "HOME"]:
		var home := OS.get_environment(key)
		if home.length() > 3:
			text = text.replace(home, "~").replace(home.replace("\\", "/"), "~")
	return text


## A plain-text summary of what system info will be attached, for the
## form's preview.
func info_preview() -> String:
	if not include_info:
		return "Nothing extra is attached."
	var out := PackedStringArray()
	for k in info:
		out.append("%s: %s" % [k, info[k]])
	out.append("")
	if log_text == "":
		out.append("(No log file found.)")
	else:
		out.append("Last %d log lines:" % log_text.split("\n").size())
		out.append(log_text)
	return "\n".join(out)


## The webhook message as a Dictionary (Discord's "payload_json").
func payload() -> Dictionary:
	var is_bug := kind == KIND_BUG
	var text := message.strip_edges().left(MAX_MESSAGE)
	var embed := {
		"title": "Bug report" if is_bug else "Feedback",
		"description": text,
		"color": COLOR_BUG if is_bug else COLOR_FEEDBACK,
		"timestamp": Time.get_datetime_string_from_system(true) + "Z",
		"fields": [],
	}
	var who := player_name.strip_edges().left(MAX_NAME)
	if who != "":
		embed["fields"].append({"name": "From", "value": who, "inline": true})
	for k in info:
		embed["fields"].append({"name": str(k), "value": str(info[k]).left(1024), "inline": true})
	if not include_info:
		embed["footer"] = {"text": "The player chose not to attach system info."}
	var out := {
		"username": "%s feedback" % ProjectSettings.get_setting_with_override("application/config/name"),
		"embeds": [embed],
		"allowed_mentions": {"parse": []},
	}
	if log_text != "":
		out["attachments"] = [{"id": 0, "filename": "log.txt"}]
	return out


## The request to send: {"headers": PackedStringArray, "body": PackedByteArray}.
## JSON when there is no log; multipart (JSON plus log.txt) when there is.
func request_parts() -> Dictionary:
	var json := JSON.stringify(payload())
	if log_text == "":
		return {
			"headers": PackedStringArray(["Content-Type: application/json"]),
			"body": json.to_utf8_buffer(),
		}
	var boundary := "----RelayFeedback%d%d" % [Time.get_ticks_usec(), randi()]
	var body := PackedByteArray()
	body.append_array(("--%s\r\n" % boundary).to_utf8_buffer())
	body.append_array("Content-Disposition: form-data; name=\"payload_json\"\r\n".to_utf8_buffer())
	body.append_array("Content-Type: application/json\r\n\r\n".to_utf8_buffer())
	body.append_array(json.to_utf8_buffer())
	body.append_array(("\r\n--%s\r\n" % boundary).to_utf8_buffer())
	body.append_array("Content-Disposition: form-data; name=\"files[0]\"; filename=\"log.txt\"\r\n".to_utf8_buffer())
	body.append_array("Content-Type: text/plain; charset=utf-8\r\n\r\n".to_utf8_buffer())
	body.append_array(log_text.to_utf8_buffer())
	body.append_array(("\r\n--%s--\r\n" % boundary).to_utf8_buffer())
	return {
		"headers": PackedStringArray(["Content-Type: multipart/form-data; boundary=" + boundary]),
		"body": body,
	}
