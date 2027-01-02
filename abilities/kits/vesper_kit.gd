class_name VesperKit
extends VoyagerKit
## Vesper: Hair Trigger lies her down behind the cannon. Down there she can't
## walk, but sees and reaches farther, attacks faster, and every attack flies on
## through everyone in its line.

enum { STANDING, GOING_DOWN, PRONE, GETTING_UP }

## Bots lie down with no enemy Voyager nearer than this, and get up when one is.
const BOT_CLEAR := 6.0
const BOT_CROWDED := 5.0

var state := STANDING
## Seconds left of going down, lying or getting up.
var _left := 0.0
## A move order came in. An attack move with someone to shoot isn't one.
var _told_to_move := false
var _damage := 0.0
## Attacks on their way along their line: from, way, gone, reach, damage, main
## (the target the real shot deals with) and hit.
var _lines := []
## The pose this screen last played (present).
var _drawn := STANDING


func cast(a: AbilityData, _point: Vector3, _dir: Vector3) -> void:
	state = GOING_DOWN
	_left = a.num("settle")
	_told_to_move = false
	c.cancel_attack()
	c.move_target = null
	c.attack_move_dest = null
	open_recast("E", _left + a.duration)
	moment("down", "E", c, Vector3.INF, {"dur": _left + a.duration})


func recast(_a: AbilityData, _point: Vector3) -> bool:
	if state != GOING_DOWN and state != PRONE:
		return false
	stand_up()
	return true


func stand_up() -> void:
	if state != GOING_DOWN and state != PRONE:
		return
	state = GETTING_UP
	_left = num("E", "settle")
	c.cancel_attack()
	close_recast("E")
	moment("up", "E", c)


func move_ordered(_to: Vector3) -> void:
	_told_to_move = true


func controlled(what: String) -> void:
	if what != "root" and what != "taunt":
		stand_up()


func died(_killer) -> void:
	state = STANDING
	_lines.clear()
	close_recast("E")
	moment("gone", "E", c)


func planted() -> bool:
	return state != STANDING


func can_attack(_t) -> bool:
	return state == STANDING or state == PRONE


func reach_bonus() -> float:
	return num("E", "reach") if state == PRONE else 0.0


func sight_bonus() -> float:
	return num("E", "sight") if state == PRONE else 0.0


func attack_rate(rate: float) -> float:
	return rate * (1.0 + c.abilities["E"].attack_speed_pct) if state == PRONE else rate


func tick(delta: float) -> void:
	for l in _lines.duplicate():
		_fly(l, delta)
	if state == STANDING:
		return
	if _told_to_move:
		_told_to_move = false
		if c.attack_move_dest == null or not Game.enemies_of(c.team).any(func(u): return _can_shoot(u) and c.in_attack_range(u)):
			stand_up()
	if state != GETTING_UP and c.in_stasis():
		stand_up()
	_left -= delta
	if _left > 0.0:
		return
	match state:
		GOING_DOWN:
			state = PRONE
			_left = c.abilities["E"].duration
		PRONE:
			stand_up()
		GETTING_UP:
			state = STANDING
			_vent()


## Emergency Vent. A stun that got her up ends here too.
func _vent() -> void:
	var speed := num("E", "vent_speed")
	if speed <= 0.0:
		return
	c.cleanse(0.0)
	c.apply_haste(speed, 0.0, num("E", "vent_time"))
	moment("vent", "E", c)


# --------------------------------------------------------- through the line

func attack_damage(_t, dmg: float) -> float:
	_damage = dmg
	return dmg


func attack_released(t) -> void:
	if state != PRONE or KitZone.attack_lost(c, t):
		return
	var from := Vector3(c.global_position.x, 0.0, c.global_position.z)
	var way := from.direction_to(Vector3(t.global_position.x, 0.0, t.global_position.z))
	if way == Vector3.ZERO:
		return
	var far: float = c.attack_range + c.attack_reach_bonus() + c.radius
	_lines.append({"from": from, "way": way, "gone": 0.0, "far": far, "damage": _damage, "main": t, "hit": []})
	var end := from + way * far
	moment("through", "E", null, from, {"px": end.x, "pz": end.z, "dur": far / c.projectile_speed})


func _fly(l: Dictionary, delta: float) -> void:
	var before: Vector3 = l.from + l.way * l.gone
	l.gone = minf(l.gone + c.projectile_speed * delta, l.far)
	var after: Vector3 = l.from + l.way * l.gone
	var up := Vector3(0, c.projectile_origin_height, 0)
	if Construct.blocks(c.team, before + up, after + up, false, true) or KitZone.shot_stopped(c.team, before + up, after + up, l.damage, false, true):
		_lines.erase(l)
		return
	for u in Game.enemies_of(c.team):
		if u == l.main or u in l.hit or u.is_structure or u.is_ward or not _can_shoot(u):
			continue
		var at := Vector3(u.global_position.x, 0.0, u.global_position.z)
		if at.distance_to(Geometry3D.get_closest_point_to_segment(at, before, after)) > num("E", "line_width") * 0.5 + u.radius:
			continue
		l.hit.append(u)
		# A round that has already gone through someone: damage, with none of
		# what rides on an attack.
		var was = Unit.pending_source
		Unit.pending_source = "double_shot"
		u.take_damage(l.damage, c, c.attack_damage_type)
		Unit.pending_source = was
	if l.gone >= l.far:
		_lines.erase(l)


static func _can_shoot(u) -> bool:
	return is_instance_valid(u) and u.alive and u.targetable


# ------------------------------------------------------------ online, looks

func public_state(_team: int, _id_of: Callable) -> Dictionary:
	return {"s": state} if state != STANDING else {}


func apply_public(row: Dictionary, _unit_of: Callable) -> void:
	state = int(row.get("s", STANDING))


func held_pose() -> String:
	return "prone" if state in [GOING_DOWN, PRONE] else ""


## Until she has a lie-down of her own she kneels behind the cannon, and the
## pop out of the kneel plays when she gets up.
func present(_delta: float) -> void:
	if state == _drawn:
		return
	_drawn = state
	if c.model == null or not c.alive:
		return
	if state == GOING_DOWN and c.model.cast_key == "E":
		c.model.cast_pulse = 0.0
	elif state == GETTING_UP:
		c.model.cast_key = "E"
		c.model.on_cast("kit")


# -------------------------------------------------------------------- bots

func bot_hurry() -> bool:
	return state == PRONE


func _crowded(ai, by: float) -> bool:
	return ai._visible_enemies().any(func(e): return e.counts_as_voyager() and Game.flat_dist(e.global_position, c.global_position) <= by)


## Who to shoot from down there: the weakest Voyager in reach, else a tower or a
## wave worth the time. Asked while standing too, for the longer reach.
func _bot_target(ai):
	var extra := 0.0 if state == PRONE else num("E", "reach")
	var best = null
	var tower = null
	var wave := []
	for u in Game.enemies_of(c.team):
		if not _can_shoot(u) or u.is_ward \
				or Game.flat_dist(u.global_position, c.global_position) > c.attack_range + c.attack_reach_bonus() + extra + c.radius + u.radius:
			continue
		if u.counts_as_voyager():
			if u in ai._visible_enemies() and (best == null or u.hp < best.hp):
				best = u
		elif u.is_structure:
			tower = u
		else:
			wave.append(u)
	if best != null:
		return best
	if tower != null:
		return tower
	return wave[0] if wave.size() >= (1 if state == PRONE else 4) else null


func bot_urgent(ai) -> bool:
	if state == GOING_DOWN or state == GETTING_UP:
		return true
	if state != PRONE:
		return _bot_lie_down(ai)
	var t = _bot_target(ai)
	if t == null or _crowded(ai, BOT_CROWDED) or ai._needs_retreat(c.hp / maxf(c.max_hp, 1.0)):
		return c.cast("E", c.global_position)
	if t.counts_as_voyager():
		for key in ["R", "Q"]:
			var a: AbilityData = c.abilities[key]
			if c.can_cast(key) and (key == "Q" or t.hp < t.max_hp * 0.45):
				var lead: float = Game.flat_dist(t.global_position, c.global_position) / maxf(a.speed, 1.0)
				if c.cast(key, t.global_position + t.velocity * lead):
					return true
	if c.attack_target != t and not c.is_winding_up():
		c.order_attack(t)
	return true


func _bot_lie_down(ai) -> bool:
	if not c.can_cast("E") or _crowded(ai, BOT_CLEAR) or ai._needs_retreat(c.hp / maxf(c.max_hp, 1.0)) \
			or ai._in_enemy_tower_range(c.global_position, 0.0) or _bot_target(ai) == null:
		return false
	return c.cast("E", c.global_position)
