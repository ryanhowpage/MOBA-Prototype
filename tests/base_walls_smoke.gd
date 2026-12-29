extends Node
## The walled bases on Relay Prime, The Delta and The Spire
## (map/base_walls.gd): the bases sit inside their walls, each lane's last
## tower stands in the middle of an opening with room to pass both sides,
## the walls block walking (units path round through the openings) and are
## in Game.walls (so they block sight), minions and bots get out through the
## chokes, the gates stand just inside and turn the other team's minions
## super, and the lane plating is one ribbon per lane from gate to gate with
## nothing left over at the old base spots.
##   godot --headless --path . res://tests/base_walls_smoke.tscn

const SPEED := 6.0
## Clear walkway wanted each side of a tower in its opening.
const CLEAR := 4.4

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	for map in ["prime", "delta", "spire"]:
		await _map(map)
	Engine.time_scale = 1.0
	var setup: MatchSetup = load("res://data/match_setup.tres")
	setup.mode = MatchSetup.Mode.CLASSIC
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _wait(game_seconds: float) -> void:
	await get_tree().create_timer(game_seconds / Engine.time_scale, true, false, true).timeout


func _load(map: String) -> bool:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	setup.mode = MatchSetup.Mode.THREE_TEAMS if map == "delta" else MatchSetup.Mode.CLASSIC
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 3 if map == "spire" else 5
	Engine.time_scale = 1.0
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(6)
	var want := {"prime": MatchSetup.MAP_PRIME, "delta": MatchSetup.MAP_DELTA, "spire": MatchSetup.MAP_SPIRE}
	return Game.player != null and Game.map_id == want[map]


## Each team's base center and wall radius (The Spire: the wall is straight,
## radius 0).
func _bases(map: String) -> Dictionary:
	var out := {}
	if map == "spire":
		for t in [Game.TEAM_BLUE, Game.TEAM_RED]:
			out[t] = [Game.map_info[t]["core"].global_position, 0.0]
		return out
	var layout = Game.map_info["layout"]
	for t in Game.team_count:
		out[t] = [layout.world(layout.base_center(), t), layout.base_wall_radius]
	return out


func _map(map: String) -> void:
	print("\n== %s" % map)
	var ok := await _load(map)
	_check(ok, "%s loads" % map)
	if not ok:
		return
	for n in get_tree().root.find_children("*", "BotAI", true, false):
		n.process_mode = Node.PROCESS_MODE_DISABLED
	if map == "prime":
		_check_block_face(map, Vector2(-50.39626, 0.10841), Vector2(-47.98374, 1.89159))
	elif map == "delta":
		_check_block_face(map, Vector2(-41.22232, 26.70184), Vector2(-43.09064, 29.04905))
	var bases := _bases(map)
	_walls_in_place(map, bases)
	_bases_inside(map, bases)
	_openings(map, bases)
	_lane_plating(map, bases)
	_brush_clear(map, bases)
	_mid_brush_flush(map)
	_side_brush_flush(map)
	_no_pocket(map, bases)
	_tier2_midpoint(map)
	_prime_lanes_out(map)
	_camp_kinds(map)
	await _blocks_walking(map, bases)
	await _waves_and_gates(map)


## These rays graze a visible jungle corner without crossing its unpadded outline.
func _check_block_face(map: String, start: Vector2, end: Vector2) -> void:
	var sight := SightBlockers.current()
	var dir := start.direction_to(end)
	var reach := start.distance_to(end)
	_check(sight.blocked(start, end) and sight.blocked(end, start), "%s: the drawn corner blocks sight both ways" % map)
	var hit := sight.cast(start, dir, reach)
	_check(hit > 0.01 and hit < reach, "%s: ward preview ray stops at the drawn face" % map)
	var face := start + dir * hit
	_check(sight.can_see_point(start, face - dir * 0.01, 0.4), "%s: a Voyager at the open side of the face stays visible" % map)
	var inside := face + dir * 0.01
	_check(is_zero_approx(BotAI._sight_area(sight, Vector3(inside.x, 0, inside.y), 5.0)), "%s: bots reject a ward inside the drawn corner" % map)


## The base walls are in the map's one LaneWalls, thick enough for the fog.
func _walls_in_place(map: String, bases: Dictionary) -> void:
	_check(Game.walls != null, "%s: Game.walls exists" % map)
	if Game.walls == null:
		return
	_check(Game.walls.half * 2.0 >= 0.5, "%s: walls are %.1f m thick (the fog of war needs 0.5)" % [map, Game.walls.half * 2.0])
	var on_ring := 0
	for s in Game.walls.segments:
		var a := Vector3(s.x, 0, s.y)
		var b := Vector3(s.z, 0, s.w)
		for t in bases:
			var c: Vector3 = bases[t][0]
			var r: float = bases[t][1]
			if map == "spire":
				if absf(absf(a.x) - LaneMap.INNER_X) < 0.01 and absf(absf(b.x) - LaneMap.INNER_X) < 0.01:
					on_ring += 1
			elif absf(Game.flat_dist(a, c) - r) < 0.05 and absf(Game.flat_dist(b, c) - r) < 0.05:
				on_ring += 1
	_check(on_ring >= bases.size() * 2, "%s: %d base wall pieces are in Game.walls" % [map, on_ring])
	_check(get_tree().root.find_child("BaseWalls", true, false) != null, "%s: the base walls are drawn" % map)


## Fountains, cores and core towers stand inside their walls, and the deck's
## plaza sits on the walled base.
func _bases_inside(map: String, bases: Dictionary) -> void:
	var ok := true
	for t in bases:
		var info: Dictionary = Game.map_info[t]
		var c: Vector3 = bases[t][0]
		var r: float = bases[t][1]
		var pts: Array = [info["core"].global_position]
		for ct in info["core_towers"]:
			pts.append(ct.global_position)
		var f: Vector3 = info["fountain"]
		if map == "spire":
			if absf(f.x) - Champion.FOUNTAIN_RADIUS < LaneMap.INNER_X or absf(f.x) + Champion.FOUNTAIN_RADIUS > Game.map_half.x + Terrain.RIM_INSET:
				ok = false
			for p in pts:
				if absf(p.x) <= LaneMap.INNER_X:
					ok = false
		else:
			if Game.flat_dist(f, c) + Champion.FOUNTAIN_RADIUS > r:
				ok = false
				print("  team %d fountain pad reaches %.1f m (wall at %.1f)" % [t, Game.flat_dist(f, c) + Champion.FOUNTAIN_RADIUS, r])
			for p in pts:
				if Game.flat_dist(p, c) > r - 2.0:
					ok = false
		if Game.flat_dist(Game.inside_bounds(f, Champion.FOUNTAIN_RADIUS * 0.5), f) > 0.01:
			ok = false
			print("  team %d fountain off the deck" % t)
	_check(ok, "%s: every fountain pad, core and core tower is inside its base wall and on the deck" % map)


## Each lane's last tower stands in an opening with CLEAR m to the wall on
## both sides, and nothing else in the way.
func _openings(map: String, bases: Dictionary) -> void:
	var worst := INF
	var count := 0
	for lane in Game.lanes:
		for t in bases:
			if not lane.has_team(t):
				continue
			var st: Array = lane.structures[t]
			var tower = st[st.size() - 2]
			var p: Vector3 = tower.global_position
			var tp := Vector2(p.x, p.z)
			# Nearest base wall surface (not jungle block edges) to the tower's edge.
			for s in _base_segments(map, bases):
				var q := Geometry2D.get_closest_point_to_segment(tp, Vector2(s.x, s.y), Vector2(s.z, s.w))
				var gap: float = tp.distance_to(q) - Game.walls.half - LaneMap_tower_half()
				if tp.distance_to(q) < 12.0:
					worst = minf(worst, gap)
			count += 1
			# The tower is on the wall line (in the middle of its opening).
			if map != "spire":
				var c: Vector3 = bases[t][0]
				var r: float = bases[t][1]
				if absf(Game.flat_dist(p, c) - r) > 0.3:
					worst = -1.0
					print("  team %d %s tower is %.1f m from the wall circle" % [t, lane.name, Game.flat_dist(p, c) - r])
	_check(count > 0 and worst >= CLEAR, "%s: each of %d lane towers stands in its opening with %.1f m clear to the wall" % [map, count, worst])


func LaneMap_tower_half() -> float:
	return 1.5


## One LaneStrip per lane, starting just inside each base's opening (no old
## lane plating left at the old base spots), and the plaza on the deck is
## centered on the walled base.
func _lane_plating(map: String, bases: Dictionary) -> void:
	if map == "spire":
		return
	var strips := get_tree().root.find_children("LaneStrip*", "MeshInstance3D", true, false)
	_check(strips.size() == Game.lanes.size(), "%s: exactly one lane strip per lane (%d strips, %d lanes)" % [map, strips.size(), Game.lanes.size()])
	# No strip reaches the old base spots deep inside the new bases: every
	# strip vertex is outside the inner part of each base.
	var deep := 0
	for s in strips:
		var mesh: Mesh = (s as MeshInstance3D).mesh
		var arr: Array = mesh.surface_get_arrays(0)
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		for v in verts:
			for t in bases:
				var c: Vector3 = bases[t][0]
				var r: float = bases[t][1]
				if Game.flat_dist(v, c) < r * 0.5:
					deep += 1
	_check(deep == 0, "%s: no lane plating inside the middle of any base (%d vertices)" % [map, deep])
	# The deck's plaza is on the walled base, not the old spot.
	var plaza_ok := false
	for mi in get_tree().root.find_children("*", "MeshInstance3D", true, false):
		var m = mi.material_override
		if m is ShaderMaterial and m.shader != null and m.shader.code.contains("plaza_radius") and m.get_shader_parameter("blue_base") != null:
			var bb: Vector2 = m.get_shader_parameter("blue_base")
			var c: Vector3 = bases[Game.TEAM_BLUE][0]
			var pr: float = m.get_shader_parameter("plaza_radius")
			plaza_ok = bb.distance_to(Vector2(c.x, c.z)) < 0.1 and absf(pr - bases[Game.TEAM_BLUE][1]) < 0.1
	_check(plaza_ok, "%s: the deck's base plaza is centered on the walled base and as wide as it" % map)


## The walls block walking: a straight line through one crosses it, a point
## on one is pushed off it, and a Voyager ordered from inside a base to just
## outside the wall walks round through an opening instead of through it.
func _blocks_walking(map: String, bases: Dictionary) -> void:
	var c: Vector3 = bases[Game.TEAM_BLUE][0]
	var r: float = bases[Game.TEAM_BLUE][1]
	# A wall piece away from the openings: the middle of the segment farthest
	# from every lane tower.
	var best := -1.0
	var mid := Vector3.ZERO
	var nrm := Vector3.ZERO
	for s in Game.walls.segments:
		var a := Vector3(s.x, 0, s.y)
		var b := Vector3(s.z, 0, s.w)
		var m := (a + b) * 0.5
		var mine := (map == "spire" and a.x < 0.0 and absf(a.x + LaneMap.INNER_X) < 0.01) or (map != "spire" and absf(Game.flat_dist(m, c) - r) < 0.2)
		if not mine:
			continue
		var far := INF
		for lane in Game.lanes:
			if lane.has_team(Game.TEAM_BLUE):
				var st: Array = lane.structures[Game.TEAM_BLUE]
				far = minf(far, Game.flat_dist(st[st.size() - 2].global_position, m))
		# Both test points (3 m either side) well on the deck.
		var d := b - a
		var n := Vector3(-d.z, 0, d.x).normalized()
		var off := false
		for q in [m + n * 3.5, m - n * 3.5]:
			if Game.flat_dist(Game.inside_bounds(q, 1.5), q) > 0.01:
				off = true
		if off:
			continue
		if far > best:
			best = far
			mid = m
			nrm = n
	# Inward normal: toward the base.
	var inside_dir := (c - mid).normalized() if map != "spire" else Vector3(-1, 0, 0)
	if nrm.dot(inside_dir) < 0.0:
		nrm = -nrm
	var p_in := mid + nrm * 3.0
	var p_out := mid - nrm * 3.0
	_check(best > 0.0 and Game.walls.crosses(Vector2(p_in.x, p_in.z), Vector2(p_out.x, p_out.z)), "%s: walking straight out of the base at %s crosses the wall" % [map, mid])
	var pushed: Vector3 = Game.walls.push_out(mid, 0.5, p_in)
	_check(Game.flat_dist(pushed, mid) >= Game.walls.half + 0.45, "%s: a unit on the wall is pushed off it (%.2f m)" % [map, Game.flat_dist(pushed, mid)])
	# Walk from inside to outside: never through the wall, arrives via an opening.
	var me: Champion = Game.player
	me.global_position = p_in
	me._last_pos = p_in
	me.order_move(p_out)
	Engine.time_scale = SPEED
	var crossed := false
	var prev := me.global_position
	var t := 0.0
	while t < 40.0 and Game.flat_dist(me.global_position, p_out) > 1.0:
		await _wait(0.25)
		t += 0.25
		var now := me.global_position
		# Never jumps across the wall piece's line next to it.
		if Game.walls.crosses(Vector2(prev.x, prev.z), Vector2(now.x, now.z)) and Game.flat_dist(now, mid) < 4.0:
			crossed = true
		prev = now
	Engine.time_scale = 1.0
	_check(not crossed, "%s: a Voyager never walks through the wall" % map)
	_check(Game.flat_dist(me.global_position, p_out) <= 1.5, "%s: and reaches the far side through an opening (%.0f s)" % [map, t])


## Minions walk out through the chokes; bots leave the base; killing a lane's
## last tower and then its gate turns the other team's minions on that lane
## super.
func _waves_and_gates(map: String) -> void:
	var gates: Array = Game.map_info[Game.TEAM_BLUE].get("gates", [])
	_check(not gates.is_empty() and gates[0] is LaneGate, "%s: blue has %d gate(s)" % [map, gates.size()])
	if gates.is_empty():
		return
	# Each gate stands on its lane about 6 m inside the opening.
	var ok := true
	for g in gates:
		var lane: Lane = g.lane
		var st: Array = lane.structures[Game.TEAM_BLUE]
		var tower = st[st.size() - 2]
		var dg: float = lane.team_progress(Game.TEAM_BLUE, g.global_position)
		var dt: float = lane.team_progress(Game.TEAM_BLUE, tower.global_position)
		if absf((dt - dg) - 6.0) > 0.6:
			ok = false
			print("  %s gate %.1f m inside the tower" % [lane.name, dt - dg])
	_check(ok, "%s: every gate stands 6 m inside its choke, behind the lane tower" % map)
	# Waves: let bots play and minions walk.
	for n in get_tree().root.find_children("*", "BotAI", true, false):
		n.process_mode = Node.PROCESS_MODE_INHERIT
	Engine.time_scale = SPEED
	await _wait(28.0)
	var out_count := 0
	var total := 0
	for u in Game.units:
		if u is Minion and is_instance_valid(u) and u.alive and u.lane != null:
			total += 1
			var st: Array = u.lane.structures[u.team]
			var dt: float = u.lane.team_progress(u.team, st[st.size() - 2].global_position)
			if u.lane.team_progress(u.team, u.global_position) > dt + 3.0:
				out_count += 1
	_check(total > 0 and out_count >= total / 2, "%s: minions walked out through the chokes (%d of %d past their tower)" % [map, out_count, total])
	var bots_out := 0
	var bots := 0
	for u in Game.units:
		if u is Champion and u != Game.player and u.alive:
			bots += 1
			var c: Vector3 = _bases(map)[u.team][0]
			var r: float = _bases(map)[u.team][1]
			var outside := absf(u.global_position.x) < LaneMap.INNER_X if map == "spire" else Game.flat_dist(u.global_position, c) > r
			if outside:
				bots_out += 1
	_check(bots > 0 and bots_out >= bots * 0.7, "%s: bots left their bases (%d of %d outside the walls)" % [map, bots_out, bots])
	# Gate: kill blue's lane tower then the gate; red's minions on that lane
	# come out super.
	var g: LaneGate = gates[0]
	var lane: Lane = g.lane
	var st2: Array = lane.structures[Game.TEAM_BLUE]
	for i in st2.size() - 1:
		if st2[i].alive:
			st2[i].take_damage(1e9, null, Unit.DMG_TRUE)
	await _frames(2)
	g.take_damage(1e9, null, Unit.DMG_TRUE)
	await _frames(2)
	_check(lane.gate_down[Game.TEAM_BLUE], "%s: the gate falls once the lane's towers are down" % map)
	var main := get_tree().current_scene
	var before := Game.units.size()
	main._spawn_minion("melee", lane.enemy_of(Game.TEAM_BLUE), Game.lanes.find(lane))
	var super_ok := false
	for i in range(before, Game.units.size()):
		var u = Game.units[i]
		if u is Minion and u.team == lane.enemy_of(Game.TEAM_BLUE) and u.get("is_super") == true:
			super_ok = true
	_check(super_ok, "%s: with blue's gate down, the other team's minions on that lane are super" % map)
	Engine.time_scale = 1.0


## The base wall pieces among Game.walls.segments.
func _base_segments(map: String, bases: Dictionary) -> Array:
	var out := []
	for s in Game.walls.segments:
		var a := Vector3(s.x, 0, s.y)
		var b := Vector3(s.z, 0, s.w)
		for t in bases:
			var c: Vector3 = bases[t][0]
			var r: float = bases[t][1]
			if map == "spire":
				if absf(absf(a.x) - LaneMap.INNER_X) < 0.01 and absf(absf(b.x) - LaneMap.INNER_X) < 0.01:
					out.append(s)
					break
			elif absf(Game.flat_dist(a, c) - r) < 0.05 and absf(Game.flat_dist(b, c) - r) < 0.05:
				out.append(s)
				break
	return out


## No brush (Game.clouds) inside a base wall or off the deck.
## How far past a lane's edge the river counts as its mouth (_brush_clear).
const RIVER_MOUTH := 6.0


func _brush_clear(map: String, bases: Dictionary) -> void:
	var bad := 0
	for poly in Game.clouds:
		for v in poly:
			var p := Vector3(v.x, 0, v.y)
			if Game.flat_dist(Game.inside_bounds(p, 0.0), p) > 0.01:
				bad += 1
			for t in bases:
				var c: Vector3 = bases[t][0]
				var r: float = bases[t][1]
				if map == "spire":
					# Flush with the wall's face at most.
					if absf(p.x) > LaneMap.INNER_X - BaseWalls.THICKNESS * 0.5 + 0.01:
						bad += 1
				elif Game.flat_dist(p, c) < r + 0.5:
					bad += 1
	_check(not Game.clouds.is_empty() and bad == 0, "%s: all %d brush patches are on the deck and outside the base walls" % [map, Game.clouds.size()])
	# Brush stays off the lane plating and (Relay Prime) out of the river
	# where it meets a lane, so nobody standing on a lane or in a river mouth
	# goes invisible. Brush out in the river (away from lanes) is on purpose,
	# and so are the strips across the river (MapLayout.river_clouds): by the
	# mid crossing, and just before each side lane's corner.
	# Edges are sampled every 0.5 m, so a patch can't cross a lane between
	# its corners.
	var on_lane := 0
	var river_half := -1.0
	var strips := []
	if map == "prime":
		var layout: MapLayout = Game.map_info["layout"]
		river_half = layout.river_width * 0.5
		for poly in layout.river_clouds:
			strips.append(poly)
			strips.append(PackedVector2Array(Array(poly).map(func(v: Vector2) -> Vector2: return -v)))
	for poly in Game.clouds:
		for i in poly.size():
			var a: Vector2 = poly[i]
			var b: Vector2 = poly[(i + 1) % poly.size()]
			var n := int(ceil(a.distance_to(b) / 0.5))
			for k in n + 1:
				var q := a.lerp(b, float(k) / maxf(n, 1))
				var p := Vector3(q.x, 0, q.y)
				var near_lane := false
				for l in Game.lanes:
					var d: float = l.distance_to(p)
					if d < l.width * 0.5:
						on_lane += 1
						print("  %s: brush at %s is on the %s lane" % [map, p, l.name])
					# The mid crossing's mouths may hold jungle brush too.
					if l.name != "Middle":
						near_lane = near_lane or d < l.width * 0.5 + RIVER_MOUTH
				if river_half > 0.0 and not strips.has(poly) and near_lane and absf(q.x - q.y) * 0.70710678 < river_half:
					on_lane += 1
					print("  %s: brush at %s is in a river mouth" % [map, p])
	_check(on_lane == 0, "%s: no brush patch reaches onto a lane%s" % [map, " or a river mouth" if river_half > 0.0 else ""])


## Relay Prime's jungle brush in blue's west quarter (the other quarters are
## copies): the three side lane openings are filled from wall to wall, and the
## river patch lies along its wall.
func _side_brush_flush(map: String) -> void:
	if map != "prime":
		return
	var layout: MapLayout = Game.map_info["layout"]
	var walls := Terrain.drawn_blocks(Terrain.mirrored_blocks(layout), layout.wall_thickness * 0.5)
	var in_wall := func(p: Vector2) -> bool:
		return walls.any(func(w: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(p, w))
	var gaps := 0
	for i in 4:
		# Every edge that should lie in a wall: both ends of an opening's
		# patch (edges 0 and 2), or the river patch's wall side (edge 0).
		var poly := layout.clouds[i]
		for e in ([0, 2] if i < 3 else [0]):
			for k in 21:
				var p: Vector2 = poly[e].lerp(poly[e + 1], k / 20.0)
				if not in_wall.call(p):
					gaps += 1
					print("  %s: the edge of brush patch %d is open at %s" % [map, i, p])
	_check(gaps == 0, "%s: the side lane and river brush reaches its walls" % map)


## Relay Prime: every brush patch by the middle lane fills its opening, and so
## do the strips across the river before the side lanes' corners. Going along
## the middle lane's direction from the patch's middle, at every depth, the
## brush only ends inside a wall, so there is no open strip between the two.
func _mid_brush_flush(map: String) -> void:
	if map != "prime":
		return
	var layout: MapLayout = Game.map_info["layout"]
	var walls := Terrain.drawn_blocks(Terrain.mirrored_blocks(layout), layout.wall_thickness * 0.5)
	var along := Vector2(1, -1).normalized()  # The middle lane's direction.
	var off := Vector2(1, 1).normalized()
	var patches := 0
	var gaps := 0
	for poly in Game.clouds:
		var near := INF
		var far := 0.0
		var mid := 0.0
		for v in poly:
			near = minf(near, absf(v.dot(off)))
			far = maxf(far, absf(v.dot(off)))
			mid += v.dot(along) / poly.size()
		if near > 9.0 and not (near > 70.0 and absf(mid) < 1.0):
			continue
		patches += 1
		var side := signf(poly[0].dot(off))
		var depth := near + 0.45  # Past the walls' rounded corners.
		while depth < far:
			for dir in [-1.0, 1.0]:
				var p: Vector2 = along * mid + off * side * depth
				while Geometry2D.is_point_in_polygon(p, poly):
					p += along * dir * 0.05
				if not walls.any(func(w: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(p, w)):
					gaps += 1
					print("  %s: open ground beside the brush at %s" % [map, p])
			depth += 0.25
	_check(patches == 8 and gaps == 0, "%s: all %d mid lane and river brush patches reach the walls on both sides" % [map, patches])


## Behind each base (toward the deck's corner) the wall leaves no walled-off
## pocket: the way from the base to the corner is open.
func _no_pocket(map: String, bases: Dictionary) -> void:
	if map == "spire":
		return
	var ok := true
	for t in bases:
		var c: Vector3 = bases[t][0]
		var r: float = bases[t][1]
		var corner := Game.inside_bounds(c + c.normalized() * (r + 30.0), 2.0)
		if Game.walls.crosses(Vector2(c.x, c.z), Vector2(corner.x, corner.z)):
			ok = false
			print("  team %d: a wall stands between the base and the corner at %s" % [t, corner])
	_check(ok, "%s: no wall pocket behind any base" % map)


## Every lane with three towers: the middle one stands halfway along the lane
## between the outer and the inner (base) tower.
func _tier2_midpoint(map: String) -> void:
	var checked := 0
	var worst := 0.0
	for lane in Game.lanes:
		for t in Game.team_count:
			if not lane.has_team(t):
				continue
			var towers: Array = []
			for u in lane.structures[t]:
				if u is Tower:
					towers.append(u)
			if towers.size() < 3:
				continue
			var d0: float = lane.team_progress(t, towers[0].global_position)
			var d1: float = lane.team_progress(t, towers[1].global_position)
			var d2: float = lane.team_progress(t, towers[towers.size() - 1].global_position)
			worst = maxf(worst, absf(d1 - (d0 + d2) * 0.5))
			checked += 1
	if checked == 0:
		print("  %s: no lane has a tier 2 tower" % map)
		return
	_check(worst <= 0.5, "%s: every tier 2 tower is halfway between tier 1 and tier 3 along its lane (%d checked, worst %.2f m off)" % [map, checked, worst])


## Relay Prime: the side lanes run along the rim outside the bases, at most EDGE m
## of deck outside them, and the six
## outer-strip camps are where the layout puts them, clear of blocks.
const EDGE := 0.7
func _prime_lanes_out(map: String) -> void:
	if map != "prime":
		return
	var layout: MapLayout = Game.map_info["layout"]
	var worst := 0.0
	for i in [0, 2]:
		var lane: Lane = Game.lanes[i]
		for s in range(0, int(lane.length()), 2):
			var p := lane.point_at(float(s))
			var inside_base := false
			for t in [Game.TEAM_BLUE, Game.TEAM_RED]:
				if Game.flat_dist(p, layout.world(layout.base_center(), t)) < layout.base_wall_radius + 4.0:
					inside_base = true
			if inside_base:
				continue
			# Distance from the lane's outer edge to the map edge.
			var d := _bounds_dist(Vector2(p.x, p.z)) - lane.width * 0.5
			worst = maxf(worst, d)
	_check(worst <= EDGE + 0.3, "prime: the side lanes keep %.1f m of deck outside them at most (wanted %.1f)" % [worst, EDGE])
	var n := layout.extra_camps.size()
	var found := 0
	for camp in Game.map_info.get("camps", []):
		for k in n:
			for t in [Game.TEAM_BLUE, Game.TEAM_RED]:
				if Game.flat_dist(camp.global_position, layout.world(layout.extra_camps[k], t)) < 0.1 and camp.data == layout.extra_camp_data[k]:
					found += 1
					var cp: Vector3 = camp.global_position
					if Game.walls.block_at(Vector2(cp.x, cp.z)) >= 0:
						found -= 100
	_check(n == 3 and found == 6, "prime: the 6 outer-strip camps stand where the layout puts them, outside every block (%d)" % found)


func _bounds_dist(p: Vector2) -> float:
	var b: PackedVector2Array = Game.map_bounds
	var area := 0.0
	for i in b.size():
		area += b[i].cross(b[(i + 1) % b.size()])
	var best := INF
	for i in b.size():
		var a := b[i]
		var e := b[(i + 1) % b.size()] - a
		var n := Vector2(-e.y, e.x).normalized() if area > 0.0 else Vector2(e.y, -e.x).normalized()
		best = minf(best, n.dot(p - a))
	return best


## Every camp knows its kind without its data (online clients drop `data`).
func _camp_kinds(map: String) -> void:
	var camps: Array = Game.map_info.get("camps", [])
	var ok := not camps.is_empty() or map == "spire"
	for c in camps:
		if c.kind_id == "" or (c.data != null and c.kind_id != c.data.model_id):
			ok = false
	_check(ok, "%s: every camp has its kind_id (%d camps)" % [map, camps.size()])
