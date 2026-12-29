extends Node3D
## A trained lane bot in full bot matches (tests/lane_policy_pilot.gd): when it plays,
## when it passes, and that a side lane looks to it like the middle lane it trained on.
##   godot --headless --path . res://tests/lane_policy_pilot_smoke.tscn

const Pilot := preload("res://tests/lane_policy_pilot.gd")
const MODEL := "user://lane_policy_pilot_smoke.json"
var failures := 0


func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1


## A policy that nearly always picks `action`.
func _write_model(action: String, names: Array, actions := Pilot.ACTIONS) -> void:
	var zeros := func(n: int) -> Array:
		var row := []
		row.resize(n)
		row.fill(0.0)
		return row
	var layers := []
	var widths := [names.size(), 4, 3, actions.size()]
	for i in 3:
		var w := []
		for _j in widths[i]:
			w.append(zeros.call(widths[i + 1]))
		layers.append({"w": w, "b": zeros.call(widths[i + 1])})
	layers[2].b[actions.find(action)] = 30.0
	var ones: Array = zeros.call(names.size())
	ones.fill(1.0)
	var f := FileAccess.open(MODEL, FileAccess.WRITE)
	f.store_string(JSON.stringify({"format": 2, "actions": actions, "obs_names": names,
		"mean": zeros.call(names.size()), "std": ones, "layers": layers}))


func _laner(id: String, team: int, lane: Lane) -> BotAI:
	var c := Champion.new()
	c.apply_data(Pilot.roster[id], team)
	add_child(c)
	c.set_process(false)
	var bot := BotAI.new()
	bot.champ = c
	bot.lane = lane
	add_child(bot)
	bot.set_physics_process(false)
	return bot


func _ready() -> void:
	Game.presentation = false
	Game.reset()
	Game.world = self
	var side := Lane.new("Top", PackedVector3Array([Vector3(-100, 0, 60), Vector3(-100, 0, -60)]), 9.0)
	var middle := Lane.new("Middle", PackedVector3Array([Vector3(-50, 0, 50), Vector3(50, 0, -50)]), 9.0)
	var other := Lane.new("Bottom", PackedVector3Array([Vector3(-60, 0, 100), Vector3(60, 0, 100)]), 9.0)
	Game.lanes = [side, middle, other]
	for lane in Game.lanes:
		for team in 2:
			var tower := Tower.new()
			tower.configure(team, TowerRules.OUTER)
			add_child(tower)
			tower.set_process(false)
			tower.global_position = lane.team_point(team, 25.0)
			lane.structures[team] = [tower]

	_write_model("retreat", ["wrong"])
	check(Pilot.load_model(MODEL).is_empty(), "A policy with other inputs is refused")
	check(Pilot.load_model("user://nothing_here.json").is_empty(), "A missing policy is refused")
	var fewer := Pilot.obs_names.filter(func(n): return n not in ["own_vesper", "rival_vesper"])
	_write_model("retreat", fewer)
	var older := Pilot.load_model(MODEL)
	check(older.columns.size() == fewer.size() and "payload" in older.voyagers and "vesper" not in older.voyagers,
			"A policy from a smaller roster loads, without the Voyagers it never saw")
	check(range(Pilot.obs_names.size()).filter(func(i): return i not in older.columns).map(func(i): return Pilot.obs_names[i]) == ["own_vesper", "rival_vesper"],
			"It skips exactly the inputs it lacks")
	_write_model("retreat", Pilot.obs_names.slice(1))
	check(Pilot.load_model(MODEL).is_empty(), "A policy that lacks another input is refused")
	_write_model("retreat", Pilot.obs_names, Pilot.ACTIONS.slice(0, 14))
	check(not Pilot.load_model(MODEL).is_empty(), "A policy without the newest action loads")
	_write_model("retreat", Pilot.obs_names, Pilot.ACTIONS.slice(1))
	check(Pilot.load_model(MODEL).is_empty(), "A policy with other actions is refused")
	_write_model("normal", Pilot.obs_names)
	var passing := Pilot.load_model(MODEL)
	_write_model("retreat", Pilot.obs_names)
	var model := Pilot.load_model(MODEL)
	check(not model.is_empty(), "A fitting policy loads")

	var seen := {}
	for lane in [side, middle]:
		for team in 2:
			var mine := _laner("payload", team, lane)
			var foe := _laner("rivet", 1 - team, lane)
			mine.champ.global_position = lane.team_point(team, 55.0)
			foe.champ.global_position = lane.team_point(team, 59.0) + lane.normal_at(60.0) * (1.0 if team == 0 else -1.0)
			var minion := Minion.new()
			minion.configure("melee", 1 - team)
			minion.set_lane(lane)
			add_child(minion)
			minion.set_process(false)
			minion.global_position = lane.team_point(team, 58.0)
			var stray := Minion.new()
			stray.configure("melee", 1 - team)
			stray.set_lane(other)
			add_child(stray)
			stray.set_process(false)
			stray.global_position = lane.team_point(team, 56.0)
			var pilot := Pilot.new()
			pilot.setup(mine, foe.champ, model, true)
			mine.add_child(pilot)
			check(mine.lane_pilot == pilot and pilot.misfit() == "", "%s, team %d: one against one is played" % [lane.name, team])
			check(pilot.think() and pilot.piloted == 1 and pilot.actions == {"retreat": 1}, "%s, team %d: the policy's action is given" % [lane.name, team])
			var obs: Array = pilot.get_obs().obs
			var at := Pilot.obs_names.find("enemy_1_dx")
			seen["%s%d" % [lane.name, team]] = Vector2(obs[at], obs[at + 1])
			check(obs[Pilot.obs_names.find("enemy_1_hp")] == 1.0 and obs[Pilot.obs_names.find("enemy_2_hp")] == -1.0, "%s, team %d: another lane's minion is left out" % [lane.name, team])
			pilot.model = passing
			check(not pilot.think() and pilot.actions == {"retreat": 1, "normal": 1}, "%s, team %d: hands a moment to the normal bot" % [lane.name, team])
			pilot.model = model
			var third := _laner("comet", team, other)
			third.champ.global_position = mine.champ.global_position + Vector3(6, 0, 0)
			check(pilot.misfit() == "crowd" and not pilot.think(), "%s, team %d: passes while a teammate is close" % [lane.name, team])
			third.champ.global_position = Vector3(0, 0, 100)
			Game.match_time = 600.0
			check(pilot.misfit() == "late", "%s, team %d: passes after ten minutes" % [lane.name, team])
			Game.match_time = 0.0
			mine.champ.global_position = lane.team_point(team, 55.0) + lane.normal_at(55.0) * 15.0
			check(pilot.misfit() == "off_lane", "%s, team %d: passes away from the lane" % [lane.name, team])
			var off := Pilot.new()
			off.setup(foe, mine.champ, model, false)
			check(foe.lane_pilot == null, "%s, team %d: the other team keeps the normal bot" % [lane.name, team])
			off.free()
			for bot in [mine, foe, third]:
				bot.champ.free()
				bot.free()
			minion.free()
			stray.free()
	for key in seen:
		check(seen[key].is_equal_approx(seen["Middle0"]), "%s sees the wave where the middle lane does: %s" % [key, seen[key]])
	(side.structures[1][0] as Tower).alive = false
	var last := _laner("payload", 0, side)
	var foe := _laner("rivet", 1, side)
	last.champ.global_position = side.team_point(0, 55.0)
	var pilot := Pilot.new()
	pilot.setup(last, foe.champ, model, true)
	last.add_child(pilot)
	check(pilot.misfit() == "tower_down", "Passes once an outer tower is down")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MODEL))
	Game.reset()
	print("lane_policy_pilot_smoke: %d failures" % failures)
	get_tree().quit(mini(failures, 1))
