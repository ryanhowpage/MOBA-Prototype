class_name PlayerProfile
extends RefCounted
## The player's in-game name (IGN): what floats over their champion instead of
## the champion's name, and what the lobby, draft and server messages call them.
## Set on the Multiplayer screen, saved in user://profile.cfg between sessions.
## The server runs every name it receives through `sanitize` too, so a modified
## client can't send an empty, overlong or unprintable name.

const CONFIG_PATH := "user://profile.cfg"
const MIN_LENGTH := 3
const MAX_LENGTH := 16
## Used until the player picks a name.
const DEFAULT_NAME := "Player"

static var _cached := ""


## The saved name, or DEFAULT_NAME when none is saved (or the saved one no
## longer passes `sanitize`).
static func player_name() -> String:
	if _cached != "":
		return _cached
	var cfg := ConfigFile.new()
	var saved := ""
	if cfg.load(CONFIG_PATH) == OK:
		saved = sanitize(str(cfg.get_value("profile", "name", "")))
	_cached = saved if saved != "" else DEFAULT_NAME
	return _cached


## Saves `raw` as the player's name. False (and nothing saved) if it isn't valid.
static func save_name(raw: String) -> bool:
	var clean := sanitize(raw)
	if clean == "":
		return false
	var cfg := ConfigFile.new()
	cfg.load(CONFIG_PATH)
	cfg.set_value("profile", "name", clean)
	cfg.save(CONFIG_PATH)
	_cached = clean
	return true


## Why `raw` can't be a name, or "" when it can.
static func problem(raw: String) -> String:
	var s := _collapse(raw)
	if s.length() < MIN_LENGTH:
		return "Names Need At Least %d Characters." % MIN_LENGTH
	if s.length() > MAX_LENGTH:
		return "Names Can Have At Most %d Characters." % MAX_LENGTH
	var has_alnum := false
	for ch in s:
		if not _allowed(ch):
			return "Names Can Use Letters, Digits, Spaces, - _ And . Only."
		if _is_alnum(ch):
			has_alnum = true
	if not has_alnum:
		return "Names Need At Least One Letter Or Digit."
	return ""


## `raw` trimmed with runs of spaces collapsed, or "" if the result isn't a
## valid name (see `problem`).
static func sanitize(raw: String) -> String:
	if problem(raw) != "":
		return ""
	return _collapse(raw)


static func _collapse(raw: String) -> String:
	var out := ""
	for part in raw.strip_edges().split(" ", false):
		out += (" " if out != "" else "") + part
	return out


static func _is_alnum(ch: String) -> bool:
	var c := ch.unicode_at(0)
	return (c >= 48 and c <= 57) or (c >= 65 and c <= 90) or (c >= 97 and c <= 122)


static func _allowed(ch: String) -> bool:
	return _is_alnum(ch) or ch in [" ", "-", "_", "."]


static func tutorial_done() -> bool:
	var cfg := ConfigFile.new()
	return cfg.load(CONFIG_PATH) == OK and bool(cfg.get_value("profile", "tutorial_done", false))


static func finish_tutorial(voyager: String) -> void:
	var cfg := ConfigFile.new()
	cfg.load(CONFIG_PATH)
	cfg.set_value("profile", "tutorial_done", true)
	cfg.set_value("profile", "tutorial_last_voyager", voyager)
	if cfg.save(CONFIG_PATH) != OK:
		push_warning("Could not save tutorial completion")
