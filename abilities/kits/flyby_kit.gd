class_name FlybySwingKit
extends VoyagerKit
## Flyby's Delta-V: she swings around any Voyager in reach, friend or foe, and
## flies off the way she faces when she lets go. Her other abilities and her
## passive are in abilities/flyby_kit.gd (Champion.flyby). Numbers:
## data/flyby.tres.

## Farther than this from whoever she swings around (they blinked away), the
## swing breaks and she flies off.
const LOST := 8.0

## Whom she swings around, and the seconds left of it (0: she isn't swinging).
var around: Champion = null
var left := 0.0
var _w: AbilityData
var _age := 0.0
var _angle := 0.0
var _from_r := 0.0
var _passed := false
## Bots: the spot this swing should end toward.
var _goal := Vector3.INF
## Shown on screen.
var _was_swinging := false


func is_swinging() -> bool:
	return left > 0.0


func move_locked() -> bool:
	return is_swinging()


func held_pose() -> String:
	return "swing" if is_swinging() else ""


# ----------------------------------------------------------------- casting

static func can_hold(u) -> bool:
	return is_instance_valid(u) and u is Champion and u.alive and u.targetable and not u.in_stasis()


## The Voyager nearest `point` that she can reach and her team can see.
func pick(a: AbilityData, point: Vector3) -> Champion:
	var best: Champion = null
	var best_d := INF
	for u in Game.units:
		if u == c or not can_hold(u) or Game.flat_dist(c.global_position, u.global_position) > a.cast_range:
			continue
		if u.team != c.team and not Game.can_see(c.team, u):
			continue
		var d := Game.flat_dist(point, u.global_position)
		if d < best_d:
			best = u
			best_d = d
	return best


func why_not(a: AbilityData, point: Vector3) -> String:
	return "No Voyager in range" if a.key == "W" and pick(a, point) == null else ""


func cast(a: AbilityData, point: Vector3, _dir: Vector3) -> void:
	var u := pick(a, point)
	if u == null:
		return
	_w = a
	around = u
	left = a.num("swing")
	_age = 0.0
	_passed = false
	var off := c.global_position - u.global_position
	_from_r = Vector2(off.x, off.z).length()
	_angle = atan2(off.z, off.x) if _from_r > 0.05 else 0.0
	c.stop_motion()
	c.attack_target = null
	c.note_dash()
	if a.damage_cut_pct > 0.0:
		c.apply_damage_cut(a.damage_cut_pct, left)
	open_recast("W", left)
	moment("swing", "W", u, Vector3.INF, {"dur": left})


func recast(a: AbilityData, _point: Vector3) -> bool:
	if a.key != "W" or not is_swinging():
		return false
	_let_go()
	return true


# -------------------------------------------------------------- simulation

func tick(delta: float) -> void:
	if not is_swinging():
		return
	if not c.alive or c.is_rooted() or c.is_grounded():
		_stop()
		return
	if not can_hold(around) or Game.flat_dist(c.global_position, around.global_position) > LOST:
		_let_go()
		return
	_age += delta
	left = maxf(0.0, left - delta)
	var was := _angle
	_angle += TAU * _w.num("turns") / _w.num("swing") * delta
	var pulled := clampf(_age / _w.num("pull"), 0.0, 1.0)
	var r := lerpf(_from_r, c.radius + around.radius + _w.num("gap"), pulled)
	var out := Vector3(cos(_angle), 0.0, sin(_angle))
	var at: Vector3 = around.global_position + out * r
	c.global_position = HawserKit.clear_destination(c, at)
	if Game.flat_dist(c.global_position, at) > 0.05:
		_angle = was  # A wall stops her there; she doesn't cut through to the far side.
	c.face_point(c.global_position + Vector3(-out.z, 0.0, out.x))
	if pulled >= 1.0 and not _passed and around.team != c.team:
		_passed = true
		c.flyby.prime_assist(c, around)
	if left <= 0.0:
		_let_go()


## She lets go: off the way she faces, with the burn lit.
func _let_go() -> void:
	var a := _w
	_stop()
	var way := heading()
	c.apply_haste(a.move_speed_pct, a.attack_speed_pct, a.duration)
	if a.damage_cut_pct > 0.0:
		c.apply_damage_cut(a.damage_cut_pct, a.duration)
	c.start_dash(HawserKit.clear_destination(c, c.global_position + way * a.num("fling")), a.speed)
	moment("fling", "W", c, Vector3.INF, {"dur": a.duration, "px": way.x, "pz": way.z})


func heading() -> Vector3:
	return Vector3(sin(c.rotation.y), 0.0, cos(c.rotation.y))


## The swing ends where she is: no flight and no speed.
func _stop() -> void:
	left = 0.0
	around = null
	close_recast("W")


func controlled(_what: String) -> void:
	if is_swinging():
		_stop()


func died(_killer) -> void:
	_stop()


# -------------------------------------------------------------------- bots

## Lets go when she faces where she means to land, and swings around a friend
## to leave a losing fight.
func bot_urgent(ai) -> bool:
	if is_swinging():
		var way := _goal - c.global_position
		way.y = 0.0
		if _goal.is_finite() and _age >= _w.num("pull") and heading().dot(way.normalized()) > 0.92:
			c.cast("W", _goal)
		return true
	if c.hp > c.max_hp * 0.4 or not ai._enemy_valid() or not ai.enemy.is_champion or not c.can_cast("W"):
		return false
	var foe: Vector3 = ai.enemy.global_position
	var gap := Game.flat_dist(c.global_position, foe)
	if gap > 6.0:
		return false
	for u in _in_reach(true):
		if Game.flat_dist(u.global_position, foe) >= gap:
			return _swing(u, c.spawn_point)
	return false


## In a fight she means to take (`ai.enemy`): around that enemy to the one
## behind them, after one who runs, or around a friend to reach them.
func bot_swing(ai) -> bool:
	var foe = ai.enemy
	if not foe.is_champion or not c.can_cast("W") or c.mana < c.abilities.W.mana_cost + c.abilities.Q.mana_cost:
		return false
	if foe.hp >= foe.max_hp * 0.5 and ai._odds_at(foe.global_position, 10.0, foe.team) < 1.15:
		return false
	var here := c.global_position
	var at: Vector3 = foe.global_position
	var fling: float = c.abilities.W.num("fling")
	if Game.flat_dist(here, at) <= c.abilities.W.cast_range:
		for u in Game.visible_enemies_of(c.team):
			if u != foe and u.is_champion and u.alive and Game.flat_dist(u.global_position, at) <= fling + 2.0 \
					and Game.flat_dist(u.global_position, here) > Game.flat_dist(at, here) and not ai._in_enemy_tower_range(u.global_position, c.radius):
				return _swing(foe, u.global_position)
		var run: Vector3 = foe.velocity
		if not c.in_attack_range(foe) and run.length() > 1.0 and run.dot(at - here) > 0.0:
			return _swing(foe, at + run.normalized() * 6.0)
		return false
	for u in _in_reach(true):
		if Game.flat_dist(u.global_position, at) <= fling + 2.0:
			return _swing(u, at)
	return false


func _swing(u, to: Vector3) -> bool:
	if not c.cast("W", u.global_position):
		return false
	_goal = to
	return true


func _in_reach(friends: bool) -> Array:
	return Game.units.filter(func(u): return u != c and can_hold(u) and (u.team == c.team) == friends and Game.flat_dist(u.global_position, c.global_position) <= c.abilities.W.cast_range)


# -------------------------------------------------------- shown on clients

func public_state(team: int, id_of: Callable) -> Dictionary:
	if not is_swinging():
		return {}
	var seen: bool = is_instance_valid(around) and (team < 0 or team == around.team or Game.can_see(team, around))
	return {"l": snappedf(left, 0.01), "t": id_of.call(around) if seen else 0}


func apply_public(state: Dictionary, unit_of: Callable) -> void:
	left = state.get("l", 0.0)
	around = unit_of.call(state.t) if state.get("t", 0) != 0 else null


func present(_delta: float) -> void:
	var now := is_swinging()
	if _was_swinging and not now and c.alive and c.model != null:
		# She pushes off with the same downbeat the cast began with.
		c.model.cast_key = "W"
		c.model.on_cast("kit")
	_was_swinging = now
