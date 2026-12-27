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

## Meters a team's spawn line stands beside the turret, on the side toward the
## middle of the map, so nobody starts or respawns inside or hidden behind it.
const SPAWN_CLEAR := 1.8


## Where a Voyager stands on the pad around `fountain`, `along` meters down a
## line that faces the middle of the map. The same shape for every team.
static func spawn_offset(fountain: Vector3, along: float) -> Vector3:
	var toward := Vector3(-fountain.x, 0.0, -fountain.z).normalized()
	return toward * SPAWN_CLEAR + Vector3(-toward.z, 0.0, toward.x) * along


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
	var model := StructureModels.fountain_turret(team_color)
	add_child(model)
	StructureModels.finish(model, "fountain_turret", team_color)


## The shot leaves: offline the model kicks here; online the server's
## "attack" event calls play_strike() (FxDirector.play).
func _release_attack(t) -> void:
	super._release_attack(t)
	play_strike()


## Visual only: the model's kick as a shot leaves (visuals/base_anim.gd).
func play_strike() -> void:
	var a := StructureAnim.on(get_node_or_null("Model")) as BaseAnim
	if a != null:
		a.strike()
