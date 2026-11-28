extends Node3D
## Phase 1 match setup: builds the lane, spawns both champions, the camera,
## the HUD and the player's controls, and sends a minion wave every 30 seconds.

const PLAYER_CHAMPION = preload("res://data/dart.tres")
const BOT_CHAMPION = preload("res://data/ember.tres")

const FIRST_WAVE_DELAY := 5.0
const WAVE_INTERVAL := 30.0
const CANNON_EVERY := 3
const SPAWN_STAGGER := 0.6

var map_info := {}
var _wave_timer := FIRST_WAVE_DELAY
var _wave_count := 0


func _ready() -> void:
	Game.reset()
	Game.world = self
	_build_environment()
	map_info = LaneMap.build(self)

	var player := _spawn_champion(PLAYER_CHAMPION, Game.TEAM_BLUE)
	player.is_player = true
	Game.player = player

	var bot := _spawn_champion(BOT_CHAMPION, Game.TEAM_RED)
	var ai := BotAI.new()
	ai.champ = bot
	ai.enemy = player
	add_child(ai)

	var cam := CameraRig.new()
	cam.follow = player
	add_child(cam)
	Game.camera = cam

	var controller := PlayerController.new()
	controller.champ = player
	controller.cam = cam
	add_child(controller)

	var hud := Hud.new()
	hud.champ = player
	hud.enemy = bot
	add_child(hud)
	controller.hud = hud


func _physics_process(delta: float) -> void:
	if Game.game_over:
		return
	_wave_timer -= delta
	if _wave_timer <= 0.0:
		_wave_timer = WAVE_INTERVAL
		_spawn_wave()


func _spawn_champion(d: ChampionData, team: int) -> Champion:
	var c := Champion.new()
	c.apply_data(d, team)
	var spawn: Vector3 = map_info[team]["fountain"]
	c.spawn_point = spawn
	add_child(c)
	c.global_position = spawn
	c._last_pos = spawn
	c.face_point(Vector3.ZERO)
	return c


func _spawn_wave() -> void:
	_wave_count += 1
	var kinds := ["melee", "melee", "melee"]
	if _wave_count % CANNON_EVERY == 0:
		kinds.append("cannon")
	kinds.append_array(["caster", "caster", "caster"])
	for team in [Game.TEAM_BLUE, Game.TEAM_RED]:
		for i in kinds.size():
			var timer := get_tree().create_timer(i * SPAWN_STAGGER, false)
			timer.timeout.connect(_spawn_minion.bind(kinds[i], team))


func _spawn_minion(kind: String, team: int) -> void:
	if Game.game_over:
		return
	var m := Minion.new()
	m.configure(kind, team)
	m.lane_z = randf_range(-1.2, 1.2)
	add_child(m)
	var spawn: Vector3 = map_info[team]["minion_spawn"]
	m.global_position = spawn + Vector3(0, 0, m.lane_z)


func _build_environment() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -30, 0)
	sun.shadow_enabled = true
	sun.light_energy = 1.1
	add_child(sun)

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.1, 0.12, 0.14)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.78, 0.85)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)
