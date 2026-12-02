class_name RaiderBrain
extends RefCounted
## The Raider pack's behavior (entities/monster_brains.gd picks it for model
## "raider"). Pack Frenzy: each time a pack-mate falls, every surviving
## raider attacks faster and moves faster, so a pack left half-cleared hits
## hardest. Kill the captain first or the pack snowballs on you; it all
## resets when the pack leashes home. Otherwise it fights like any monster.
## Simulation only; the visor flare is presentation (RaiderAnim.frenzy).

## Attack speed added per fallen pack-mate (0.3 = +30%).
const FRENZY_ATTACK_SPEED := 0.3
## Move speed added per fallen pack-mate (0.1 = +10%).
const FRENZY_MOVE_SPEED := 0.1

var _base_attack_speed := -1.0
var _base_move_speed := -1.0
var _known_dead := 0
## Fallen pack-mates this raider is frenzied for (0 = calm).
var stacks := 0


## Called every frame before Monster's default logic; never takes over.
func think(m, _delta: float) -> bool:
	if _base_attack_speed < 0.0:
		_base_attack_speed = m.attack_speed
		_base_move_speed = m.move_speed
	var dead := 0
	if m.camp != null:
		for o in m.camp.monsters:
			if o != m and (not is_instance_valid(o) or not o.alive):
				dead += 1
	# Walking home calms the pack down (its fallen stay fallen, though).
	if m.is_resetting():
		_known_dead = dead
		_set_stacks(m, 0)
		return false
	if dead > _known_dead:
		# Pack-mates that fall on the same frame each add a stack.
		var fresh := dead - _known_dead
		_known_dead = dead
		_set_stacks(m, stacks + fresh)
		Game.emit_fx("monster_frenzy", m, m.global_position, {"model": "raider", "lead": m.is_lead(), "radius": m.radius, "stacks": stacks})
		if Game.presentation and not m.puppet:
			var a := MonsterAnim.of(m)
			if a != null and a.has_method("frenzy"):
				a.frenzy(stacks)
	return false


func damaged(_m, _amount: float, _source) -> void:
	pass


func _set_stacks(m, n: int) -> void:
	stacks = n
	m.attack_speed = _base_attack_speed * (1.0 + FRENZY_ATTACK_SPEED * n)
	m.move_speed = _base_move_speed * (1.0 + FRENZY_MOVE_SPEED * n)
