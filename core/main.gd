extends Node3D
## Match setup: builds the lane, spawns both teams (who plays is set in
## data/match_setup.tres), the camera, the HUD and the player's controls, and
## sends a minion wave every 30 seconds. Also sets up the fog of war. The first blue champion is the player;
## every other champion gets a BotAI. Before the first match it shows the
## champion select screen; restarts (R) reuse that pick, F1 picks again, and
## Esc goes back to the main menu (menu.tscn).

const SETUP: MatchSetup = preload("res://data/match_setup.tres")
## Hold positions (offset across the lane) for bots on the same team, so a
## shared lane doesn't stack them on one spot.
const BOT_HOLD_Z := [1.5, -1.5, 3.0, -3.0, 0.0]
## Spacing across the lane between teammates at the fountain.
const SPAWN_SPACING := 2.0

const FIRST_WAVE_DELAY := 5.0
const WAVE_INTERVAL := 30.0
const CANNON_EVERY := 3
const SPAWN_STAGGER := 0.6

var map_info := {}
var _wave_timer := FIRST_WAVE_DELAY
var _wave_count := 0
var _started := false
var _leave: LeavePrompt = null


func _ready() -> void:
	Game.reset()
	if Game.picked_champion == null:
		var select := ChampionSelect.new()
		select.setup = SETUP
		select.confirmed.connect(_on_champion_confirmed.bind(select))
		add_child(select)
		return
	_start_match()


func _on_champion_confirmed(pick: ChampionData, team_size: int, select: Node) -> void:
	Game.picked_champion = pick
	Game.picked_team_size = team_size
	select.queue_free()
	_start_match()


func _start_match() -> void:
	Game.reset()
	Game.world = self
	_build_environment()
	map_info = LaneMap.build(self)

	var vision := Vision.new()
	add_child(vision)
	Game.vision = vision
	add_child(FogOverlay.new())

	var blue := _spawn_team(Game.TEAM_BLUE)
	var red := _spawn_team(Game.TEAM_RED)

	var player: Champion = blue[0]
	player.is_player = true
	Game.player = player

	for team_list in [blue.slice(1), red]:
		for i in team_list.size():
			var ai := BotAI.new()
			ai.champ = team_list[i]
			ai.hold_z = BOT_HOLD_Z[i % BOT_HOLD_Z.size()]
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
	hud.enemy = red[0] if red.size() > 0 else null
	add_child(hud)
	controller.hud = hud
	_started = true


func _unhandled_input(event: InputEvent) -> void:
	# F1 at any point in a match: back to champion select (the match restarts).
	if _started and event.is_action_pressed("champion_select"):
		Game.picked_champion = null
		get_tree().reload_current_scene()
	# Esc: back to the main menu (asks first during a match).
	elif event.is_action_pressed("main_menu") and _leave == null:
		get_viewport().set_input_as_handled()
		if not _started:
			_to_main_menu()
			return
		_leave = LeavePrompt.new()
		_leave.message = "Quit this match and go back to the main menu?"
		_leave.confirmed.connect(_to_main_menu)
		_leave.tree_exited.connect(func() -> void: _leave = null)
		add_child(_leave)


func _to_main_menu() -> void:
	Game.picked_champion = null
	get_tree().change_scene_to_file.call_deferred("res://menu.tscn")


func _physics_process(delta: float) -> void:
	if Game.game_over or not _started:
		return
	_wave_timer -= delta
	if _wave_timer <= 0.0:
		_wave_timer = WAVE_INTERVAL
		_spawn_wave()


## Spawns every champion on `team`'s roster, spread across the fountain.
func _spawn_team(team: int) -> Array:
	var out := []
	var list := SETUP.roster_for(team, Game.picked_champion, Game.picked_team_size)
	for i in list.size():
		var z := (i - (list.size() - 1) * 0.5) * SPAWN_SPACING
		out.append(_spawn_champion(list[i], team, Vector3(0, 0, z)))
	return out


func _spawn_champion(d: ChampionData, team: int, offset := Vector3.ZERO) -> Champion:
	var c := Champion.new()
	c.apply_data(d, team)
	var spawn: Vector3 = map_info[team]["fountain"] + offset
	c.spawn_point = spawn
	add_child(c)
	c.global_position = spawn
	c._last_pos = spawn
	c.face_point(Vector3.ZERO)
	# Everyone starts with the free Sensor Buoy in the ward slot.
	c.order_buy("scout_ward")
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


## Dark Relay lighting: near-black space, a cool dim key light and glow, so
## anything self-lit (team edges, reactors, shots) blooms.
func _build_environment() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -30, 0)
	sun.shadow_enabled = true
	sun.light_color = Color(0.78, 0.84, 1.0)
	sun.light_energy = 0.85
	add_child(sun)

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = DarkRelay.VOID
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.55, 0.85)
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.9
	env.glow_strength = 1.0
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)
