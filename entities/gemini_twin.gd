class_name GeminiTwin
extends Unit
## Gemini's Far half (Undock, abilities/gemini_kit.gd): a small temporary
## unit that stands where Gemini cast R and fires a launcher bolt at the
## nearest enemy Voyager each second. Drawn with Gemini's model in its
## half-only mode (entities/models/gemini.gd: left helmet and launcher arm).

var pilot: Champion
var ability: AbilityData
var life := 0.0
var shot_left := 0.0
## Presentation only: the half-suit model, or null on the server.
var model: ChampionModel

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
	if is_instance_valid(pilot) and pilot.gemini != null and pilot.gemini.half == self:
		pilot.gemini.half = null
		pilot._recast_until.erase("R")
	queue_free()


func _build_visual() -> void:
	var data: ChampionData = load("res://data/gemini.tres") if ResourceLoader.exists("res://data/gemini.tres") else null
	if data == null or not ResourceLoader.exists("res://entities/models/gemini.gd"):
		super._build_visual()
		return
	var skin := VoyagerSkins.worn(pilot)  # the same skin as the half that left
	if VoyagerSkins.entry("gemini", skin).is_empty():
		skin = ""
	model = ChampionModel.script_of("gemini", skin).new()
	model.half_only = true
	model.voyager_id = "gemini"  # its paint, sculpted mesh, gun and jets
	model.skin_id = skin
	model.setup(data.color_tint, team_color)
	add_child(model)
	SkinKit.match_form(self)  # and the same form of it
	if is_instance_valid(pilot):
		rotation.y = pilot.rotation.y


func _process(delta: float) -> void:
	super._process(delta)
	if model == null or not is_instance_valid(model):
		return
	# Turn to the nearest enemy Voyager in range, so its shots line up.
	if Game.presentation and alive:
		var reach: float = ability.radius if ability != null else 5.0
		for u in Game.visible_enemies_near(team, global_position, reach):
			if u.is_champion and u.targetable:
				face_point(u.global_position)
				break
	SkinKit.match_form(self)
	model.update_state(delta, 0.0, 0.0, false, is_stunned())
