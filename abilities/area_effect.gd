class_name AreaEffect
extends Node3D
## A circle on the ground that shows where it will land, then deals damage to
## every enemy minion and champion inside it after a short delay, applying
## its ability's stun or slow. Stunning circles are yellow, others orange.

var caster = null
var team := 0
var damage := 0.0
var radius := 2.0
var delay := 0.6
var ability: AbilityData = null
## Only shows the flash (repulse uses it); deals no damage.
var visual_only := false
var _time := 0.0
var _fired := false
var _mat: StandardMaterial3D


func setup(c, dmg: float, r: float, d: float, ab: AbilityData = null) -> void:
	ability = ab
	caster = c
	team = c.team
	damage = dmg
	radius = r
	delay = d


func _ready() -> void:
	var mi := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = radius
	disc.bottom_radius = radius
	disc.height = 0.04
	mi.mesh = disc
	mi.position.y = 0.05
	var stuns := ability != null and ability.stun_duration > 0.0
	_mat = Unit.make_ground_mat(Color(1.0, 0.85, 0.2, 0.25) if stuns else Color(1.0, 0.45, 0.2, 0.25))
	mi.material_override = _mat
	add_child(mi)


func _process(delta: float) -> void:
	_time += delta
	if not _fired:
		_mat.albedo_color.a = 0.2 + 0.3 * clampf(_time / maxf(delay, 0.01), 0.0, 1.0)
		if _time >= delay:
			_fired = true
			_explode()
	elif _time >= delay + 0.25:
		queue_free()


func _explode() -> void:
	_mat.albedo_color = Color(1.0, 0.85, 0.4, 0.75)
	if visual_only:
		return
	for e in Game.enemies_of(team):
		if e.is_structure or e.is_ward:
			continue
		if Game.flat_dist(global_position, e.global_position) <= radius + e.radius:
			AbilityRunner.hit(caster, e, damage, ability)
