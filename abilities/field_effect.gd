class_name FieldEffect
extends Node3D
## A zone on the ground that stays for its ability's `duration` once `delay`
## has passed. Every tick it damages and slows each enemy minion and champion
## inside it; the ability's `damage` is per second. A stun applies only once
## per enemy, so a field can't stun-lock. Violet while it lasts.

const TICK := 0.5

var caster = null
var team := 0
var dps := 0.0
var ability: AbilityData = null
var _time := 0.0
var _next_tick := 0.0
var _stunned := {}
var _mat: StandardMaterial3D
## Online clients draw the zone; the server deals its damage.
var visual_only := false


func setup(c, damage_per_second: float, ab: AbilityData) -> void:
	caster = c
	team = c.team
	dps = damage_per_second
	ability = ab
	_next_tick = ab.delay


func _ready() -> void:
	var mi := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = ability.radius
	disc.bottom_radius = ability.radius
	disc.height = 0.04
	mi.mesh = disc
	mi.position.y = 0.05
	_mat = Unit.make_ground_mat(Color(0.6, 0.45, 1.0, 0.15))
	mi.material_override = _mat
	add_child(mi)


func _process(delta: float) -> void:
	_time += delta
	if _time < ability.delay:
		_mat.albedo_color.a = 0.15 + 0.15 * _time / maxf(ability.delay, 0.01)
		return
	_mat.albedo_color.a = 0.4
	while _time >= _next_tick and _next_tick <= ability.delay + ability.duration + 0.001:
		_tick()
		_next_tick += TICK
	if _time >= ability.delay + ability.duration:
		queue_free()


func _tick() -> void:
	if visual_only:
		return
	var src = caster if (caster != null and is_instance_valid(caster)) else null
	for e in Game.enemies_of(team):
		if e.is_structure or e.is_ward or not e.alive:
			continue
		if Game.flat_dist(global_position, e.global_position) > ability.radius + e.radius:
			continue
		if dps > 0.0:
			if Game.synergies != null and not _stunned.has(e):
				Game.synergies.on_ability_hit(src, e)
			e.take_damage(AbilityRunner.damage_against(dps * TICK, e, ability), src, AbilityRunner.damage_type_of(ability))
			AbilityRunner.notify_hit(src, e)
			Relics.on_ability_hit(src, e, ability)
		if ability.slow_pct > 0.0:
			e.apply_slow(ability.slow_pct, maxf(ability.slow_duration, TICK + 0.1))
			if e.cc_by != src or not e.cc_was_stun:
				e.mark_cc(src, maxf(ability.slow_duration, TICK + 0.1), false)
		if ability.stun_duration > 0.0 and not _stunned.has(e):
			_stunned[e] = true
			e.apply_stun(ability.stun_duration)
			e.mark_cc(src, ability.stun_duration, true)
		if ability.silence_duration > 0.0:
			e.apply_silence(maxf(ability.silence_duration, TICK + 0.1))
