extends Node
## Keeps the player's settings, item builds and Reactor pages with their Relay
## account, so they follow them to another computer. Autoloaded as
## "SettingsSync".
##
## The files in user:// stay the game's own copy: every screen reads and saves
## them exactly as before, signed in or not. This node only compares them with
## the account's copy (GET and PUT /v1/me/settings, tools/accounts/settings.go):
##   on the main menu   loads the account's copy, merges it with the files and
##                      has each system read its file again
##   after a change     saves it to the account a few seconds later, also in a
##                      match
## Without a sign-in (no launcher, a server, tests) it does nothing. Offline,
## changes wait in the files and go up the next time.
##
## Merging is per entry (see collect()). An entry changed here since the last
## sync wins over the account's; every other entry follows the account. The
## first time an account is used on a computer, the account's entries win and
## the computer's own builds, pages and draft plans are added to them; the old
## files are copied to BACKUP_DIR first.
##
## What stays on each computer: window mode, resolution, graphics quality, UI
## scale, brightness, the shop's size, saved server addresses and the slow-frame
## log. DEV and main keep separate copies on the account, like their folders.

## The account's copy was loaded into this computer's files.
signal applied
## status_text() changed.
signal status_changed

const STATE_PATH := "user://account_sync.cfg"
const BACKUP_DIR := "user://settings_backup"
const DRAFT_PATH := "user://draft_tool.json"
const BUILDS_PATH := "user://item_builds.cfg"
const KEYBINDS_PATH := "user://keybinds.cfg"
const PROFILE_PATH := "user://profile.cfg"

## Entries copied as they are: name -> [file, {section: [keys]}]. No keys
## means every key of that section.
const FILES := {
	"audio": ["user://audio_settings.cfg", {"volume": []}],
	"cursor": ["user://cursor_settings.cfg", {"cursor": []}],
	"display": ["user://display_settings.cfg", {"combat_text": [], "camera": [], "controls": [], "minimap": []}],
	"hud": ["user://hud.cfg", {"controls": ["expanded"]}],
	"profile": [PROFILE_PATH, {"profile": ["tutorial_done", "tutorial_last_voyager"]}],
	"bots": ["user://bot_setup.cfg", {"bots": ["random_voyagers"]}],
}
const DRAFT_KEYS := ["lists", "plans", "ai_list"]

## How often the files are checked for changes, and the shortest gap between
## two saves (the account service allows 30 requests a minute per address).
const CHECK_SECONDS := 3.0
const SAVE_GAP := 15.0
## On the main menu the account's copy is loaded again after this long, in
## case the game stayed open while the player used another computer.
const RELOAD_SECONDS := 300.0
const RETRY_MAX := 300.0

enum Status { OFF, SIGNED_OUT, WORKING, SAVED, WAITING, TOO_LARGE }

var status := Status.SIGNED_OUT
var _account := ""   ## Account the files belong to ("" before the first sync).
var _base := {}      ## The account's entries as of the last sync.
var _on := true
var _doc := {}       ## The account's whole copy, unknown entries included.
var _rev := -1       ## Its revision; -1 until loaded this session.
var _seen := {}      ## File times when the files last matched _doc.
var _busy := false
var _next_load := 0.0
var _next_save := 0.0
var _retry := 0.0
var _check_left := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var cfg := ConfigFile.new()
	if cfg.load(STATE_PATH) == OK:
		_account = str(cfg.get_value("sync", "account", ""))
		_on = cfg.get_value("sync", "on", true) == true
		var base = cfg.get_value("sync", "base", {})
		_base = base if base is Dictionary else {}
	if not AccountSession.signed_in() or OS.has_feature("dedicated_server"):
		set_process(false)
		return
	status = Status.WORKING if _on else Status.OFF


func _process(delta: float) -> void:
	_check_left -= delta
	if _check_left > 0.0:
		return
	_check_left = CHECK_SECONDS if _rev >= 0 else 0.25
	tick()


## Settings > Gameplay > Save Settings To My Account.
func is_on() -> bool:
	return _on


func set_on(on: bool) -> void:
	if on == _on:
		return
	_on = on
	_save_state()
	_rev = -1
	_next_load = 0.0
	_check_left = 0.0
	if AccountSession.signed_in():
		_set_status(Status.WORKING if on else Status.OFF)


func status_text() -> String:
	match status:
		Status.OFF:
			return "Off. Your settings stay on this computer."
		Status.WORKING:
			return "Checking your account..."
		Status.SAVED:
			return "Saved to your account."
		Status.WAITING:
			return "Can't reach your account right now. Your changes are safe on this computer and will be saved later."
		Status.TOO_LARGE:
			return "Too many saved builds or draft plans to fit on your account. They are safe on this computer."
	return "Sign in with Discord in the launcher to use this."


func _set_status(s: Status) -> void:
	if not _on:
		s = Status.OFF
	if s != status:
		status = s
		status_changed.emit()


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


## One look at what needs doing: load the account's copy, or save a change.
func tick() -> void:
	if _busy or not _on:
		return
	if not AccountSession.signed_in():
		_set_status(Status.SIGNED_OUT)
		return
	_busy = true
	if _now() >= _next_load and _can_apply():
		await _load_from_account()
	elif _rev >= 0 and _now() >= _next_save:
		await _save_changes()
	_busy = false


## Files are only replaced on the main menu, with no screen open that keeps
## its own copy of them.
func _can_apply() -> bool:
	var scene := get_tree().current_scene
	return scene != null and scene.has_method("can_reload_settings") and scene.can_reload_settings() \
			and not Audio.settings_open()


func _load_from_account() -> void:
	var reply := await _request(HTTPClient.METHOD_GET)
	if not _read_copy(reply, 200):
		_fail(reply)
		return
	if _on and _can_apply():
		await _sync()


## Takes the account's copy from a reply. False when it holds none.
func _read_copy(reply: Dictionary, code: int) -> bool:
	if reply.code != code or not reply.data is Dictionary or not reply.data.has("rev"):
		return false
	var data = reply.data.get("data")
	_doc = data if data is Dictionary else {}
	_rev = int(reply.data.rev)
	return true


func _fail(reply: Dictionary) -> void:
	_retry = clampf(_retry * 2.0, SAVE_GAP, RETRY_MAX)
	if _rev < 0 or _now() >= _next_load:
		_next_load = _now() + _retry
	_next_save = _now() + _retry
	_set_status(Status.TOO_LARGE if reply.code == 413 else Status.WAITING)


## Merges the account's copy just loaded with the files, both ways.
func _sync() -> void:
	var me := AccountSession.account_id()
	var local := collect()
	var merged: Dictionary
	if _account == me:
		merged = merge(_base, local, _doc, _builds_read())
	elif _doc.is_empty():
		merged = local
	else:
		_back_up()
		merged = link(local, _doc, _account == "")
	if apply(merged, local):
		applied.emit()
	_account = me
	_seen = _stamps()
	_retry = 0.0
	_next_load = _now() + RELOAD_SECONDS
	_remember()
	await _save(merged)


func _save_changes() -> void:
	var stamps := _stamps()
	if stamps == _seen:
		return
	# File times have whole seconds: wait until a file can't change again
	# within the second it shows.
	var clock := int(Time.get_unix_time_from_system())
	for t in stamps.values():
		if absi(clock - t) < 2:
			return
	_seen = stamps
	if not await _save(merge(_base, collect(), _doc, _builds_read())):
		_seen = {}


## Saves `merged` as the account's copy when it differs from it.
func _save(merged: Dictionary) -> bool:
	if same(merged, _doc):
		_set_status(Status.SAVED)
		return true
	_next_save = _now() + SAVE_GAP
	var reply := await _request(HTTPClient.METHOD_PUT, JSON.stringify({"rev": _rev, "data": merged}))
	if reply.code == 200 and reply.data is Dictionary:
		_rev = int(reply.data.get("rev", _rev + 1))
		_doc = merged
		_retry = 0.0
		_remember()
		_set_status(Status.SAVED)
		return true
	if reply.code == 409:
		# Another computer saved first: merge with its copy, on the menu.
		_next_load = 0.0
		_rev = -1
		return false
	_fail(reply)
	return false


## Notes what the account holds, so later changes here can be told apart.
func _remember() -> void:
	_base = {}
	for k in _doc:
		if known(k):
			_base[k] = _doc[k]
	_save_state()


func _save_state() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("sync", "account", _account)
	cfg.set_value("sync", "on", _on)
	cfg.set_value("sync", "base", _base)
	cfg.save(STATE_PATH)


func _request(method: HTTPClient.Method, body := "") -> Dictionary:
	return await AccountSession.request(self, method, "/v1/me/settings?channel=" + BuildChannel.id(), body, 1 << 20)


# ------------------------------------------------------------- merging

## An entry as stored: plain JSON that keeps ints, floats and the rest apart.
static func pack(value: Variant) -> Variant:
	return JSON.from_native(value)


static func unpack(value: Variant) -> Variant:
	return JSON.to_native(value)


static func same(a: Variant, b: Variant) -> bool:
	return JSON.stringify(a, "", true) == JSON.stringify(b, "", true)


## True for an entry this build keeps. Others (from a newer build) are left
## alone on the account.
static func known(key: String) -> bool:
	if key in ["keybinds", "reactor"]:
		return true
	var parts := key.split("/")
	if parts.size() == 2:
		return parts[0] == "builds" and parts[1].is_valid_filename() or parts[0] == "draft" and parts[1] in DRAFT_KEYS
	if parts.size() != 3 or not FILES.has(parts[0]) or not FILES[parts[0]][1].has(parts[1]):
		return false
	var keys: Array = FILES[parts[0]][1][parts[1]]
	return parts[2].is_valid_ascii_identifier() if keys.is_empty() else parts[2] in keys


## The account's copy with this computer's changes since `base` on top. Only a
## build can be removed; any other entry missing here just isn't set yet.
## No build counts as removed when `builds_read` is false (no readable file).
static func merge(base: Dictionary, local: Dictionary, cloud: Dictionary, builds_read := true) -> Dictionary:
	var out := cloud.duplicate()
	for k in local:
		if not base.has(k) or not same(local[k], base[k]):
			out[k] = local[k]
	for k in base:
		if builds_read and k.begins_with("builds/") and not local.has(k):
			out.erase(k)
	return out


## The first sync of an account on this computer. The account's entries win.
## When the files belong to no other account (`mine`), their builds, Reactor
## pages and draft plans are added to the account's.
static func link(local: Dictionary, cloud: Dictionary, mine: bool) -> Dictionary:
	var out := cloud.duplicate()
	for k in local:
		var own: bool = k == "reactor" or k.begins_with("builds/") or k.begins_with("draft/")
		if not mine:
			if k == "reactor" and not cloud.has(k):
				out[k] = pack({"pages": [], "slots": {}})
			elif not own and not cloud.has(k):
				out[k] = local[k]
			continue
		if not cloud.has(k):
			out[k] = local[k]
		elif own:
			out[k] = pack(_join(k, unpack(cloud[k]), unpack(local[k])))
	if not mine:
		for k in ["draft/lists", "draft/plans"]:
			if local.has(k) and not cloud.has(k):
				out[k] = pack([])
	return out


static func _join(key: String, theirs: Variant, ours: Variant) -> Variant:
	if key == "reactor":
		if not (theirs is Dictionary and ours is Dictionary):
			return theirs
		var pages: Array = theirs.get("pages", []).duplicate()
		var slots: Dictionary = theirs.get("slots", {}).duplicate()
		var moved := {}
		var mine: Array = ours.get("pages", [])
		for i in mine.size():
			var at := pages.find(mine[i])
			if at < 0 and pages.size() < PlayerProfile.REACTOR_SLOTS:
				at = pages.size()
				pages.append(mine[i])
			moved[i] = at
		for id in ours.get("slots", {}):
			if not slots.has(id):
				slots[id] = moved.get(ours.slots[id], -1)
		return {"pages": pages, "slots": slots}
	if not (theirs is Array and ours is Array):
		return theirs
	var out: Array = theirs.duplicate()
	# Tier lists and plans are found by name; two builds may share one.
	var by_name := key.begins_with("draft/")
	for entry in ours:
		if entry is Dictionary and not theirs.any(func(e): return e.get("name") == entry.get("name") if by_name and e is Dictionary else e == entry):
			out.append(entry)
	return out


# --------------------------------------------------------------- files

static func _paths() -> Array:
	return FILES.values().map(func(f): return f[0]) + [DRAFT_PATH, BUILDS_PATH, KEYBINDS_PATH]


static func _builds_read() -> bool:
	return ConfigFile.new().load(BUILDS_PATH) == OK


static func _stamps() -> Dictionary:
	var out := {}
	for path in _paths():
		out[path] = int(FileAccess.get_modified_time(path)) if FileAccess.file_exists(path) else 0
	return out


static func _section(cfg: ConfigFile, section: String) -> Dictionary:
	var out := {}
	if cfg.has_section(section):
		for k in cfg.get_section_keys(section):
			out[k] = cfg.get_value(section, k)
	return out


## Every entry in this computer's files: "<file>/<section>/<key>" for plain
## settings, "keybinds", "reactor" (pages with each Voyager's page),
## "builds/<Voyager>" and "draft/<lists, plans or ai_list>".
static func collect() -> Dictionary:
	var out := {}
	for id in FILES:
		var cfg := ConfigFile.new()
		if cfg.load(FILES[id][0]) != OK:
			continue
		for section in FILES[id][1]:
			var values := _section(cfg, section)
			for k in values:
				var key := "%s/%s/%s" % [id, section, k]
				if known(key):
					out[key] = pack(values[k])
	var keys := ConfigFile.new()
	if keys.load(KEYBINDS_PATH) == OK:
		out["keybinds"] = pack(_section(keys, "bindings"))
	var profile := ConfigFile.new()
	if profile.load(PROFILE_PATH) == OK and (profile.has_section("reactor") or profile.has_section("reactor_slots")):
		out["reactor"] = pack({"pages": profile.get_value("reactor", "pages", []), "slots": _section(profile, "reactor_slots")})
	var builds := ConfigFile.new()
	if builds.load(BUILDS_PATH) == OK:
		var lists := _section(builds, SavedBuilds.SECTION)
		for id in lists:
			out["builds/" + id] = pack(lists[id])
	if FileAccess.file_exists(DRAFT_PATH):
		var draft = JSON.parse_string(FileAccess.get_file_as_string(DRAFT_PATH))
		if draft is Dictionary:
			for k in DRAFT_KEYS:
				if draft.has(k):
					out["draft/" + k] = pack(draft[k])
	return out


## Writes the entries of `merged` that differ from `local` to the files and
## has the game read them again. False when nothing differs.
static func apply(merged: Dictionary, local: Dictionary) -> bool:
	var changed := {}
	for k in merged:
		if known(k) and not (local.has(k) and same(merged[k], local[k])):
			var value = unpack(merged[k])
			if value != null:
				changed[k] = value
	var removed := local.keys().filter(func(k): return k.begins_with("builds/") and not merged.has(k))
	if changed.is_empty() and removed.is_empty():
		return false
	var cfgs := {}
	var open := func(path: String) -> ConfigFile:
		if not cfgs.has(path):
			cfgs[path] = ConfigFile.new()
			cfgs[path].load(path)
		return cfgs[path]
	var replace := func(cfg: ConfigFile, section: String, values: Dictionary) -> void:
		if cfg.has_section(section):
			cfg.erase_section(section)
		for k in values:
			cfg.set_value(section, k, values[k])
	var draft := {}
	for k in changed:
		var value = changed[k]
		var parts: PackedStringArray = k.split("/")
		if k == "keybinds":
			if value is Dictionary:
				var cfg: ConfigFile = open.call(KEYBINDS_PATH)
				cfg.set_value("meta", "version", 1)
				replace.call(cfg, "bindings", value)
		elif k == "reactor":
			if value is Dictionary and value.get("pages") is Array and value.get("slots") is Dictionary:
				var cfg: ConfigFile = open.call(PROFILE_PATH)
				cfg.set_value("reactor", "pages", value.pages)
				replace.call(cfg, "reactor_slots", value.slots)
		elif parts[0] == "builds":
			if value is Array:
				open.call(BUILDS_PATH).set_value(SavedBuilds.SECTION, parts[1], value)
		elif parts[0] == "draft":
			draft[parts[1]] = value
		elif value is bool or value is int or value is float or value is String:
			open.call(FILES[parts[0]][0]).set_value(parts[1], parts[2], value)
	for k in removed:
		open.call(BUILDS_PATH).set_value(SavedBuilds.SECTION, k.trim_prefix("builds/"), null)
	for path in cfgs:
		cfgs[path].save(path)
	if not draft.is_empty():
		var old = JSON.parse_string(FileAccess.get_file_as_string(DRAFT_PATH)) if FileAccess.file_exists(DRAFT_PATH) else null
		var whole: Dictionary = old if old is Dictionary else {"version": 1}
		whole.merge(draft, true)
		var f := FileAccess.open(DRAFT_PATH, FileAccess.WRITE)
		if f != null:
			f.store_string(JSON.stringify(whole, "\t"))
			f.close()
	# The profile, HUD, bot and draft files are read when they are needed.
	if cfgs.has(FILES.audio[0]):
		Audio.load_settings()
	if cfgs.has(FILES.cursor[0]):
		GameCursor.reload()
	if cfgs.has(FILES.display[0]):
		Display.load_settings()
	if cfgs.has(KEYBINDS_PATH):
		Keybinds.reset_all(false)
		Keybinds.load_saved()
	if cfgs.has(BUILDS_PATH):
		SavedBuilds.reload_builds()
	return true


## Copies this computer's files aside before an account's copy first replaces
## them.
static func _back_up() -> void:
	DirAccess.make_dir_recursive_absolute(BACKUP_DIR)
	for path in _paths():
		if FileAccess.file_exists(path):
			DirAccess.copy_absolute(path, BACKUP_DIR.path_join(path.get_file()))
