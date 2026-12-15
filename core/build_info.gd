class_name BuildInfo
extends RefCounted
## The game's patch number, commit and network protocol, for the main menu's
## corner label and feedback reports. Patches are numbers only: 0.01, 0.02 and
## so on. The patch is the project setting application/config/version, which
## on DEV is the NEXT patch (the one DEV will become on its LIVE promotion) and
## on main is the patch LIVE is on. Each DEV launcher build adds its build
## number, so DEV shows "0.16.4" for the fourth DEV build toward patch 0.16
## (RELAY_BUILD_NUMBER, baked by the export plugin). The commit is the short
## git hash baked into res://build_info.cfg by the export plugin
## (addons/build_info); when the game runs from the editor or a checkout
## instead, it asks git directly. See docs/ops/patch-numbers.md.

const FILE := "res://build_info.cfg"

static var _commit := ""
static var _build := -2


## The patch number, like "0.16", or "0.00" if none is set.
static func patch() -> String:
	var raw: Variant = ProjectSettings.get_setting_with_override("application/config/version")
	var v := "" if raw == null else str(raw).strip_edges()
	return v if v != "" else "0.00"


## The DEV build number baked in by the launcher's build, or -1 when there is
## none (main builds, local exports, the editor).
static func build_number() -> int:
	if _build == -2:
		_build = -1
		var cfg := ConfigFile.new()
		if cfg.load(FILE) == OK:
			var n := int(cfg.get_value("build", "number", -1))
			if n > 0:
				_build = n
	return _build


## The full numeric version: the patch ("0.15") on main, and the patch plus
## the DEV build number ("0.16.4") on a DEV launcher build.
static func version() -> String:
	var n := build_number()
	return patch() if n <= 0 else "%s.%d" % [patch(), n]


## The short commit hash this build was made from, or "unknown".
static func commit() -> String:
	if _commit == "":
		_commit = _read_commit()
	return _commit


## One line for logs and server status, like "Patch 0.16.4 · 72f8601 · protocol 24".
static func label() -> String:
	return "Patch %s · %s · protocol %d" % [version(), commit(), DedicatedServer.PROTOCOL_VERSION]


## The player-facing line, numbers only: "Patch 0.16.4 · Protocol 24".
static func player_label() -> String:
	return "Patch %s · Protocol %d" % [version(), DedicatedServer.PROTOCOL_VERSION]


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
