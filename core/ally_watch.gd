class_name AllyWatch
extends Node
## Watches the followed Voyager's allies for the Settings > Camera extras
## (core/camera_rig.gd makes one as its child): which allies there are, in a
## steady order (ally 1-4 for the camera keys and portraits), which are in
## trouble, and the newest alert to jump the camera to.
##
## An ally is in trouble while alive, under DISTRESS_HEALTH of max health and
## hurt in the last DISTRESS_HURT_WINDOW seconds. Each time one falls into
## trouble that is an alert at the ally; each team ping shown to this player
## (Pings.shown) is an alert at the ping. Presentation only: reads units and
## pings, never changes game state, works the same on an online client.

const DISTRESS_HEALTH := 0.35
const DISTRESS_HURT_WINDOW := 2.0
## Alerts older than this are dropped (seconds).
const ALERT_LIFETIME := 12.0

## The Voyager whose allies are watched (the camera's follow), or null.
var champ = null

var _last_hp := {}  # instance id -> hp last frame
var _hurt_at := {}  # instance id -> clock when last hurt
var _in_trouble := {}  # instance id -> true while in trouble
## Newest alert: {"time", "unit" (or null), "pos"}, or {} for none.
var _alert := {}
var _clock := 0.0


func _ready() -> void:
	var pings := Pings.ensure()
	if pings != null and not pings.shown.is_connected(_on_ping_shown):
		pings.shown.connect(_on_ping_shown)


func _process(delta: float) -> void:
	_clock += delta
	for u in allies():
		var id: int = u.get_instance_id()
		var hp: float = u.hp
		if _last_hp.has(id) and hp < float(_last_hp[id]) - 0.01 and u.alive:
			_hurt_at[id] = _clock
		_last_hp[id] = hp
		var trouble := is_in_trouble(u)
		if trouble and not _in_trouble.get(id, false):
			_alert = {"time": _clock, "unit": u, "pos": u.global_position}
		_in_trouble[id] = trouble
	if not _alert.is_empty() and _clock - float(_alert.time) > ALERT_LIFETIME:
		_alert = {}


## The followed Voyager's living-or-dead allied Voyagers (never itself), in
## the order they joined the match.
func allies() -> Array:
	if champ == null or not is_instance_valid(champ):
		return []
	var out := []
	for u in Game.units:
		if is_instance_valid(u) and u != champ and u is Champion and u.team == champ.team:
			out.append(u)
	return out


## Ally number `i` (0-based), or null.
func ally(i: int):
	var a := allies()
	return a[i] if i >= 0 and i < a.size() else null


func is_in_trouble(u) -> bool:
	if u == null or not is_instance_valid(u) or not u.alive or u.max_hp <= 0.0:
		return false
	if u.hp / u.max_hp >= DISTRESS_HEALTH:
		return false
	var id: int = u.get_instance_id()
	return _hurt_at.has(id) and _clock - float(_hurt_at[id]) <= DISTRESS_HURT_WINDOW


## Allies in trouble right now.
func in_trouble() -> Array:
	return allies().filter(is_in_trouble)


## Where the newest alert is (a unit alert follows the ally while they live),
## or null when there is none.
func alert_point():
	if _alert.is_empty():
		return null
	var u = _alert.get("unit")
	if u != null and is_instance_valid(u) and u.alive:
		return u.global_position
	return _alert.pos


func _on_ping_shown(ping: Dictionary) -> void:
	if champ == null or not is_instance_valid(champ):
		return
	var pos = ping.get("pos")
	if pos is Vector3:
		_alert = {"time": _clock, "unit": null, "pos": pos}
