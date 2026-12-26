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


## The tutorial's lessons and the profile key that marks each one finished.
## Both follow the player's account (core/settings_sync.gd FILES).
const LESSONS := {"basics": "tutorial_done", "delta": "tutorial_delta_done"}


static func lesson_done(id: String) -> bool:
	var cfg := ConfigFile.new()
	return cfg.load(CONFIG_PATH) == OK and bool(cfg.get_value("profile", LESSONS[id], false))


## True once every lesson is finished.
static func tutorial_done() -> bool:
	return LESSONS.keys().all(lesson_done)


static func finish_lesson(id: String, voyager: String) -> void:
	var cfg := ConfigFile.new()
	cfg.load(CONFIG_PATH)
	cfg.set_value("profile", LESSONS[id], true)
	cfg.set_value("profile", "tutorial_last_voyager", voyager)
	if cfg.save(CONFIG_PATH) != OK:
		push_warning("Could not save tutorial completion")


## The Voyager the last finished lesson was played with, or "".
static func lesson_voyager() -> String:
	var cfg := ConfigFile.new()
	return str(cfg.get_value("profile", "tutorial_last_voyager", "")) if cfg.load(CONFIG_PATH) == OK else ""


const REACTOR_SLOTS := 10


static func _page_slots(pages: Array) -> Array:
	var result := []
	for entry in pages.slice(0, REACTOR_SLOTS):
		if entry is Dictionary and entry.get("name") is String and entry.get("page") is Dictionary:
			result.append({"name": entry.name, "page": entry.page.duplicate(true)})
	return result


static func reactor_pages() -> Array:
	var cfg := ConfigFile.new()
	cfg.load(CONFIG_PATH)
	var pages = cfg.get_value("reactor", "pages", [])
	return _page_slots(pages) if pages is Array else []


static func save_reactor_pages(pages: Array) -> bool:
	var cfg := ConfigFile.new()
	cfg.load(CONFIG_PATH)
	var saved := _page_slots(pages)
	cfg.set_value("reactor", "pages", saved)
	if cfg.has_section("reactor_slots"):
		for id in cfg.get_section_keys("reactor_slots"):
			var s = cfg.get_value("reactor_slots", id)
			if not s is int or s < -1 or s >= saved.size():
				cfg.erase_section_key("reactor_slots", id)
	return cfg.save(CONFIG_PATH) == OK


## Saves `pages` after page `index` was removed from them, moving every
## Voyager's remembered slot along (the removed page's Voyagers go back to
## Recommended).
static func delete_reactor_page(index: int, pages: Array) -> bool:
	var cfg := ConfigFile.new()
	cfg.load(CONFIG_PATH)
	if cfg.has_section("reactor_slots"):
		for id in cfg.get_section_keys("reactor_slots"):
			var s = cfg.get_value("reactor_slots", id)
			if not s is int or s < -1 or s == index or s > pages.size():
				cfg.erase_section_key("reactor_slots", id)
			elif s > index:
				cfg.set_value("reactor_slots", id, s - 1)
	cfg.set_value("reactor", "pages", _page_slots(pages))
	return cfg.save(CONFIG_PATH) == OK


static func reactor_page_for(voyager_id: String) -> int:
	var cfg := ConfigFile.new()
	cfg.load(CONFIG_PATH)
	var slot = cfg.get_value("reactor_slots", voyager_id, -1)
	var pages = cfg.get_value("reactor", "pages", [])
	return slot if slot is int and pages is Array and slot >= 0 and slot < _page_slots(pages).size() else -1


static func set_reactor_page_for(voyager_id: String, slot: int) -> bool:
	var cfg := ConfigFile.new()
	cfg.load(CONFIG_PATH)
	var pages = cfg.get_value("reactor", "pages", [])
	if slot < -1 or slot >= REACTOR_SLOTS or (slot >= 0 and (not pages is Array or slot >= pages.size())):
		return false
	cfg.set_value("reactor_slots", voyager_id, slot)
	return cfg.save(CONFIG_PATH) == OK
