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
## sync wins over the account's; every other entry follows the account. Builds,
## Reactor pages, tier lists and plans changed on both sides are joined. The
## first time an account is used on a computer, the account's entries win and
## the computer's own builds, pages and draft plans are added to them; the old
## files are copied to a new folder in BACKUP_DIR first.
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
const BACKUPS_KEPT := 10
## Screens that hold their own copy of saved builds, pages, plans or keys join
## this group: the files are never replaced under them.
const EDITORS := "settings_editor"
const MENU_SCENE := "res://menu.tscn"
const DRAFT_PATH := "user://draft_tool.json"
const BUILDS_PATH := "user://item_builds.cfg"
const KEYBINDS_PATH := "user://keybinds.cfg"
const FIRST_MATCH := "profile/profile/first_match"
const PROFILE_PATH := "user://profile.cfg"

## Entries copied as they are: name -> [file, {section: [keys]}]. No keys
## means every key of that section.
const FILES := {
	"audio": ["user://audio_settings.cfg", {"volume": []}],
	"cursor": ["user://cursor_settings.cfg", {"cursor": []}],
	"display": ["user://display_settings.cfg", {"combat_text": [], "camera": [], "controls": [], "minimap": [], "team_colors": [], "help": [], "social": []}],
	"hud": ["user://hud.cfg", {"controls": ["expanded"]}],
	"profile": [PROFILE_PATH, {"profile": ["tutorial_done", "tutorial_delta_done", "tutorial_last_voyager", "first_match", "first_match_picked", "first_match_voyager"]}],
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

enum Status { OFF, SIGNED_OUT, WORKING, SAVED, WAITING, TOO_LARGE, LOCAL_ERROR }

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
	if not _save_state():
		_local_error()
		return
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
		Status.LOCAL_ERROR:
			return "Couldn't save settings on this computer. Check the folder permissions and free space. Sync will retry."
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
	return scene != null and scene.scene_file_path in [MENU_SCENE, SpectatorApp.HOME_SCENE] and not Audio.settings_open() \
			and get_tree().get_node_count_in_group(EDITORS) == 0


func _load_from_account() -> void:
	var reply := await _request(HTTPClient.METHOD_GET)
	if reply.code != 200 or not reply.data is Dictionary or not reply.data.has("rev"):
		_fail(reply)
		return
	# A screen or match opened meanwhile: drop this copy and load again later.
	# _doc, _rev and _base must always describe a copy the files were merged with.
	if not _on or not _can_apply():
		return
	var data = reply.data.get("data")
	_doc = data if data is Dictionary else {}
	_rev = int(reply.data.rev)
	await _sync()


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
	else:
		merged = link(local, _doc, _account == "")
	if (_account != me or _loses_page(local, merged)) and not _back_up():
		_local_error()
		return
	var result := apply(merged, local)
	if result == Apply.FAILED or not _remember(me):
		_local_error()
		return
	if result == Apply.CHANGED:
		applied.emit()
	# A file from this very second may still change within it: look again.
	_seen = _stamps()
	var clock := int(Time.get_unix_time_from_system())
	for path in _seen:
		if absi(clock - _seen[path]) < 2:
			_seen[path] = -1
	_retry = 0.0
	_next_load = _now() + RELOAD_SECONDS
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
		if not _remember(_account):
			_local_error()
			return false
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
func _remember(owner: String) -> bool:
	var base := {}
	for k in _doc:
		if known(k):
			base[k] = _doc[k]
	if not _save_state(owner, base):
		return false
	_account = owner
	_base = base
	return true


func _local_error() -> void:
	# Never treat an unwritten cloud value as a new edit on this computer.
	_rev = -1
	_next_load = _now() + SAVE_GAP
	_set_status(Status.LOCAL_ERROR)


func _save_state(owner := _account, base := _base) -> bool:
	var cfg := ConfigFile.new()
	cfg.set_value("sync", "account", owner)
	cfg.set_value("sync", "on", _on)
	cfg.set_value("sync", "base", base)
	return _write_config(cfg, STATE_PATH) == OK


func _write_config(cfg: ConfigFile, path: String) -> Error:
	return cfg.save(path)


func _request(method: HTTPClient.Method, body := "") -> Dictionary:
	return await AccountSession.request(self, method, "/v1/me/settings?channel=" + BuildChannel.id(), body, 1 << 20)


# ------------------------------------------------------------- merging

## An entry as stored: plain JSON that keeps ints, floats and the rest apart.
## Dictionary keys are sorted, since the settings files don't keep their order.
static func pack(value: Variant) -> Variant:
	return JSON.from_native(_sorted(value))


static func _sorted(value: Variant) -> Variant:
	if value is Array:
		return value.map(_sorted)
	if not value is Dictionary:
		return value
	var keys: Array = value.keys()
	keys.sort_custom(func(a, b): return str(a) < str(b))
	var out := {}
	for k in keys:
		out[k] = _sorted(value[k])
	return out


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


## Entries that hold a list the player adds to. When both sides changed one,
## the lists are joined, never replaced.
static func _is_list(key: String) -> bool:
	return key == "reactor" or key.begins_with("builds/") or key in ["draft/lists", "draft/plans"]


## The account's copy with this computer's changes since `base` on top. Only a
## Voyager's builds can be removed; any other entry missing here just isn't set
## yet. No builds count as removed when `builds_read` is false (no readable file).
static func merge(base: Dictionary, local: Dictionary, cloud: Dictionary, builds_read := true) -> Dictionary:
	var out := cloud.duplicate()
	var keys := local.keys()
	if builds_read:
		keys.append_array(base.keys().filter(func(k): return k.begins_with("builds/") and not local.has(k)))
	for k in keys:
		var was = base.get(k)
		var here = local.get(k)
		if same(here, was):
			continue
		if _is_list(k) and not same(cloud.get(k), was):
			here = _join(k, was, here, cloud.get(k))
		if here == null:
			out.erase(k)
		else:
			out[k] = here
	# The first matches plan moved on both here and on another computer: the
	# further one counts, unless Settings just started it again here.
	var there = cloud.get(FIRST_MATCH)
	var plan = local.get(FIRST_MATCH)
	var by_hand := FIRST_MATCH + "_picked"
	if there != null and plan != null and not same(there, base.get(FIRST_MATCH)) \
			and same(local.get(by_hand), base.get(by_hand)) and int(unpack(there)) > int(unpack(plan)):
		for k in [FIRST_MATCH, by_hand, FIRST_MATCH + "_voyager"]:
			if cloud.has(k):
				out[k] = cloud[k]
	return out


## The first sync of an account on this computer. The account's entries win.
## When the files belong to no other account (`mine`), their builds, Reactor
## pages, tier lists and draft plans are added to the account's; another
## account's are left out.
static func link(local: Dictionary, cloud: Dictionary, mine: bool) -> Dictionary:
	var out := cloud.duplicate()
	for k in local:
		if not _is_list(k):
			if not cloud.has(k):
				if not mine and k.begins_with("profile/profile/tutorial_"):
					out[k] = pack("" if k.ends_with("last_voyager") else false)
				elif not mine and k.begins_with(FIRST_MATCH):
					# An account that already holds settings has played before.
					out[k] = pack({FIRST_MATCH: 1 if cloud.is_empty() else FirstMatches.DONE, FIRST_MATCH + "_picked": false}.get(k, ""))
				else:
					out[k] = local[k]
		elif mine:
			out[k] = _join(k, null, local[k], cloud.get(k)) if cloud.has(k) else local[k]
		elif not cloud.has(k) and not k.begins_with("builds/"):
			out[k] = pack({"pages": [], "slots": {}} if k == "reactor" else [])
	return out


## Joins one list entry changed on both sides since `was` (all three packed,
## or null). Returns it packed, or null when no builds are left.
static func _join(key: String, was: Variant, here: Variant, there: Variant) -> Variant:
	var old = unpack(was) if was != null else null
	var ours = unpack(here) if here != null else null
	var theirs = unpack(there) if there != null else null
	if key == "reactor":
		return pack(_join_pages(_reactor(old), _reactor(ours), _reactor(theirs)))
	var list := _join_lists(_list(old), _list(ours), _list(theirs), key.begins_with("draft/"))
	return null if list.is_empty() and key.begins_with("builds/") else pack(list)


static func _list(value: Variant) -> Array:
	return value if value is Array else []


static func _reactor(value: Variant) -> Dictionary:
	var v: Dictionary = value if value is Dictionary else {}
	var slots = v.get("slots")
	return {"pages": _list(v.get("pages")), "slots": slots if slots is Dictionary else {}}


## `theirs` without what this side removed, plus what this side added. An
## entry edited on both sides is kept in both versions. Tier lists and plans
## are found by name (`unique_names`), so a second one gets a number.
static func _join_lists(old: Array, ours: Array, theirs: Array, unique_names: bool) -> Array:
	var out := theirs.filter(func(e): return ours.has(e) or not old.has(e))
	for e in ours:
		if old.has(e) or out.has(e):
			continue
		if unique_names and e is Dictionary:
			var names := out.map(func(o): return o.get("name") if o is Dictionary else null)
			var first = e.get("name")
			var n := 2
			while names.has(e.get("name")):
				e = e.duplicate()
				e["name"] = "%s %d" % [first, n]
				n += 1
		out.append(e)
	return out


## Joins Reactor pages, and keeps each Voyager on the page it had: this
## side's choice when it changed here, else the account's.
static func _join_pages(old: Dictionary, ours: Dictionary, theirs: Dictionary) -> Dictionary:
	var pages := _join_lists(old.pages, ours.pages, theirs.pages, false).slice(0, PlayerProfile.REACTOR_SLOTS)
	var slots := {}
	for id in theirs.slots.keys() + ours.slots.keys():
		var mine = _page_of(ours, id)
		var from: Dictionary = theirs if mine == _page_of(old, id) and theirs.slots.has(id) else ours
		var page = _page_of(from, id)
		var at := pages.find(page)
		if at < 0 and page is Dictionary:
			# Edited on the other side: follow the page with the same name.
			at = pages.find_custom(func(p): return p is Dictionary and p.get("name") == page.get("name"))
		slots[id] = at
	return {"pages": pages, "slots": slots}


## True when joining left no room for a Reactor page made on this computer.
func _loses_page(local: Dictionary, merged: Dictionary) -> bool:
	var pages := func(entries: Dictionary) -> Array:
		return _reactor(unpack(entries.reactor) if entries.has("reactor") else null).pages
	var kept: Array = pages.call(merged) + pages.call(_base)
	return pages.call(local).any(func(p): return not kept.has(p))


static func _page_of(reactor: Dictionary, id: String) -> Variant:
	var slot = reactor.slots.get(id, -1)
	return reactor.pages[slot] if slot is int and slot >= 0 and slot < reactor.pages.size() else null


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


enum Apply { UNCHANGED, CHANGED, FAILED }


## Writes the entries of `merged` that differ from `local` to the files and
## has the game read them again.
func apply(merged: Dictionary, local: Dictionary) -> Apply:
	var changed := {}
	for k in merged:
		if known(k) and not (local.has(k) and same(merged[k], local[k])):
			var value = unpack(merged[k])
			if value != null:
				changed[k] = value
	var removed := local.keys().filter(func(k): return k.begins_with("builds/") and not merged.has(k))
	if changed.is_empty() and removed.is_empty():
		return Apply.UNCHANGED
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
		if _write_config(cfgs[path], path) != OK:
			return Apply.FAILED
		# A later write can fail. The retry skips files already up to date.
		_reload_file(path)
	if not draft.is_empty():
		var old = JSON.parse_string(FileAccess.get_file_as_string(DRAFT_PATH)) if FileAccess.file_exists(DRAFT_PATH) else null
		var whole: Dictionary = old if old is Dictionary else {"version": 1}
		whole.merge(draft, true)
		var f := FileAccess.open(DRAFT_PATH, FileAccess.WRITE)
		if f == null:
			return Apply.FAILED
		f.store_string(JSON.stringify(whole, "\t"))
		f.close()
	var written := collect()
	for k in changed:
		if not same(written.get(k), merged[k]):
			return Apply.FAILED
	for k in removed:
		if written.has(k):
			return Apply.FAILED
	return Apply.CHANGED


## The profile, HUD, bot and draft files are read when they are needed.
func _reload_file(path: String) -> void:
	if path == FILES.audio[0]:
		Audio.load_settings()
	elif path == FILES.cursor[0]:
		GameCursor.reload()
	elif path == FILES.display[0]:
		Display.load_settings()
	elif path == KEYBINDS_PATH:
		Keybinds.reset_all(false)
		Keybinds.load_saved()
	elif path == BUILDS_PATH:
		SavedBuilds.reload_builds()


## Copies this computer's files to a new folder before an account's copy first
## replaces them, and drops the oldest folders past BACKUPS_KEPT.
static func _back_up() -> bool:
	var files := _paths().filter(func(path): return FileAccess.file_exists(path))
	if files.is_empty():
		return true
	var dir := BACKUP_DIR.path_join("%d" % int(Time.get_unix_time_from_system() * 1000.0))
	if DirAccess.make_dir_recursive_absolute(dir) != OK:
		return false
	for path in files:
		if DirAccess.copy_absolute(path, dir.path_join(path.get_file())) != OK:
			return false
	var kept := Array(DirAccess.get_directories_at(BACKUP_DIR))
	kept.sort()
	for old in kept.slice(0, maxi(kept.size() - BACKUPS_KEPT, 0)):
		for f in DirAccess.get_files_at(BACKUP_DIR.path_join(old)):
			DirAccess.remove_absolute(BACKUP_DIR.path_join(old).path_join(f))
		DirAccess.remove_absolute(BACKUP_DIR.path_join(old))
	return true
