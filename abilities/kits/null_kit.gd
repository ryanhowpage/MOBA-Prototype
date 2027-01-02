class_name NullKit
extends VoyagerKit
## Null: Void Edge marks the enemy Voyager it hits. If they fall while marked,
## a second press opens a door at the spot where they fell. Everything else
## they have runs by its own kind.

var _marked: Unit = null
var _mark_until := 0.0
## Where the marked Voyager fell, while the second press is open.
var _spot := Vector3.ZERO


func mark() -> Champion:
	return _marked if is_instance_valid(_marked) and _mark_until > Game.match_time else null


func following() -> bool:
	return c._recast_until.get("W", 0.0) > Game.match_time


func attack_landed(t, amount: float) -> void:
	if amount <= 0.0 or not t.counts_as_voyager() or t.team == c.team or c._empower_landing.is_empty() or c._empower_landing.front().key != "W":
		return
	if not t.alive:
		# The strike itself was the kill.
		_open_door(t.global_position)
		return
	_marked = t
	_mark_until = Game.match_time + num("W", "mark_time")
	moment("mark", "W", t, Vector3.INF, {"dur": num("W", "mark_time")})


func unit_died(u, _killer, _by_us: bool) -> void:
	if c.alive and u == mark():
		_open_door(u.global_position)


func _open_door(at: Vector3) -> void:
	_marked = null
	_spot = at
	open_recast("W", num("W", "follow_time"))
	moment("door", "W", null, at, {"dur": num("W", "follow_time")})


func recast(a: AbilityData, _point: Vector3) -> bool:
	if Game.flat_dist(c.global_position, _spot) > a.num("follow_range"):
		return false
	moment("leave", "W", null, c.global_position)
	c.note_dash()
	var to := Game.push_out_of_rocks(_spot, c.radius, c.global_position)
	ReactorPage.move_self(c, Vector3(to.x, c.global_position.y, to.z))
	c._last_pos = c.global_position
	c.move_target = null
	c.expose_from_cloud()
	moment("follow", "W", c)
	return true


func died(_killer) -> void:
	_marked = null
	close_recast("W")


## Follows a kill when the spot is no trap and there is someone hurt to chase.
func bot_urgent(ai) -> bool:
	if not following() or not c.can_cast("W") or Game.flat_dist(c.global_position, _spot) > num("W", "follow_range"):
		return false
	if ai._numbers_advantage_at(_spot) < 0 or ai._in_enemy_tower_range(_spot, 0.0):
		return false
	for e in ai._visible_enemies():
		if e.counts_as_voyager() and e.hp < e.max_hp * 0.5 and Game.flat_dist(e.global_position, _spot) <= 8.0:
			return c.cast("W", _spot)
	return false
