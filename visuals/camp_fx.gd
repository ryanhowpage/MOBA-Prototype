class_name CampFx
extends Node
## Effects for the Relay Prime jungle camps (Overclock Sentinel, Raider pack,
## Scrap scouts): a monster's attack, hit, spawn and aggro, the Sentinel's
## Overclock pulse, a Scrap scout's scatter dash and the Overclock buff
## landing on a Voyager. Presentation only; the looks live in
## visuals/npc_fx.gd and the sounds in core/audio.gd (play_monster).
##
## FxDirector.play hands every event to on_event(), offline (Game.fx) and
## online (the server's effect events) alike. Online, monster hits aren't
## sent as events, so a CampFx node (added by FxDirector on clients) watches
## monster puppets' health instead and shows a hit when it drops.

## The Game.fx kinds drawn here besides monster "attack" and "hit".
const KINDS := ["monster_spawn", "monster_aggro", "sentinel_pulse", "scout_scatter", "overclock_granted"]
## Online: at most one hit effect per monster this often (seconds).
const HIT_GAP := 0.12

var _monsters: Array[Monster] = []
var _roster_dirty := true
var _hp := {}  # monster instance id -> last health seen
var _next_hit := {}  # monster instance id -> ticks msec when the next hit may show


## True for an event FxDirector should give us offline (it is not one of
## FxDirector.KINDS): our camp kinds, and monster attacks and hits.
static func wants(kind: String, unit) -> bool:
	return kind in KINDS or ((kind == "attack" or kind == "hit") and unit is Monster)


## Draws the effect for one FxDirector event dictionary, if it is ours.
static func on_event(ev: Dictionary) -> void:
	if not Game.presentation:
		return
	var kind: String = ev.get("e", "")
	if not (kind in KINDS or kind == "attack" or kind == "hit"):
		return
	var u = ev.get("unit")
	if u == null or not is_instance_valid(u) or not u.is_inside_tree():
		return
	var world = u.get_parent()
	var pos := Vector3(float(ev.get("x", u.global_position.x)), 0.0, float(ev.get("z", u.global_position.z)))
	var r: float = u.radius
	match kind:
		"attack":
			if u is Monster:
				NpcFx.attack(world, pos, NpcFx.model_of(u), forward(u), r)
		"hit":
			if u is Monster and not u.puppet:
				NpcFx.hit(world, u.global_position, DarkRelay.NEBULA, r, NpcFx.model_of(u))
		"monster_spawn":
			NpcFx.spawn(world, pos, NpcFx.model_of(u), r)
		"monster_aggro":
			NpcFx.aggro(world, pos, NpcFx.model_of(u), r)
		"sentinel_pulse":
			NpcFx.sentinel_pulse(world, pos, float(ev.get("r", 3.0)), float(ev.get("dl", 0.35)))
		"scout_scatter":
			NpcFx.scout_scatter(world, pos, r)
		"overclock_granted":
			NpcFx.overclock_burst(world, u.global_position, r)


## The flat direction `u` faces (Unit.face_point turns rotation.y toward +Z).
static func forward(u) -> Vector3:
	var ry: float = u.rotation.y
	return Vector3(sin(ry), 0.0, cos(ry))


func _ready() -> void:
	get_tree().node_added.connect(_membership_changed)
	get_tree().node_removed.connect(_membership_changed)


func _membership_changed(node: Node) -> void:
	if node is Monster:
		_roster_dirty = true


func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec()
	if _roster_dirty:
		# Rebuild after registration, preserving Game.units order for simultaneous hits.
		_roster_dirty = false
		_monsters.clear()
		var present := {}
		for unit in Game.units:
			if is_instance_valid(unit) and unit is Monster:
				_monsters.append(unit)
				present[unit.get_instance_id()] = true
		for id in _hp.keys():
			if not present.has(id):
				_hp.erase(id)
				_next_hit.erase(id)
	for u in _monsters:
		var key: int = u.get_instance_id()
		if not u.alive:
			_hp.erase(key)
			_next_hit.erase(key)
			continue
		var last = _hp.get(key)
		_hp[key] = u.hp
		if last == null or u.hp >= float(last) - 0.5:
			continue
		if not AbilityFx.viewer_sees(u) or now < int(_next_hit.get(key, 0)):
			continue
		_next_hit[key] = now + int(HIT_GAP * 1000.0)
		var id := NpcFx.model_of(u)
		if not u.is_inside_tree():
			continue
		NpcFx.hit(u.get_parent(), u.global_position, DarkRelay.NEBULA, u.radius, id)
		if Audio != null and Audio.monster_sound(u, "hit") != "":
			Audio.play_monster(u, "hit", u.global_position)
