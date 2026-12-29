class_name ShotFinder
extends RefCounted
## What a caster may want to look at (ui/control_window.gd): the four saved
## cameras of each map, and the biggest fight going on.

const PATH := "user://spectator_cameras.cfg"
const COUNT := 4


## The cameras a map starts with: [{name, at}], its middle lane (or center), its
## objective and the first two bases.
static func defaults() -> Array:
	var out := []
	var pits: Dictionary = Game.map_info.get("pits", {})
	var teams := Game.teams()
	var mid := Vector3.ZERO
	out.append({"name": "Middle", "at": mid})
	if pits.has("relay"):
		out.append({"name": "Leviathan", "at": pits.relay})
	elif pits.has("salvage"):
		out.append({"name": "Salvage", "at": pits.salvage})
	for t in teams:
		if out.size() < COUNT:
			out.append({"name": "%s Base" % Game.side_name(t), "at": Game.map_info[t].fountain})
	return out


## This map's cameras, with the ones the caster saved in place of the defaults.
static func cameras() -> Array:
	var out := defaults()
	var file := ConfigFile.new()
	file.load(PATH)
	for i in COUNT:
		if not file.has_section_key(_map(), str(i + 1)):
			continue
		var saved := {"name": "Camera %d" % (i + 1), "at": file.get_value(_map(), str(i + 1))}
		if i < out.size():
			out[i] = saved
		else:
			out.append(saved)
	return out


static func save_camera(i: int, at: Vector3) -> void:
	var file := ConfigFile.new()
	file.load(PATH)
	file.set_value(_map(), str(i + 1), at)
	file.save(PATH)


static func _map() -> String:
	return Game.map_name()


## The biggest fight among `voyagers`: {who, text: "Top Lane, 2 vs 1"}, or {}.
static func fight(voyagers: Array) -> Dictionary:
	var best = null
	var most := 0.0
	for c in voyagers:
		var score := SpectatorHud.fight_score(c, voyagers)
		if score > most:
			most = score
			best = c
	if best == null:
		return {}
	var sides := {}
	for c in voyagers:
		if is_instance_valid(c) and c.alive and Game.flat_dist(c.global_position, best.global_position) <= SpectatorHud.FIGHT_RADIUS:
			sides[c.team] = int(sides.get(c.team, 0)) + 1
	var counts := PackedStringArray()
	for t in Scoreboard.display_teams():
		if sides.has(t):
			counts.append(str(sides[t]))
	return {"who": best, "text": "%s, %s" % [place(best.global_position), " vs ".join(counts)]}


## Where `p` is, in words: a base, a lane, or between them.
static func place(p: Vector3) -> String:
	for t in Game.teams():
		if Game.flat_dist(p, Game.map_info[t].fountain) < 18.0:
			return "%s Base" % Game.team_name(t)
	for lane in Game.lanes:
		if lane.distance_to(p) <= lane.width:
			return lane.name if lane.name.to_lower().ends_with("lane") else "%s Lane" % lane.name
	return "Between The Lanes"
