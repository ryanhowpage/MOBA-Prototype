class_name Vision
extends Node
## Fog of war, on the simulation side. Every frame it works out which enemy
## units each team can see: anything within sight_radius of one of the
## team's living units (champions, minions, towers, cores, wards).
## Structures are always visible. Stealthed units (wards) are only seen
## within their reveal_radius, except by a source with true_sight (Survey
## Drone's probe). A blinded unit (Unit.blind_time) reveals nothing; a sight
## capped one (Unit.sight_cap_time) sees only Unit.effective_sight(). A unit
## marked by Thermite Tag (revealed_until) is seen by every enemy team until
## then. Ask through Game.can_see / Game.visible_enemies_of.
## Kept separate from rendering (core/fog_overlay.gd) so a server can run it.

## Per team: instance id -> true for each enemy unit that team sees.
var _seen: Array = [{}, {}, {}]
## Per team: until this match time every enemy is visible (Relay Sweep),
## stealthed wards excepted.
var reveal_all_until := [0.0, 0.0, 0.0]
## Per team: until this match time enemy wards are visible (Relay Sweep).
var reveal_wards_until := [0.0, 0.0, 0.0]
## Counts rebuilds, so Game.visible_enemies_of knows when its cached lists
## are out of date. Unique across Vision nodes (a new match never reuses one).
var serial := 0
static var _rebuilds := 0
## Grid cell size in meters for finding nearby sight sources. Any size works;
## about the largest sight radius keeps the search to a few cells.
const CELL := 16.0


func _ready() -> void:
	# After units have moved this frame, before the camera and fog overlay.
	process_priority = 50


func _process(_delta: float) -> void:
	rebuild()


func rebuild() -> void:
	_rebuilds += 1
	serial = _rebuilds
	# Sight sources per team, packed into arrays and bucketed by grid cell so
	# each unit only checks the sources in nearby cells, not every source.
	var grids: Array = [{}, {}, {}]
	var pos: Array = [PackedVector2Array(), PackedVector2Array(), PackedVector2Array()]
	var sight: Array = [PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array()]
	var size: Array = [PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array()]
	var true_sight: Array = [PackedByteArray(), PackedByteArray(), PackedByteArray()]
	var max_sight := [0.0, 0.0, 0.0]
	for u in Game.units:
		if is_instance_valid(u) and u.alive and u.reveals_fog() and u.team >= 0 and u.team < pos.size():
			var t: int = u.team
			var p := Vector2(u.global_position.x, u.global_position.z)
			var cell := _cell_key(floori(p.x / CELL), floori(p.y / CELL))
			var bucket: PackedInt32Array = grids[t].get(cell, PackedInt32Array())
			bucket.append(pos[t].size())
			grids[t][cell] = bucket
			pos[t].append(p)
			var reach: float = u.effective_sight()
			sight[t].append(reach)
			size[t].append(u.radius)
			true_sight[t].append(1 if u.true_sight else 0)
			max_sight[t] = maxf(max_sight[t], reach)
	var seen: Array = [{}, {}, {}]
	for u in Game.units:
		if not is_instance_valid(u) or not u.alive:
			continue
		var p := Vector2(u.global_position.x, u.global_position.z)
		for t in Game.teams():
			if t == u.team:
				continue
			if u.is_structure or u.revealed_until > Game.match_time or _swept(u, t) \
					or _spotted(u, p, grids[t], pos[t], sight[t], size[t], true_sight[t], max_sight[t]):
				seen[t][u.get_instance_id()] = true
	_seen = seen


static func _cell_key(cx: int, cz: int) -> int:
	return cx * 65536 + cz


func _swept(u, t: int) -> bool:
	if u.stealthed:
		return Game.match_time < reveal_wards_until[t]
	return Game.match_time < reveal_all_until[t]


## True if one of a team's sight sources sees `u` (at ground point `p`):
## within the source's sight_radius plus u's radius, or for a stealthed unit
## within its reveal_radius unless the source has true sight.
func _spotted(u, p: Vector2, grid: Dictionary, pos: PackedVector2Array, sight: PackedFloat32Array,
		size: PackedFloat32Array, true_sight: PackedByteArray, max_sight: float) -> bool:
	if pos.is_empty():
		return false
	var radius: float = u.radius
	var stealthed: bool = u.stealthed
	var reveal: float = u.reveal_radius
	var r := ceili((max_sight + radius) / CELL)
	var cx := floori(p.x / CELL)
	var cz := floori(p.y / CELL)
	for x in range(cx - r, cx + r + 1):
		for z in range(cz - r, cz + r + 1):
			var cell := _cell_key(x, z)
			if not grid.has(cell):
				continue
			for i in grid[cell]:
				var reach: float = sight[i] + radius
				if stealthed and true_sight[i] == 0:
					reach = minf(reach, reveal + size[i] + radius)
				if pos[i].distance_squared_to(p) <= reach * reach:
					return true
	return false


func is_visible_to(team: int, u) -> bool:
	if u.team == team:
		return true
	return _seen[team].has(u.get_instance_id())


## Units on `team` that currently reveal the fog (for drawing it).
func sight_sources(team: int) -> Array:
	var out := []
	for u in Game.units:
		if is_instance_valid(u) and u.alive and u.team == team and u.reveals_fog():
			out.append(u)
	return out
