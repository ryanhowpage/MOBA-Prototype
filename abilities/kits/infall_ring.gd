class_name InfallRing
extends KitZone
## Point Of No Return: a ring that stays where Infall cast it. An enemy Voyager
## who was inside and is out again is hit and slowed, once. Being carried out
## by the other side (knocked, pulled, held or frightened) doesn't count.

## How long after a shove its victim is still being moved by it.
const SHOVED := 0.15

## The cast, at its rank and with talents.
var ability: AbilityData = null
var _inside := {}
var _paid := {}
var _shoved := {}
var _look: Node3D = null


## Feet in the ring, not just an elbow: the line on the floor is the line.
func contains(u) -> bool:
	return Game.flat_dist(global_position, u.global_position) <= radius


func simulate(_delta: float) -> void:
	for u in Game.units.duplicate():
		if not u is Champion or u.team == team or _paid.has(u):
			continue
		if not u.alive:
			_inside.erase(u)
			continue
		if (u.knocked and u.hostile_knock) or u.is_frightened() or (u.carry != null and is_instance_valid(u.carry.host) and u.carry.host.team != u.team):
			_shoved[u] = Game.match_time
		if contains(u):
			_inside[u] = true
		elif _inside.erase(u) and Game.match_time - float(_shoved.get(u, -9.0)) > SHOVED:
			_paid[u] = true
			_crossed(u)


func _crossed(u) -> void:
	if not is_instance_valid(caster):
		return
	var ring := {"px": global_position.x, "pz": global_position.z, "r": radius}
	kit().moment("r_cross", "R", u, u.global_position, ring)
	if not Game.can_see(team, u):
		# They blinked out into the fog: her team sees the ring tear where they
		# went through it, not where they are.
		var out: Vector3 = u.global_position - global_position
		out.y = 0.0
		kit().moment("r_cross", "R", null, global_position + out.normalized() * radius, ring)
	AbilityRunner.hit(caster, u, AbilityRunner.scaled_damage(caster, ability), ability)


func present(delta: float) -> void:
	if _look == null:
		_look = InfallFx.ring_look(self)
	InfallFx.ring_update(_look, self, delta)
