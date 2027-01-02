class_name RoverKit
extends VoyagerKit
## Q.U.I.N.N.: Dust Cloud's slow is an ordinary field. This hangs the dust over
## it: Voyagers of every team in it can't be seen from outside, and see only a
## few meters themselves.


func cast_done(a: AbilityData, point: Vector3) -> void:
	if a.key != "W":
		return
	var at := Vector3(point.x, 0.0, point.z)
	if Game.flat_dist(c.global_position, at) > a.cast_range:
		at = c.global_position + AbilityRunner.cast_direction(c, point) * a.cast_range
	var dust := Dust.new()
	dust.radius = a.radius
	dust.set_veil(a.num("inner_sight"))
	dust.place(c, at, a.duration)


static func make_zone(_kind: String) -> KitZone:
	return Dust.new()


## Over an ally who is getting out of a fight with enemies close behind, or over
## himself as he throws Winch Line: whoever it drags in is out of their team's sight.
func bot(ai, hp_ratio: float) -> bool:
	if not c.can_cast("W"):
		return false
	var a: AbilityData = c.abilities["W"]
	for u in Game.voyagers:
		if u == c or not u.alive or u.team != c.team or u.hp > u.max_hp * 0.5 or u.velocity.length() < 1.0 \
				or KitZone.active.any(func(z): return z is Dust and z.holds(u)) \
				or Game.flat_dist(u.global_position, c.global_position) > a.cast_range + a.radius * 0.5:
			continue
		for e in ai._visible_enemies():
			if e.counts_as_voyager() and Game.flat_dist(e.global_position, u.global_position) <= 7.0 \
					and u.velocity.normalized().dot(e.global_position.direction_to(u.global_position)) > 0.2:
				return c.cast("W", u.global_position + u.velocity * 0.4)
	var hook: AbilityData = c.abilities["E"]
	if c.can_cast("E") and c.mana >= a.mana_cost + hook.mana_cost and ai._enemy_valid() and ai.enemy.counts_as_voyager() and hp_ratio > 0.45 \
			and ai._numbers_advantage() >= 0 and not ai._in_enemy_tower_range(ai.enemy.global_position, 0.0):
		var far := Game.flat_dist(c.global_position, ai.enemy.global_position)
		if far > 2.5 and far <= hook.cast_range and c.cast("W", c.global_position):
			c.cast("E", ai._predict(far / maxf(hook.speed, 0.1)))
			return true
	return false


class Dust extends KitZone:
	func _init() -> void:
		kind = "dust"

	func simulate(_delta: float) -> void:
		for u in Game.voyager_likes():
			if u.alive and holds(u):
				u.apply_sight_cap(inner_sight, 0.2)
