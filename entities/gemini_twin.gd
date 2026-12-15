class_name GeminiTwin
extends Unit

var pilot: Champion
var ability: AbilityData
var life := 0.0
var shot_left := 0.0

func configure(c: Champion, a: AbilityData) -> void:
	pilot = c
	ability = a
	team = c.team
	unit_name = "Gemini (Far)"
	max_hp = c.max_hp * a.gemini_twin_health
	hp = max_hp
	armor = c.armor
	energy_resist = c.energy_resist
	sight_radius = a.gemini_twin_sight
	move_speed = 0.0
	radius = 0.4
	life = a.duration
	shot_left = a.gemini_twin_interval

func _simulate(delta: float) -> void:
	if not alive:
		return
	if not is_instance_valid(pilot) or not pilot.alive:
		end()
		return
	var active_time := minf(delta, life)
	life -= active_time
	if _tick_status(active_time) and not is_stunned():
		shot_left -= active_time
		while shot_left <= 0.0:
			fire()
			shot_left += ability.gemini_twin_interval
	if alive and life <= 0.0:
		end()

func fire() -> void:
	var nearby := []
	for u in Game.visible_enemies_near(team, global_position, ability.radius):
		if u.is_champion and u.targetable and Game.flat_dist(global_position, u.global_position) <= ability.radius:
			nearby.append(u)
	nearby.sort_custom(func(a, b): return global_position.distance_squared_to(a.global_position) < global_position.distance_squared_to(b.global_position))
	for i in mini(ability.max_hits, nearby.size()):
		var t = nearby[i]
		var bolt := Projectile.new()
		bolt.setup(pilot, t, AbilityRunner.scaled_damage(pilot, ability), ability.speed, team_color)
		bolt.follow_up = true
		bolt.damage_type = Unit.DMG_KINETIC
		Game.world.add_child(bolt)
		bolt.global_position = global_position + Vector3.UP
		Game.emit_fx("passive", pilot, global_position, {"effect": "twin_shot", "target": t})

func die(_killer) -> void:
	end()

func end() -> void:
	alive = false
	targetable = false
	if is_instance_valid(pilot) and pilot.gemini.half == self:
		pilot.gemini.half = null
		pilot._recast_until.erase("R")
	queue_free()
