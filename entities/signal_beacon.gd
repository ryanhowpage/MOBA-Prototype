class_name SignalBeacon
extends Unit
## A planted Signal Cell (5v5): reveals a wide area for its team for 90 s and
## counts as a base-teleport destination. Enemies can see it and destroy it.
## Numbers come from data/team_rules.tres.

var life := 90.0


func configure(t: int, r: TeamRules) -> void:
	team = t
	unit_name = "Signal beacon"
	life = r.beacon_seconds
	sight_radius = r.beacon_sight
	max_hp = r.beacon_hp
	hp = max_hp
	armor = 0.0
	energy_resist = 0.0
	attack_damage = 0.0
	attack_range = 0.0
	move_speed = 0.0
	radius = 0.6
	gold_value = 0
	bar_width = 1.4
	bar_height_offset = 3.0


func _build_visual() -> void:
	var mast := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.08
	cyl.bottom_radius = 0.3
	cyl.height = 2.4
	mast.mesh = cyl
	mast.position.y = 1.2
	var hull := DarkRelay.hull_mat()
	DarkRelay.add_rim(hull, team_color, 0.05, 2.0)
	mast.material_override = hull
	add_child(mast)
	var tip := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.25
	sph.height = 0.5
	tip.mesh = sph
	tip.position.y = 2.5
	tip.material_override = DarkRelay.glow_mat(RelayCell.COL_SIGNAL, 3.5)
	add_child(tip)


func _simulate(delta: float) -> void:
	if not alive:
		return
	life -= delta
	if life <= 0.0:
		alive = false
		queue_free()
