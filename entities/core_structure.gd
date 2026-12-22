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
var _shield_mat: ShaderMaterial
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
	# A painted cage around a light column, the crystal on top and a lit
	# collar at its base (visuals/structure_models.gd).
	var model := StructureModels.core(team_color)
	add_child(model)
	_crystal_mat = (model.get_node("Crystal") as MeshInstance3D).material_override as StandardMaterial3D
	StructureModels.finish(model, "core", team_color)
	_build_shield()


## Visual only: a translucent dome over the core and a bright ring on the
## ground, in team color, shown while the core can't be hit.
func _build_shield() -> void:
	_shield = MeshInstance3D.new()
	var dome := SphereMesh.new()
	dome.radius = 3.3
	dome.height = 5.2
	dome.is_hemisphere = true
	dome.radial_segments = 48
	dome.rings = 16
	_shield.mesh = dome
	# The same rim-lit shell as Voyager shields (visuals/shaders/fx_bubble):
	# clear in the middle, so the core inside stays readable.
	_shield_mat = ShaderMaterial.new()
	_shield_mat.shader = AbilityFx.BUBBLE_SHADER
	_shield_mat.set_shader_parameter("color", team_color.lightened(0.25))
	_shield_mat.set_shader_parameter("power", 1.2)
	_shield_mat.set_shader_parameter("hex", 0.7)
	_shield.material_override = _shield_mat
	_shield.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_shield)

	# Lit Hull cue: a dashed team edge with inward ticks and motes, like
	# the other ground markers, instead of a bare glowing ring.
	_shield_ring = NpcCue.marker(self, 3.3, Color(team_color.lightened(0.2), 0.8), 8, 0.04, 0.1)
	_shield_ring.name = "ShieldEdge"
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
	if want < 0.5 and _shield_fade >= 1.0 and delta > 0.0 and alive:
		Audio.play_at("structures/core_open", global_position)
	_shield_fade = move_toward(_shield_fade, want, delta * 2.0) if delta > 0.0 else want
	var on := _shield_fade > 0.01
	_shield.visible = on
	_shield_ring.visible = on and want > 0.5
	if on:
		var shimmer := 0.12 * sin(_pulse * 0.6)
		_shield_mat.set_shader_parameter("alpha", (0.85 + shimmer) * _shield_fade)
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
