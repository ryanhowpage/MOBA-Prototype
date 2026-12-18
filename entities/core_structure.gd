class_name CoreStructure
extends Unit
## The core. Destroying it ends the match. It cannot be targeted or damaged
## (attacks, abilities, area damage, minions) until both of its core towers
## are down, on every map (`prerequisite` is the core tower pair). While it is
## protected a shield dome in team color covers it. Drawn as a reactor: a caged
## column of team light that pulses harder as its health drops.

var _crystal_mat: StandardMaterial3D
var _pulse := 0.0
## Visual only: the shield dome shown while the core towers stand. Driven by
## `targetable`, which the server syncs to online clients.
var _shield: MeshInstance3D
var _shield_mat: StandardMaterial3D
var _shield_ring: MeshInstance3D
var _shield_fade := 1.0


func configure(t: int) -> void:
	team = t
	unit_name = "Core"
	is_structure = true
	sight_radius = 9.0
	max_hp = 4000.0
	hp = max_hp
	armor = 20.0
	energy_resist = 20.0
	attack_damage = 0.0
	attack_range = 0.0
	move_speed = 0.0
	radius = 2.0
	gold_value = 0
	bar_width = 3.0
	bar_height_offset = 4.8


func _build_visual() -> void:
	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 1.2
	cyl.bottom_radius = 2.0
	cyl.height = 3.0
	mi.mesh = cyl
	mi.position.y = 1.5
	var cage := DarkRelay.hull_mat()
	DarkRelay.add_rim(cage, team_color, 0.07, 1.8)
	mi.material_override = cage
	add_child(mi)

	# The light column inside the cage.
	var column := MeshInstance3D.new()
	var col_mesh := CylinderMesh.new()
	col_mesh.top_radius = 0.35
	col_mesh.bottom_radius = 0.35
	col_mesh.height = 3.6
	column.mesh = col_mesh
	column.position.y = 1.9
	column.material_override = DarkRelay.glow_mat(team_color.lightened(0.3), 3.0)
	add_child(column)

	var crystal := MeshInstance3D.new()
	var prism := PrismMesh.new()
	prism.size = Vector3(1.2, 1.6, 1.2)
	crystal.mesh = prism
	crystal.position.y = 3.8
	_crystal_mat = DarkRelay.glow_mat(team_color, 2.0)
	crystal.material_override = _crystal_mat
	add_child(crystal)
	# Lit Hull: painted cage with an ink edge and a lit collar at its base.
	add_child(NpcLook.team_band(team_color, 1.95, 0.35))
	NpcLook.restyle(self, NpcLook.STRUCTURE, team_color)
	_build_shield()


## Visual only: a translucent dome over the core and a bright ring on the
## ground, in team color, shown while the core can't be hit.
func _build_shield() -> void:
	_shield = MeshInstance3D.new()
	var dome := SphereMesh.new()
	dome.radius = 3.3
	dome.height = 6.6
	dome.is_hemisphere = true
	dome.radial_segments = 6
	dome.rings = 4
	_shield.mesh = dome
	_shield_mat = StandardMaterial3D.new()
	_shield_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_shield_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_shield_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_shield_mat.albedo_color = Color(team_color.lightened(0.35), 0.16)
	_shield_mat.emission_enabled = true
	_shield_mat.emission = team_color
	_shield_mat.emission_energy_multiplier = 1.4
	_shield.material_override = _shield_mat
	_shield.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_shield)

	_shield_ring = MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 3.15
	ring.outer_radius = 3.45
	ring.rings = 6
	_shield_ring.mesh = ring
	_shield_ring.position.y = 0.04
	_shield_ring.scale.y = 0.05
	_shield_ring.material_override = DarkRelay.glow_mat(team_color.lightened(0.2), 2.2)
	add_child(_shield_ring)
	_update_shield(0.0)


## True while the core's shield is up (it can't be targeted or damaged).
func is_protected() -> bool:
	return alive and not targetable


## Visual only: shows the dome while the core is protected, shimmering
## slowly, and fades it out over half a second once the core opens.
func _update_shield(delta: float) -> void:
	if _shield == null:
		return
	var want := 1.0 if is_protected() else 0.0
	_shield_fade = move_toward(_shield_fade, want, delta * 2.0) if delta > 0.0 else want
	var on := _shield_fade > 0.01
	_shield.visible = on
	_shield_ring.visible = on and want > 0.5
	if on:
		var shimmer := 0.04 * sin(_pulse * 0.6)
		_shield_mat.albedo_color.a = (0.14 + shimmer) * _shield_fade
		_shield_mat.emission_energy_multiplier = (1.2 + 0.6 * sin(_pulse * 0.6)) * _shield_fade
		_shield.scale = Vector3.ONE * (1.0 + 0.25 * (1.0 - _shield_fade))


## Visual only: the reactor pulses faster and brighter as it is damaged.
func _process(delta: float) -> void:
	super._process(delta)
	_update_shield(delta)
	if _crystal_mat == null or not alive:
		return
	var damage := 1.0 - clampf(hp / max_hp, 0.0, 1.0)
	_pulse += delta * (1.5 + 5.0 * damage)
	_crystal_mat.emission_energy_multiplier = 2.0 + 2.5 * damage + (0.5 + 1.5 * damage) * sin(_pulse)


## In a 3v3v3 final duel cores take more damage (Game.structure_damage_taken_mult).
## While a core tower stands the core takes no damage at all, from any source
## (a shot already in flight, damage over time, area damage, item procs), even
## in the frame before `targetable` updates.
func take_damage(amount: float, source, kind: int = DMG_KINETIC) -> float:
	if not prerequisites_cleared():
		return 0.0
	if Game.team_systems != null:
		amount *= Game.team_systems.attacker_structure_mult(source)
	return super.take_damage(amount * Game.structure_damage_taken_mult(), source, kind)


## Two teams: the team that destroyed the core wins. 3v3v3 (last team
## standing): the core's team is knocked out and the other two play on; the
## last team left wins (Game.eliminate_team). See Game.destroyer_team for kills
## with no clear killer.
func _on_death(killer) -> void:
	Game.invalidate_walk_obstacles()
	if Game.team_count > 2:
		Game.eliminate_team(team, Game.destroyer_team(self, killer))
	else:
		Game.end_match(Game.destroyer_team(self, killer))
	visible = false
