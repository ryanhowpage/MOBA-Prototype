class_name AreaEffect
extends Node3D
## A circle on the ground that shows where it will land, then deals damage to
## every enemy minion and champion inside it after a short delay, applying
## its ability's stun or slow. Stunning circles are yellow, others orange,
## each with a solid edge so they stay readable on the dark lane.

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

	# A solid edge in the same colour, so the circle reads on the dark lane.
	var edge := MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = radius - 0.07
	ring.outer_radius = radius + 0.03
	edge.mesh = ring
	edge.position.y = 0.06
	edge.scale.y = 0.05
	var edge_col: Color = _mat.albedo_color
	edge_col.a = 0.9
	edge.material_override = Unit.make_ground_mat(edge_col)
	add_child(edge)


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
	Game.emit_fx("area_land", caster, global_position, {"ability": ability})
	for e in Game.enemies_of(team):
		if e.is_structure or e.is_ward:
			continue
		if Game.flat_dist(global_position, e.global_position) <= radius + e.radius:
			AbilityRunner.hit(caster, e, damage, ability)
