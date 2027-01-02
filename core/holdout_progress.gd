class_name HoldoutProgress
extends RefCounted
## What this player has opened in Holdout, and the best they have held, saved
## on this computer (user://holdout.cfg). Beating HoldoutRules.unlock_wave on a
## map opens the next one, even if the match is lost later; holding every wave
## opens Hard on that map. Only maps open this way, never anything that makes a
## Voyager stronger.

const CONFIG_PATH := "user://holdout.cfg"

## Tests write somewhere else (use_file).
static var path := CONFIG_PATH
static var _cfg: ConfigFile = null


static func _file() -> ConfigFile:
	if _cfg == null:
		_cfg = ConfigFile.new()
		_cfg.load(path)
	return _cfg


## Tests: reads and writes `file` from here on.
static func use_file(file: String) -> void:
	path = file
	_cfg = null


static func is_open(map_id: String) -> bool:
	var maps := HoldoutRules.get_rules().maps
	return (not maps.is_empty() and maps[0].id == map_id) or bool(_file().get_value("open", map_id, false))


static func hard_open(map_id: String) -> bool:
	return bool(_file().get_value("hard", map_id, false))


## The most waves cleared on `map_id`.
static func best(map_id: String, hard: bool) -> int:
	return int(_file().get_value("best_hard" if hard else "best", map_id, 0))


## Wave `wave` was cleared on `map_id`. Returns what that opened: "map" (the
## HoldoutMapData that opened) and "hard" (true when Hard did), or nothing.
static func held(map_id: String, hard: bool, wave: int) -> Dictionary:
	var rules := HoldoutRules.get_rules()
	var cfg := _file()
	var opened := {}
	if wave > best(map_id, hard):
		cfg.set_value("best_hard" if hard else "best", map_id, wave)
	if wave >= rules.unlock_wave:
		var at := rules.maps.find(rules.map_named(map_id))
		if at >= 0 and at + 1 < rules.maps.size() and not is_open(rules.maps[at + 1].id):
			cfg.set_value("open", rules.maps[at + 1].id, true)
			opened["map"] = rules.maps[at + 1]
	if wave >= rules.wave_count() and not hard_open(map_id):
		cfg.set_value("hard", map_id, true)
		opened["hard"] = true
	cfg.save(path)
	return opened


## DEV builds: every map and Hard, to try them without playing up to them.
static func open_all() -> void:
	for m in HoldoutRules.get_rules().maps:
		_file().set_value("open", m.id, true)
		_file().set_value("hard", m.id, true)
	_file().save(path)
