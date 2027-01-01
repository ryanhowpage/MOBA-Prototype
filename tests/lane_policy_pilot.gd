extends "res://core/rl_lane_controller.gd"
## Bot sims only (bot_sim.gd --lane-policy): plays a solo lane of a full match with
## a policy trained in the lane scene, while the match looks like that training: one
## against one on this lane, both outer towers standing, in the first ten minutes.
## Any other time, and for everything a bot does before laning (shopping, recalls,
## objectives, helping its team), the normal bot decides.

const MINUTES := 10.0
## Another Voyager this close (m) ends the one against one until it leaves.
const CROWD_DIST := 18.0
## How far from its lane's middle line (m) the policy may take over.
const LANE_DIST := 10.0

var model := {}
var piloting := false
var piloted := 0
var actions := {}
## Half seconds of the first ten minutes by what the bot was doing, and why the policy had to pass.
var notes := {}
var passed := {}
var _rng := RandomNumberGenerator.new()
var _at_ten := {}


## The policy, checked against the inputs and actions of this build. Empty if it doesn't fit.
## One from a smaller roster reads only the inputs it trained with ("columns") and plays
## only the Voyagers it knows ("voyagers"). An older one may lack the newest actions.
static func load_model(path: String) -> Dictionary:
	var data = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if not data is Dictionary or data.get("format") != 2 or not data.get("actions") is Array or data.actions != ACTIONS.slice(0, data.actions.size()) or not data.get("obs_names") is Array:
		return {}
	# Some names appear twice, so inputs are matched by order, never looked up by name.
	var columns := PackedInt32Array()
	for i in obs_names.size():
		if columns.size() < data.obs_names.size() and data.obs_names[columns.size()] == obs_names[i]:
			columns.append(i)
		elif obs_names[i].trim_prefix("own_").trim_prefix("rival_") not in roster:
			return {}
	if columns.size() != data.obs_names.size():
		return {}
	var voyagers := roster.keys().filter(func(id): return "own_" + id in data.obs_names)
	var layers := []
	var width := columns.size()
	for layer in data.layers:
		# Each output's incoming weights side by side.
		var out: int = layer.b.size()
		if layer.w.size() != width:
			return {}
		var weights := PackedFloat32Array()
		weights.resize(width * out)
		for i in width:
			for j in out:
				weights[j * width + i] = layer.w[i][j]
		layers.append({"w": weights, "b": PackedFloat32Array(layer.b)})
		width = out
	if width != data.actions.size():
		return {}
	return {"columns": columns, "voyagers": voyagers, "mean": PackedFloat32Array(data.mean), "std": PackedFloat32Array(data.std), "layers": layers}


## Odds of each action for these inputs.
static func odds(net: Dictionary, inputs: Array) -> PackedFloat32Array:
	var x := PackedFloat32Array()
	for i in net.columns.size():
		x.append((inputs[net.columns[i]] - net.mean[i]) / net.std[i])
	for index in net.layers.size():
		var weights: PackedFloat32Array = net.layers[index].w
		var y: PackedFloat32Array = net.layers[index].b.duplicate()
		var width := x.size()
		for j in y.size():
			var value := y[j]
			for i in width:
				value += weights[j * width + i] * x[i]
			y[j] = value if index == net.layers.size() - 1 else maxf(value, 0.0)
		x = y
	var peak := x[0]
	for value in x:
		peak = maxf(peak, value)
	var total := 0.0
	for i in x.size():
		x[i] = exp(x[i] - peak)
		total += x[i]
	for i in x.size():
		x[i] /= total
	return x


## Watches `helper`'s lane against `opponent`, and plays it if `use_policy`.
func setup(helper: BotAI, opponent: Champion, net: Dictionary, use_policy: bool) -> void:
	bot = helper
	actor = helper.champ
	rival = opponent
	lane = helper.lane
	own_tower = lane.structures[actor.team][0]
	model = net
	var known: Array = net.voyagers.map(func(id): return roster[id])
	piloting = use_policy and actor.data in known and rival.data in known
	for key in ["last_hit", "Q", "W", "E", "R", "spell_hit"]:
		no_effect[key] = 0
	# Its own dice, the same for the same bot, so the rest of the match keeps its own.
	_rng.seed = hash([helper._rng.seed, actor.team, lane.name])
	if piloting:
		bot.lane_pilot = self
	set_physics_process(false)


func _considers(u: Unit) -> bool:
	if u is Minion:
		return u.lane == lane
	if u.is_champion:
		return u == actor or u == rival
	return u in lane.structures[u.team]


## Why the policy has to pass right now, or "" if it can play.
func misfit() -> String:
	if Game.match_time >= MINUTES * 60.0:
		return "late"
	for team in 2:
		var outer = lane.structures[team][0]
		if not is_instance_valid(outer) or not outer.alive:
			return "tower_down"
	if lane.distance_to(actor.global_position) > LANE_DIST:
		return "off_lane"
	for u in Game.units:
		if u.is_champion and u.alive and u != actor and u != rival and (u.team == actor.team or Game.can_see(actor.team, u)) \
				and Game.flat_dist(u.global_position, actor.global_position) <= CROWD_DIST:
			return "crowd"
	return ""


## One laning decision. False if the normal bot should make it.
func think() -> bool:
	var why := misfit()
	if not piloting or why != "":
		if piloting:
			passed[why] = int(passed.get(why, 0)) + 1
		return false
	var middle: Lane = Game.lanes[Game.lanes.size() / 2]
	var here := lane.dir_at(lane.progress(actor.global_position))
	var trained := middle.dir_at(middle.length() * 0.5)
	turn = Vector2(here.x, here.z).angle_to(Vector2(trained.x, trained.z))
	var p := odds(model, get_obs().obs)
	var roll := _rng.randf()
	var index := p.size() - 1
	for i in p.size():
		roll -= p[i]
		if roll <= 0.0:
			index = i
			break
	piloted += 1
	actions[ACTIONS[index]] = int(actions.get(ACTIONS[index], 0)) + 1
	if ACTIONS[index] == "normal":
		return false
	bot.note = "lane_policy"
	give_order(index)
	return true


## Every half second. Keeps the state at ten minutes, when the policy hands over for good.
func sample() -> void:
	if Game.match_time < MINUTES * 60.0:
		var note: String = bot.note if actor.alive else "dead"
		notes[note] = int(notes.get(note, 0)) + 1
	if _at_ten.is_empty() and Game.match_time >= MINUTES * 60.0:
		_at_ten = _state()


func _state() -> Dictionary:
	return {"cs": actor.cs, "gold": actor.stats.gold_earned, "xp": total_xp(actor), "kills": actor.kills, "deaths": actor.deaths}


func summary() -> Dictionary:
	return {"team": actor.team, "lane": lane.name, "voyager": actor.data.resource_path.get_file().get_basename(),
		"policy": piloting, "piloted": piloted, "actions": actions, "passed": passed, "notes": notes, "at_10": _at_ten if not _at_ten.is_empty() else _state()}
