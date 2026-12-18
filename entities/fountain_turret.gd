class_name FountainTurret
extends Unit
## Guards a team's fountain so the other team can't camp its spawn. It
## stands in the middle of the fountain pad and shoots any enemy Voyager or
## pet that comes within reach, hard (true damage, several shots a second).
## It can't be targeted or damaged, doesn't count as a tower, and pays
## nothing. Numbers live in data/team_rules.tres ("Fountain turret").
## Online it is described as kind "fountain_turret"; its shots are ordinary
## attack projectiles.

const RULES: TeamRules = preload("res://data/team_rules.tres")

var _orb: MeshInstance3D
var _spin := 0.0


func configure(t: int) -> void:
	team = t
	unit_name = "Fountain turret"
	is_structure = true
	targetable = false
	sight_radius = RULES.fountain_turret_range + 1.0
	max_hp = 1.0
	hp = max_hp
	attack_damage = RULES.fountain_turret_damage
	attack_damage_type = DMG_TRUE
	attack_range = RULES.fountain_turret_range
	attack_speed = RULES.fountain_turret_attack_speed
	windup_fraction = 0.05
	projectile_speed = 30.0
	projectile_origin_height = 3.6
	move_speed = 0.0
	radius = 0.0
	gold_value = 0


## Never targetable, whatever else stands.
func prerequisites_cleared() -> bool:
	return false


func take_damage(_amount: float, _source, _kind: int = DMG_KINETIC) -> float:
	return 0.0


## Shoots the nearest enemy Voyager or pet in reach; ignores everything else.
func _think(_delta: float) -> void:
	if attack_target != null and is_instance_valid(attack_target) and attack_target.alive \
			and attack_target.targetable and in_attack_range(attack_target):
		return
	attack_target = null
	var best_d := INF
	for e in Game.visible_enemies_near(team, global_position, attack_range):
		if not (e.is_champion or e.is_pet) or not in_attack_range(e):
			continue
		var d := Game.flat_dist(global_position, e.global_position)
		if d < best_d:
			best_d = d
			attack_target = e


## No health bar: it can't be hurt.
func _build_bar() -> void:
	pass


func _build_visual() -> void:
	# A slim pylon with a ring and a bright orb, in the team's color.
	var col := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.18
	cyl.bottom_radius = 0.42
	cyl.height = 3.2
	col.mesh = cyl
	col.position.y = 1.6
	var hull := DarkRelay.hull_mat()
	DarkRelay.add_rim(hull, team_color, 0.06, 2.0)
	col.material_override = hull
	add_child(col)
	var ring := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.55
	t.outer_radius = 0.68
	ring.mesh = t
	ring.position.y = 3.0
	ring.material_override = DarkRelay.glow_mat(team_color, 1.8)
	add_child(ring)
	_orb = MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.32
	sph.height = 0.64
	_orb.mesh = sph
	_orb.position.y = 3.6
	_orb.material_override = DarkRelay.glow_mat(team_color, ArtDirection.GLOW_CAP)  # Glow budget.
	add_child(_orb)
	NpcLook.restyle(self, NpcLook.STRUCTURE, team_color)


func _process(delta: float) -> void:
	super(delta)
	if _orb != null:
		_spin += delta
		_orb.position.y = 3.6 + sin(_spin * 2.0) * 0.08
