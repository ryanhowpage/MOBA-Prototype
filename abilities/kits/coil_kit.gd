class_name CoilKit
extends VoyagerKit
## Coil: Polarity magnetizes whoever it shocks. Magnetic Collapse drags those
## in to him and stuns them, and throws everyone else away. Numbers:
## data/coil.tres.

const MARK := "magnetized"


func passive_hit(t) -> void:
	if int(c.ranks.get("R", 0)) > 0:
		set_marks(t, MARK, 1, 1, num("R", "mark_time"))


func unit_died(u, _killer, _by_us: bool) -> void:
	set_marks(u, MARK, 0, 0, 0.0)


func cast(a: AbilityData, _point: Vector3, _dir: Vector3) -> void:
	if a.key == "R":
		_collapse(a)


func _collapse(a: AbilityData) -> void:
	var at: Vector3 = c.global_position
	var base := AbilityRunner.scaled_damage(c, a)
	var repel: AbilityData = a.duplicate()
	repel.stun_duration = 0.0
	# Immovable: with Ferrite near, everyone is pulled to Ferrite instead. Only
	# the magnetized are stunned.
	var pull_to = LoreBondsB.collapse_destination(c)
	for e in Game.enemies_of(c.team).duplicate():
		if not is_instance_valid(e) or e.is_structure or e.is_ward or not e.alive:
			continue
		if Game.flat_dist(at, e.global_position) > a.radius + e.radius:
			continue
		var drawn := marks_on(e, MARK) > 0
		if not AbilityRunner.hit(c, e, base, a if drawn else repel) or not is_instance_valid(e) or not e.alive:
			continue
		set_marks(e, MARK, 0, 0, 0.0)
		if drawn or is_instance_valid(pull_to):
			_drag(e, pull_to if is_instance_valid(pull_to) else c, a)
		else:
			_throw(e, at, a)
	var ring := AreaEffect.new()
	ring.setup(c, 0.0, a.radius, 0.0, null)
	# Its rim says that it moves people, on every client.
	ring.ability = AbilityData.new()
	AbilityFx.apply_rim(ring.ability, 1)
	ring.fx_style = FxCatalog.key_for(c, a)
	ring.visual_only = true
	Game.world.add_child(ring)
	ring.global_position = Vector3(at.x, 0.0, at.z)


## Pulls `e` toward `to`, stopping at melee range.
func _drag(e, to, a: AbilityData) -> void:
	moment("drag", "R", e, Vector3.INF, {"px": to.global_position.x, "pz": to.global_position.z})
	var way := Vector3(to.global_position.x - e.global_position.x, 0.0, to.global_position.z - e.global_position.z)
	var dist := minf(a.num("pull"), way.length() - (to.radius + e.radius + 0.3))
	if dist > 0.05:
		e.knock_to(e.global_position + way.normalized() * dist, maxf(a.speed, 12.0))


func _throw(e, from: Vector3, a: AbilityData) -> void:
	var away := Vector3(e.global_position.x - from.x, 0.0, e.global_position.z - from.z)
	if away.length() < 0.05:
		away = Vector3(sin(c.rotation.y), 0.0, cos(c.rotation.y))
	e.knock_to(e.global_position + away.normalized() * a.num("push"), maxf(a.speed, 12.0))


func bot(ai, _hp_ratio: float) -> bool:
	if not c.can_cast("R"):
		return false
	if bot_foes(ai, c.abilities["R"].radius - 0.3).any(func(u) -> bool: return marks_on(u, MARK) > 0):
		return c.cast("R", c.global_position)
	return false
