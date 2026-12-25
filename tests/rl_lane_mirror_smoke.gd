extends Node3D

const Agent := preload("res://core/rl_lane_controller.gd")
var failures := 0


func check(ok: bool, label: String) -> void:
	if not ok:
		print("FAIL ", label)
		failures += 1


func _ready() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	var lane := Lane.new("Middle", PackedVector3Array([Vector3.LEFT * 15, Vector3.RIGHT * 15]))
	Game.lanes = [lane]
	var champions: Array[Champion] = []
	var towers: Array[Tower] = []
	for team in [Game.TEAM_BLUE, Game.TEAM_RED]:
		var signum := 1 if team == Game.TEAM_BLUE else -1
		var c := Champion.new()
		c.apply_data(preload("res://data/payload.tres"), team)
		add_child(c)
		c.position = Vector3(-3, 0, -1) * signum
		champions.append(c)
		var tower := Tower.new()
		tower.configure(team)
		add_child(tower)
		tower.position = Vector3(-9, 0, -2) * signum
		towers.append(tower)
		# Tied distances, differing health and reversed spawn order on red.
		for i in ([0, 1] if team == Game.TEAM_BLUE else [1, 0]):
			var m := Minion.new()
			m.configure("melee", team)
			m.lane = lane
			m.set_meta("net_id", 10 * team + get_child_count())
			add_child(m)
			m.position = Vector3(-2, 0, -2 * i) * signum
			m.hp = 10.0 if i == 0 else m.max_hp
	var observations := []
	for seat in 2:
		towers[1 - seat].attack_target = champions[seat]
		var agent := Agent.new()
		agent.actor = champions[seat]
		agent.rival = champions[1 - seat]
		agent.own_tower = towers[seat]
		var wave := Game.units.filter(func(u): return u is Minion)
		var weak: Minion = wave.filter(func(u): return u.team != seat and u.hp == 10.0)[0]
		towers[seat].attack_target = weak
		for u in wave:
			if u.team == seat:
				u.attack_target = weak
		observations.append(agent.get_obs().obs)
		agent.free()
	for i in Agent.obs_names.size():
		check(is_equal_approx(observations[0][i], observations[1][i]), "mirrored " + Agent.obs_names[i])
	var row: Array = observations[0]
	var expected := {"own_payload": 1.0, "own_rivet": 0.0, "rival_payload": 1.0, "rival_rivet": 0.0,
			"own_move_speed": champions[0].current_move_speed() / 10.0, "own_range": champions[0].attack_range / 20.0,"tower_dx": 0.6, "tower_dz": 0.15, "tower_targeting": 1.0, "lane_distance_to_front_minion": 0.05,
			"ally_1_dx": 0.05, "ally_1_dz": -0.05, "enemy_1_dx": 0.25, "enemy_1_dz": 0.05, "enemy_3_hp": -1.0,
			"own_tower_hp": 1.0, "enemy_3_hits": -1.0, "enemy_1_own_tower": 1.0, "enemy_1_attackers": 0.4, "enemy_2_attackers": 0.0}
	for key in expected:
		check(is_equal_approx(row[Agent.obs_names.find(key)], expected[key]), key)
	print("RL_MIRROR ", Agent.obs_names.size(), " observations, ", failures, " failures")
	get_tree().quit(1 if failures else 0)
