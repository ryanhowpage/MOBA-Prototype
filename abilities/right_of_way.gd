class_name RightOfWay
extends RefCounted
## Coupler's Right Of Way: he walks through minions (Minion.collides_with_minions
## asks here), and after ram_ready_time seconds of moving his next attack on
## anything but a structure or a ward deals `amount` (+ per level) bonus kinetic
## damage and rams the target ram_distance meters back. The ram stays ready
## until he uses it or dies.


static func owns(c) -> bool:
	return c != null and c.data != null and c.data.passive != null and c.data.passive.effect == "right_of_way"


static func ready(c) -> bool:
	return owns(c) and c.way_time >= c.data.passive.ram_ready_time


## Moving under his own power (walking or dashing) builds toward the ram;
## being knocked or pulled around doesn't.
static func tick(c, delta: float) -> void:
	var moved := Game.flat_dist(c.way_last_pos, c.global_position)
	c.way_last_pos = c.global_position
	if not c.alive or c.knocked or moved <= 0.0005 or ready(c):
		return
	c.way_time += delta
	if ready(c):
		c.way_time = c.data.passive.ram_ready_time
		Game.emit_fx("passive", c, null, {"effect": "ram_ready"})


## An attack on `t` is being released.
static func prepare_attack(c, t) -> void:
	c.way_ramming = false
	if not ready(c) or t.team == c.team or t.is_structure or t.is_ward:
		return
	c.way_time = 0.0
	c.way_ramming = true
	c.bonus_next_attack += c.data.passive.amount_for(c)


## That attack landed on `t`.
static func attack_landed(c, t) -> void:
	if not c.way_ramming:
		return
	c.way_ramming = false
	if t == null or not is_instance_valid(t):
		return
	var p: PassiveData = c.data.passive
	Game.emit_fx("passive", c, null, {"target": t, "effect": "ram"})
	if not t.alive:
		return
	var away := Vector3(t.global_position.x - c.global_position.x, 0.0, t.global_position.z - c.global_position.z)
	if away.length() < 0.05:
		away = Vector3(sin(c.rotation.y), 0.0, cos(c.rotation.y))
	t.knock_to(HawserKit.clear_destination(t, t.global_position + away.normalized() * p.ram_distance), p.ram_speed)


static func reset(c) -> void:
	c.way_time = 0.0
	c.way_ramming = false
