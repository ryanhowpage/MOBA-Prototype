class_name Entangle
extends Node3D
## Damage sharing between two units: for `duration` seconds, `share` of the
## damage either end takes goes to the other one instead (after the other
## one's own resists), and both get `move_pct` move speed. With share 0.5 the
## pair splits everything evenly (Ansible's Quantum Pair). A reusable system:
## any ability can make one (see AbilityRunner "quantum_pair").
##
## The logic sets Unit.split_with / split_share / split_time on both ends a
## few times a second (Unit.take_damage moves the damage), so it ends on its
## own if either end dies or the node goes. Online clients build it with
## visual_only (the braided beam only); the server runs it ("tangle" effects).

const TICK := 0.2

var caster = null
var target = null
var team := 0
var ability: AbilityData = null
var share := 0.5
var move_pct := 0.0
var duration := 5.0
var fx_style := ""
var visual_only := false
var _time := 0.0
var _next_tick := 0.0


func _ready() -> void:
	if fx_style == "" and caster != null and is_instance_valid(caster) and ability != null:
		fx_style = FxCatalog.key_for(caster, ability)
	_build_visual()


func _process(delta: float) -> void:
	_time += delta
	if not visual_only:
		while _time >= _next_tick:
			_next_tick += TICK
			if not _tick():
				queue_free()
				return
	if _time >= duration:
		queue_free()


## The time left, for an online client joining partway.
func time_left() -> float:
	return maxf(0.0, duration - _time)


func _ends_ok() -> bool:
	return caster != null and target != null and is_instance_valid(caster) and is_instance_valid(target) \
		and caster.alive and target.alive


func _tick() -> bool:
	if not _ends_ok():
		return false
	var hold := TICK + 0.15
	for pair in [[caster, target], [target, caster]]:
		var u = pair[0]
		u.split_with = pair[1]
		u.split_share = share
		u.split_time = maxf(u.split_time, minf(hold, duration - _time + 0.05))
		if move_pct > 0.0:
			u.apply_haste(move_pct, 0.0, hold)
	return true


func _exit_tree() -> void:
	if visual_only:
		return
	# Let go at once rather than at the next decay.
	for u in [caster, target]:
		if u != null and is_instance_valid(u) and u.split_with != null and (u.split_with == caster or u.split_with == target):
			u.split_time = 0.0
			u.split_with = null


## Every live Entangle `u` is an end of.
static func on(u) -> Array:
	var out := []
	if Game.world == null or u == null:
		return out
	for n in Game.world.get_children():
		if n is Entangle and not n.is_queued_for_deletion() and (n.caster == u or n.target == u):
			out.append(n)
	return out


# ------------------------------------------------------------ visuals

## The braid between the two and the rings around them, drawn by the caster's
## effect kit (visuals/fx_kits/ansible.gd).
func _build_visual() -> void:
	if not AbilityFx.enabled():
		return
	var rec := FxCatalog.recipe(fx_style, "quantum_pair", self)
	var kit := FxKit.for_rec(rec)
	if kit != null:
		kit.dress(self, self, rec)
