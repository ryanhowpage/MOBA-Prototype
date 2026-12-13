extends Node
## godot --headless --fixed-fps 30 res://tests/rl_lane.tscn -- --seed=1 --team-size=1
## --matchup=payload,rivet (either seat may use either Voyager), --episodes=N.
const ROSTER := {"payload": preload("res://data/payload.tres"), "rivet": preload("res://data/rivet.tres")}
var matchup := PackedStringArray(["payload", "rivet"])
var rng_seed := 1
var minutes := 10.0
var max_deaths := 3
var episodes := 1
var completed := 0
var game_seconds := 0.0
var wall_start := 0
var world: LaneWorld
var terminal := ""
var episode_deaths := 0
var previous_max_fps := 0
var previous_physics_rate := 60
var previous_presentation := true
var previous_audio := true
var previous_clock := true
var running := false

# Only the episode subtree is replaced. Its wave callbacks are bound to the old
# world, so timers left over from one episode cannot spawn into the next.
class LaneWorld extends "res://core/main.gd":
	var champions: Array[Champion] = []
	const STEP_GROUP := &"rl_lane_simulation_nodes"
	var next_unit_id := 1

	func _ready() -> void:
		get_tree().node_added.connect(_track_node)
		_physics_wave_timers = true

	func _track_node(node: Node) -> void:
		if not is_ancestor_of(node):
			return
		if node is Unit:
			node.set_meta("net_id", next_unit_id)
			next_unit_id += 1
		node.ready.connect(_track_simulation.bind(node), CONNECT_ONE_SHOT)

	func _track_simulation(node: Node) -> void:
		if node is Vision or not node.is_processing() or not node.has_method("_process"):
			return
		node.set_process(false)
		node.add_to_group(STEP_GROUP)

	func step_units(delta: float) -> void:
		# A tick can spawn a projectile or remove a minion. New nodes begin on
		# the following tick, as they do in the regular scene-tree scheduler.
		get_tree().call_group(STEP_GROUP, "_process", delta)

	func start(roster: Array, episode_seed: int) -> void:
		Game.reset()
		seed(episode_seed)
		Crits.reset(episode_seed)
		Game.world = self
		Game.map_id = MatchSetup.MAP_PRIME
		Game.rules = TEAM_RULES
		# Only the two remote side-lane corners are rounded on the full map.
		# Keep the fountain and middle lane boundaries without their unused arcs.
		Game.map_bounds = Terrain.kite(THREE_LANE.map_half + Terrain.RIM_INSET, THREE_LANE.base_corner_pull)
		var half := THREE_LANE.map_half + THREE_LANE.base_corner_pull
		Game.map_half = Vector2(half, half)
		Game.tower_early_damage_taken = THREE_LANE.tower_early_damage_taken
		Game.tower_early_seconds = THREE_LANE.tower_early_seconds
		_map_size = 1
		var mid := THREE_LANE.lane_names.find("Middle")
		var points := PackedVector3Array()
		for point in THREE_LANE.lane_paths[mid]:
			points.append(THREE_LANE.world(point, Game.TEAM_BLUE))
		var lane := Lane.new("Middle", points, THREE_LANE.lane_width)
		Game.lanes = [lane]
		map_info = {"layout": THREE_LANE, "lanes": [lane]}
		Game.map_info = map_info
		for team in Game.teams():
			var fountain := THREE_LANE.world(THREE_LANE.fountain, team)
			map_info[team] = {"fountain": fountain, "minion_spawns": [lane.team_point(team, THREE_LANE.minion_spawn_distance)]}
			var guard := FountainTurret.new()
			guard.configure(team)
			add_child(guard)
			guard.global_position = fountain
			for distance in THREE_LANE.lane_tower_distances[mid]:
				var tower := Tower.new()
				var chain: Array = lane.structures[team]
				tower.configure(team, TowerRules.OUTER if chain.is_empty() else TowerRules.INNER)
				if not chain.is_empty():
					tower.prerequisite = chain.back()
				add_child(tower)
				tower.global_position = lane.team_point(team, distance)
				chain.append(tower)
		Game.vision = Vision.new()
		add_child(Game.vision)
		Game.vision.set_process(false)
		for team in Game.teams():
			var champ := _spawn_champion(roster[team], team)
			champ.relic_loadout = Relics.default_loadout(champ.data.champion_class)
			give_spells(champ)
			champions.append(champ)
			var bot := _new_bot(champ, 0)
			add_child(bot)
			bot._set_temperament(episode_seed + team)
		_started = true

	func _physics_process(delta: float) -> void:
		Game._process(delta)
		Game.vision.rebuild()
		super._physics_process(delta)


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		var value := arg.get_slice("=", 1)
		match arg.get_slice("=", 0):
			"--matchup": matchup = value.split(",")
			"--seed": rng_seed = value.to_int() if value.is_valid_int() else -1
			"--episode-minutes": minutes = value.to_float()
			"--max-deaths": max_deaths = value.to_int()
			"--episodes": episodes = value.to_int()
			"--team-size":
				if value != "1":
					push_error("rl_lane requires --team-size=1")
					get_tree().quit(1)
					return
	if matchup.size() != 2 or not ROSTER.has(matchup[0]) or not ROSTER.has(matchup[1]) or rng_seed < 0 or not is_finite(minutes) or minutes <= 0 or max_deaths < 1 or episodes < 1:
		push_error("Invalid rl_lane episode settings")
		get_tree().quit(1)
		return
	previous_max_fps = Engine.max_fps
	previous_physics_rate = Engine.physics_ticks_per_second
	previous_presentation = Game.presentation
	previous_audio = Audio.enabled
	previous_clock = Game.is_processing()
	running = true
	Engine.max_fps = 0
	Engine.physics_ticks_per_second = 30
	Game.presentation = false
	Audio.enabled = false
	Game.set_process(false)
	Game.unit_died.connect(_on_death)
	process_physics_priority = 100
	wall_start = Time.get_ticks_usec()
	reset_episode()


func reset_episode() -> void:
	var start := Time.get_ticks_usec()
	if is_instance_valid(world):
		world.free()
	terminal = ""
	episode_deaths = 0
	world = LaneWorld.new()
	add_child(world)
	world.start([ROSTER[matchup[0]], ROSTER[matchup[1]]], rng_seed)
	print("RL_RESET_MS %.2f" % ((Time.get_ticks_usec() - start) / 1000.0))


func _on_death(unit, _killer) -> void:
	if terminal.is_empty() and unit is Tower:
		terminal = "tower"
	elif terminal.is_empty() and unit is Champion:
		episode_deaths += 1
		if episode_deaths >= max_deaths:
			terminal = "deaths"


func _physics_process(delta: float) -> void:
	if not is_instance_valid(world):
		return
	world.step_units(delta)
	if terminal.is_empty() and Game.match_time + 0.000001 >= minutes * 60.0:
		terminal = "time"
	if terminal.is_empty():
		return
	var stats := []
	for champ in world.champions:
		stats.append({"cs": champ.cs, "gold": champ.gold, "xp": champ.xp, "kills": champ.kills, "deaths": champ.deaths})
	print("RL_EPISODE ", JSON.stringify({"seed": rng_seed, "matchup": matchup, "reason": terminal, "seconds": Game.match_time, "teams": stats}))
	completed += 1
	game_seconds += Game.match_time
	if completed < episodes:
		reset_episode.call_deferred()
	else:
		print("RL_SPEED %.2f" % (game_seconds * 1000000.0 / maxi(1, Time.get_ticks_usec() - wall_start)))
		get_tree().quit()

func _exit_tree() -> void:
	if running:
		Game.reset()
		Game.presentation = previous_presentation
		Game.set_process(previous_clock)
		Audio.enabled = previous_audio
		Engine.max_fps = previous_max_fps
		Engine.physics_ticks_per_second = previous_physics_rate
