class_name ParsecKit
extends VoyagerKit
## Parsec: Hop is a short dash of its own, and it bends whatever he is doing. In
## the middle of Ram it turns the rest of it toward the cursor. While Provoke is
## holding enemies close by, they come along.

## Ram is under way and Hop hasn't bent it yet.
var _ram := false
## Enemies Provoke was holding close by when a Hop began.
var _held := []
## Client: until when our own Ram, shown before the server answered, can bend.
var _shown_until := 0.0


func pay(a: AbilityData) -> void:
	match a.key:
		"Q":
			_ram = true
		"E":
			_held = provoked()


## Everyone who is taunted by him and stands within reach of a Hop.
func provoked() -> Array:
	var reach := num("E", "drag_radius")
	return Game.units.filter(func(u): return is_instance_valid(u) and u.alive and u.team != c.team and u.is_taunted() and u.taunt_by == c \
			and Game.flat_dist(u.global_position, c.global_position) <= reach + u.radius)


func tick(_delta: float) -> void:
	if not _held.is_empty():
		_drag()
	_ram = _ram and c.dashing
	if _ram and _hop_ready():
		open_recast("E", 1.0)
	else:
		close_recast("E")


func _hop_ready() -> bool:
	return c.ranks.get("E", 0) > 0 and c.cooldowns.get("E", 0.0) <= 0.0 and c.mana >= c.abilities["E"].mana_cost


## The Hop has begun: whoever was held slides along beside him.
func _drag() -> void:
	var far := Game.flat_dist(c.global_position, c._dash_target)
	if c.dashing and far > 0.1:
		var way := c.global_position.direction_to(c._dash_target)
		way.y = 0.0
		for u in _held:
			if is_instance_valid(u) and u.alive:
				u.knock_to(u.global_position + way.normalized() * minf(num("E", "drag"), far), c._dash_speed)
				moment("drag", "E", u)
	_held.clear()


## Bending Ram costs what a Hop costs.
func recast(a: AbilityData, point: Vector3) -> bool:
	if not _ram or not c.dashing or not _hop_ready():
		return false
	_ram = false
	c.mana -= a.mana_cost
	c.cooldowns["E"] = c.cooldown_after_haste(a) * ItemPassivesD.start_mult(c, a)
	c.bend_dash(point)
	c._notify_cast("E", a, point)
	VoyagerKit.note_cast(c, a, point)
	moment("bend", "E", c)
	return true


func died(_killer) -> void:
	_ram = false
	_held.clear()
	close_recast("E")


func cast_shown(key: String) -> void:
	if key == "Q":
		_shown_until = Game.match_time + c.abilities["Q"].cast_range / maxf(c.abilities["Q"].speed, 1.0)


## Ram is over before a snapshot could tell the client that it can bend.
func present(_delta: float) -> void:
	if c.puppet and _shown_until > Game.match_time and _hop_ready():
		c._recast_until["E"] = maxf(c._recast_until.get("E", 0.0), _shown_until)


# -------------------------------------------------------------------- bots

func bot_hurry() -> bool:
	return _ram and c.dashing


## Bends Ram after a target that steps out of its way.
func bot_urgent(ai) -> bool:
	if not bot_hurry() or not c.can_cast("E") or not ai._enemy_valid() or not ai.enemy.counts_as_voyager():
		return false
	var rest := Game.flat_dist(c.global_position, c._dash_target)
	if rest < 1.0:
		return false
	var at: Vector3 = ai._predict(rest / maxf(c._dash_speed, 1.0))
	if AbilityRunner._seg_dist(c.global_position, c._dash_target, at) <= 0.9 or Game.flat_dist(c.global_position, at) > rest + c.abilities["Q"].radius:
		return false
	return c.cast("E", at)


## Drags whoever Provoke holds back toward his own side.
func bot(ai, _hp_ratio: float) -> bool:
	if not c.can_cast("E") or c.dashing or not provoked().any(func(u): return u.counts_as_voyager()):
		return false
	var home := c.spawn_point
	for u in Game.voyagers:
		if u != c and u.alive and u.team == c.team and Game.flat_dist(u.global_position, c.global_position) <= 9.0:
			home = u.global_position
			break
	if Game.flat_dist(home, c.global_position) < 2.0 or ai._in_enemy_tower_range(c.global_position.move_toward(home, 3.0), 0.0):
		return false
	return c.cast("E", home)
