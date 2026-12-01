class_name BuildInfo
extends RefCounted
## The game's version, commit and network protocol, for the main menu's
## corner label and feedback reports. The version is the project setting
## application/config/version (its ".dev" override in the DEV client). The commit is the short git hash baked into
## res://build_info.cfg by the export plugin (addons/build_info); when the game
## runs from the editor or a checkout instead, it asks git directly.

const FILE := "res://build_info.cfg"

static var _commit := ""


## The project's version, like "0.1.0", or "dev" if none is set.
static func version() -> String:
	var raw: Variant = ProjectSettings.get_setting_with_override("application/config/version")
	var v := "" if raw == null else str(raw).strip_edges()
	return v if v != "" else "dev"


## The short commit hash this build was made from, or "unknown".
static func commit() -> String:
	if _commit == "":
		_commit = _read_commit()
	return _commit


## One line for the menu, like "v0.1.0 · 72f8601 · protocol 24".
static func label() -> String:
	return "v%s · %s · protocol %d" % [version(), commit(), DedicatedServer.PROTOCOL_VERSION]


static func _read_commit() -> String:
	var cfg := ConfigFile.new()
	if cfg.load(FILE) == OK:
		var baked := str(cfg.get_value("build", "commit", "")).strip_edges()
		if baked != "":
			return baked
	# Not an exported build: ask git, if this is a checkout with git on PATH.
	if not OS.has_feature("template"):
		var found := git_commit(ProjectSettings.globalize_path("res://"))
		if found != "":
			return found
	return "unknown"


## Runs git in dir for the short HEAD hash, with "-dirty" if files changed.
## Returns "" if git or the repository is missing.
static func git_commit(dir: String) -> String:
	var out: Array = []
	if OS.execute("git", ["-C", dir, "rev-parse", "--short", "HEAD"], out) != 0 or out.is_empty():
		return ""
	var hash := str(out[0]).strip_edges()
	if hash == "":
		return ""
	var status: Array = []
	if OS.execute("git", ["-C", dir, "status", "--porcelain", "--untracked-files=no"], status) == 0 \
			and not status.is_empty() and str(status[0]).strip_edges() != "":
		hash += "-dirty"
	return hash
