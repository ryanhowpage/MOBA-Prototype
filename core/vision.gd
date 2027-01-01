class_name Vision
extends Node
## Fog of war, on the simulation side. Every frame it works out which enemy
## units each team can see: anything within sight_radius of one of the
## team's living units (champions, minions, towers, cores, wards) with a clear
## line between them. Lane walls, jungle blocks and rocks block that line
## (core/sight_blockers.gd), and a unit standing in a static cloud is hidden
## from enemies outside it unless they touch it (SightBlockers.CLOUD_TOUCH)
## or have true sight. Attacking or casting from a cloud gives that away for
## a moment (Unit.cloud_exposed_until). Structures are always visible, and
## their own sight is a full circle that ignores terrain and clouds. Stealthed units are only seen
## within their reveal_radius, except by a source with true_sight (Null Buoy,
## the sweep probes); one with reveal_radius 0 (wards) only by true sight. A blinded unit (Unit.blind_time) reveals nothing; a sight
## capped one (Unit.sight_cap_time) sees only Unit.effective_sight(). A unit
## marked by Thermite Tag (Unit.reveal_to) is seen by the team that marked
## it until then. A concealing VisionDome (Mirage's Oasis) hides its team's units
## inside it from enemy teams with no sight source inside it. Ask through
## Game.can_see / Game.visible_enemies_of.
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
## This match's sight blockers, or null on a map with none (the single lane).
var _blk: SightBlockers = null
## Per team: this frame's packed sight sources (grid, pos, sight, size,
## true_sight, flat, scloud, max_sight), kept for point_seen.
var _src: Array = [{}, {}, {}]
## Grid cell size in meters for finding nearby sight sources. Any size works;
## about the largest sight radius keeps the search to a few cells.
const CELL := 16.0
## The C++ side (VisionKernel, native/), which finds who sees whom and keeps
## this frame's sight sources itself, or null to do it here in GDScript.
var native = NativeWalk.make(&"VisionKernel")
# VisionKernel.Flag
const SOURCE := 1
const TRUE_SIGHT := 2
const STRUCTURE := 4
const STEALTHED := 8
const EXPOSED := 16


func _ready() -> void:
	# After units have moved this frame, before the camera and fog overlay.
	process_priority = 50


func _process(_delta: float) -> void:
	rebuild()


func rebuild() -> void:
	_rebuilds += 1
	serial = _rebuilds
	if native != null and (SightBlockers.current().is_empty() or SightBlockers.current().native != null):
		_rebuild_native()
		return
	# Sight sources per team, packed into arrays and bucketed by grid cell so
	# each unit only checks the sources in nearby cells, not every source.
	var grids: Array = [{}, {}, {}]
	var pos: Array = [PackedVector2Array(), PackedVector2Array(), PackedVector2Array()]
	var sight: Array = [PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array()]
	var size: Array = [PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array()]
	var true_sight: Array = [PackedByteArray(), PackedByteArray(), PackedByteArray()]
	var max_sight := [0.0, 0.0, 0.0]
	var flat: Array = [PackedByteArray(), PackedByteArray(), PackedByteArray()]
	var scloud: Array = [PackedInt32Array(), PackedInt32Array(), PackedInt32Array()]
	var blk := SightBlockers.current()
	var has_clouds := not blk.clouds.is_empty()
	_blk = blk if not blk.is_empty() else null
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
			flat[t].append(1 if u.is_structure else 0)
			scloud[t].append(blk.cloud_at(p) if has_clouds else -1)
			max_sight[t] = maxf(max_sight[t], reach)
	for t in pos.size():
		_src[t] = {"grid": grids[t], "pos": pos[t], "sight": sight[t], "size": size[t],
			"true_sight": true_sight[t], "flat": flat[t], "scloud": scloud[t], "max_sight": max_sight[t]}
	var active_teams := Game.teams()
	var seen: Array = [{}, {}, {}]
	for u in Game.units:
		if not is_instance_valid(u) or not u.alive:
			continue
		var p := Vector2(u.global_position.x, u.global_position.z)
		var cloud := -1
		if has_clouds and not u.is_structure and u.cloud_exposed_until <= Game.match_time:
			cloud = blk.cloud_at(p)
		for t in active_teams:
			if t == u.team:
				continue
			if (not u.stealthed and cloud == -1 and PrismKoiCamp.beacon_sees(t, p)) or u.is_structure or u.is_revealed_to(t) or _swept(u, t) \
					or _spotted(u.radius, u.stealthed, u.reveal_radius, p, cloud, grids[t], pos[t], sight[t], size[t], true_sight[t], flat[t], scloud[t], max_sight[t]):
				seen[t][u.get_instance_id()] = true
	# Mirage's Oasis: allies inside are hidden from enemies outside it.
	VisionDome.filter_seen(seen, _src)
	_seen = seen


## rebuild() with the add-on: gather every living unit, let C++ compare them.
func _rebuild_native() -> void:
	var blk := SightBlockers.current()
	_blk = blk if not blk.is_empty() else null
	var now: float = Game.match_time
	var teams := Game.teams()
	var team_bits := 0
	for t in teams:
		team_bits |= 1 << t
	# Beacons and sweeps are rare: units are only asked about them while one runs.
	var beacon := 0  # one bit for each team that has one
	for camp in Game.map_info.get("koi", []):
		if is_instance_valid(camp) and now < camp.beacon_until and Game.is_team(camp.owner_team):
			beacon |= 1 << camp.owner_team
	var swept := false
	for t in teams:
		if now < reveal_all_until[t] or now < reveal_wards_until[t]:
			swept = true
	var ids := PackedInt64Array()
	var unit_teams := PackedInt32Array()
	var positions := PackedVector2Array()
	var radii := PackedFloat64Array()
	var sights := PackedFloat64Array()
	var reveals := PackedFloat64Array()
	var flags := PackedByteArray()
	var forced := PackedByteArray()
	for u in Game.units:
		if not is_instance_valid(u) or not u.alive:
			continue
		var at: Vector3 = u.global_position
		var p := Vector2(at.x, at.z)
		var flag := 0
		if u.reveals_fog():
			flag = SOURCE
			sights.append(u.effective_sight())
			if u.true_sight:
				flag |= TRUE_SIGHT
		else:
			sights.append(0.0)
		if u.stealthed:
			flag |= STEALTHED
		if u.is_structure:
			flag |= STRUCTURE
		elif u.cloud_exposed_until > now:
			flag |= EXPOSED
		var sure := 0
		if beacon != 0 or swept or u.revealed_until > now:
			for t in teams:
				if u.is_revealed_to(t) or _swept(u, t) or (beacon & (1 << t) and not u.stealthed and PrismKoiCamp.beacon_sees(t, p) \
						and (_blk == null or flag & EXPOSED or _blk.cloud_at(p) == -1)):
					sure |= 1 << t
		ids.append(u.get_instance_id())
		unit_teams.append(u.team)
		positions.append(p)
		radii.append(u.radius)
		reveals.append(u.reveal_radius)
		flags.append(flag)
		forced.append(sure)
	var seen: Array = native.rebuild(_blk.native if _blk != null else null, ids, unit_teams, positions, radii, sights, reveals, flags, forced, team_bits)
	_keep_source_positions()
	VisionDome.filter_seen(seen, _src)
	_seen = seen


## While a concealing dome or a cloud stands, VisionDome needs the sight sources' positions.
func _keep_source_positions() -> void:
	if VisionDome.concealing.is_empty() and VisionDome.veils.is_empty():
		return
	for t in _src.size():
		_src[t] = {"pos": native.source_positions(t)}


static func _cell_key(cx: int, cz: int) -> int:
	return cx * 65536 + cz


func _swept(u, t: int) -> bool:
	if u.stealthed:
		return u.is_ward and Game.match_time < reveal_wards_until[t]
	return Game.match_time < reveal_all_until[t]


## True if one of a team's sight sources sees `u` (at ground point `p`, in
## cloud `cloud` or -1): within the source's sight_radius plus u's radius (or
## for a stealthed unit within its reveal_radius unless the source has true
## sight), and see_from says the line and the clouds allow it.
func _spotted(radius: float, stealthed: bool, reveal: float, p: Vector2, cloud: int, grid: Dictionary, pos: PackedVector2Array, sight: PackedFloat32Array,
		size: PackedFloat32Array, true_sight: PackedByteArray, flat: PackedByteArray, scloud: PackedInt32Array,
		max_sight: float) -> bool:
	if pos.is_empty():
		return false
	var r := ceili((max_sight + radius) / CELL)
	var cx := floori(p.x / CELL)
	var cz := floori(p.y / CELL)
	for x in range(cx - r, cx + r + 1):
		for z in range(cz - r, cz + r + 1):
			# _cell_key, written out: this runs for every unit and nearby cell.
			var cell = grid.get(x * 65536 + z)
			if cell == null:
				continue
			for i: int in cell:
				var reach := sight[i] + radius
				if stealthed and true_sight[i] == 0:
					# A reveal radius of 0 (Sensor Buoys): only true sight finds it.
					if reveal <= 0.0:
						continue
					reach = minf(reach, reveal + size[i] + radius)
				if pos[i].distance_squared_to(p) <= reach * reach \
						and see_from(pos[i], size[i], flat[i] == 1, true_sight[i] == 1, scloud[i], p, radius, cloud):
					return true
	return false


## The terrain and cloud part of sight, for a source already in range: a
## structure always sees; a unit in a cloud is only seen from the same cloud,
## by true sight, or within touching distance; otherwise the line from the
## source to the target must be clear of walls, blocks and rocks.
func see_from(from: Vector2, from_radius: float, structure: bool, sees_true: bool, from_cloud: int,
		to: Vector2, to_radius: float, to_cloud: int) -> bool:
	return clear_line(_blk, from, from_radius, structure, sees_true, from_cloud, to, to_radius, to_cloud)


static func clear_line(blockers: SightBlockers, from: Vector2, from_radius: float, structure: bool, sees_true: bool,
		from_cloud: int, to: Vector2, to_radius: float, to_cloud: int) -> bool:
	if structure or blockers == null:
		return true
	if to_cloud >= 0 and to_cloud != from_cloud and not sees_true:
		var touch := SightBlockers.CLOUD_TOUCH + from_radius + to_radius
		if from.distance_squared_to(to) > touch * touch:
			return false
	return not blockers.has_walls() or blockers.can_see_point(from, to, to_radius)


static func beacon_reveals(team: int, point: Vector2) -> bool:
	var r := Game.reactor()
	return r != null and r.rules != null and r.state == "reforming" and r.last_captor == team \
		and r.rules.reveal_radius > 0.0 and point.distance_to(Vector2(r.global_position.x, r.global_position.z)) <= r.rules.reveal_radius


## True if `team` sees the ground point `p` (a spot `radius` wide), by the
## same rules as units: a source in range, a clear line, and a point in a
## cloud only from that cloud, by true sight or within touching distance.
## The server uses it to decide which effect events (shots, zones, hits)
## a team's players are told about.
func point_seen(team: int, p: Vector2, radius := 0.0) -> bool:
	if team < 0 or team >= _src.size():
		return true
	if native != null:
		_keep_source_positions()
	for dome in VisionDome.concealing:
		if not is_instance_valid(dome) or dome.is_queued_for_deletion() or dome.team == team:
			continue
		var center := Vector2(dome.global_position.x, dome.global_position.z)
		var radius_squared: float = dome.radius * dome.radius
		if p.distance_squared_to(center) <= radius_squared and not VisionDome._has_source_inside(_src, team, center, radius_squared):
			return false
	if Game.match_time < reveal_all_until[team] or Vision.beacon_reveals(team, p):
		return true
	var src: Dictionary = _src[team]
	if src.is_empty() and native == null:
		return false
	var cloud := _blk.cloud_at(p) if _blk != null and not _blk.clouds.is_empty() else -1
	if cloud == -1 and PrismKoiCamp.beacon_sees(team, p):
		return true
	if native != null:
		return native.point_spotted(team, p, radius, cloud)
	return _spotted(radius, false, 0.0, p, cloud, src.grid, src.pos, src.sight, src.size, src.true_sight,
		src.flat, src.scloud, src.max_sight)


func is_visible_to(team: int, u) -> bool:
	if team < 0 or u.team == team:
		return true
	return not (u is Champion and u.hidden_in_peak_drop()) and _seen[team].has(u.get_instance_id())


## Instance ids of the units on other teams that `team` sees now, the dictionary
## behind is_visible_to, for loops over every unit. A Voyager in it can still be
## hidden (Champion.hidden_in_peak_drop). Read it only.
func seen_ids(team: int) -> Dictionary:
	return _seen[team]


## Units on `team` that currently reveal the fog (for drawing it).
func sight_sources(team: int) -> Array:
	var out := []
	for u in Game.units:
		if is_instance_valid(u) and u.alive and u.team == team and u.reveals_fog():
			out.append(u)
	return out
