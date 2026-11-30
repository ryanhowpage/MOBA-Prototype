class_name Projectile
extends Node3D
## Homing auto-attack projectile. Damage is dealt when it reaches the target,
## so travel time matters for last-hitting.

var source = null
var target = null
var damage := 0.0
## Unit.DMG_KINETIC, DMG_ENERGY or DMG_TRUE (the shooter's attack type).
var damage_type := Unit.DMG_KINETIC
## The attack was a critical hit (rolled when it was fired; damage already
## includes the multiplier).
var crit := false
var speed := 20.0
var color := Color.WHITE
## Echoes of this attack ([share, delay, AbilityData]; Unit.attack_echoes)
## that hit the target again after it lands.
var echoes: Array = []
## Online clients draw the shot but the server deals the damage.
var visual_only := false


func setup(s, t, dmg: float, spd: float, c: Color) -> void:
	source = s
	target = t
	damage = dmg
	speed = spd
	color = c


func _ready() -> void:
	# Presentation only: tells the HUD and audio an enemy tower is shooting
	# the local player (online too, where this is a visual_only copy).
	if source is Tower and target != null and target == Game.player:
		Game.emit_fx("tower_aim", target, null, {"source": source})
	var mi := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.15
	sphere.height = 0.3
	mi.mesh = sphere
	var m := StandardMaterial3D.new()
	m.albedo_color = color.lightened(0.3)
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = 3.0
	mi.material_override = m
	add_child(mi)


func _process(delta: float) -> void:
	if target == null or not is_instance_valid(target) or not target.alive:
		queue_free()
		return
	var aim: Vector3 = target.global_position + Vector3(0, 1.0, 0)
	var to := aim - global_position
	var d := to.length()
	var step := speed * delta
	if d <= step + 0.1:
		if visual_only:
			queue_free()
			return
		var src = source if (source != null and is_instance_valid(source)) else null
		var was_source = Unit.pending_source
		Unit.pending_source = "attack"
		Unit.pending_crit = Crits.ATTACK if crit else Crits.NONE
		var dealt: float = target.take_damage(damage, src, damage_type)
		Unit.pending_crit = Crits.NONE
		if src != null:
			src._on_attack_landed(target, dealt)
			if not echoes.is_empty():
				src.spawn_echoes(target, damage, echoes)
		Unit.pending_source = was_source
		queue_free()
	else:
		var before := global_position
		global_position += to / d * step
		# An enemy Scaffold Wall or Dry Dock ring stops the shot.
		if not Construct.barriers.is_empty() and source != null and is_instance_valid(source) and not source.is_structure \
				and Construct.blocks(source.team, before, global_position, visual_only):
			Construct.spark_at(global_position, color)
			queue_free()
