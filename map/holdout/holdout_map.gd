class_name HoldoutMap
extends RefCounted
## Builds a Holdout map (co-op survival, core/holdout_match.gd) from its layout:
## the lanes enemies walk in on, the walls, the players' towers, gates and Core,
## the Reactor and the look. Everything that stands belongs to blue, the
## players' team; red only has places to land.

const WALL_THICKNESS := 0.8


static func v2(a) -> Vector2:
	return Vector2(a[0], a[1])


static func v3(a) -> Vector3:
	return Vector3(a[0], 0, a[1])


static func poly(a) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in a:
		out.append(v2(p))
	return out


static func polys(a) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	for p in a:
		out.append(poly(p))
	return out


## Builds `data`'s map under `parent` and returns its map_info (see
## LaneMap.build), with these on top: "cores" (every Core), "towers", "ruins",
## "landings" ([lane index, meters from the Core, place] each, in the order of
## HoldoutMapData.landing_from_wave) and "trick" (HoldoutTrick, the map's own part).
static func build(parent: Node3D, data: HoldoutMapData, reactor_rules: ReactorRules) -> Dictionary:
	var layout := data.layout()
	var box := Rect2(v2(layout.deck[0][0]), Vector2.ZERO)
	for ring in layout.deck:
		for p in ring:
			box = box.expand(v2(p))
	var half := ceilf(maxf(box.position.abs()[box.position.abs().max_axis_index()], box.end[box.end.max_axis_index()])) + 4.0
	Game.map_half = Vector2(half, half)
	Game.floor_size = Vector2(half, half) * 2.0 + Vector2(30, 30)
	Game.map_bounds = PackedVector2Array([Vector2(-half, -half), Vector2(half, -half), Vector2(half, half), Vector2(-half, half)])
	# A dash may not end beyond the rails.
	Game.map_floor = polys(layout.rails)
	Game.obstacles = PackedVector3Array()
	Game.clouds = []
	FogOverlay.tinted.clear()
	var info := {"camps": [], "pits": {"center": v3(layout.spawn), "radius": 6.0}}
	var lanes: Array = []
	for i in layout.lanes.size():
		var pts := PackedVector3Array()
		for p in layout.lanes[i]:
			pts.append(v3(p))
		lanes.append(Lane.new("Road" if layout.lanes.size() == 1 else "Way %d" % (i + 1), pts, layout.lane_w))
	Game.lanes = lanes
	info["lanes"] = lanes
	# The rails at the deck's edge keep everyone in; blocks are solid.
	var segs := PackedVector4Array()
	for ring in polys(layout.rails):
		for i in ring.size():
			var b := ring[(i + 1) % ring.size()]
			segs.append(Vector4(ring[i].x, ring[i].y, b.x, b.y))
	var root := Node3D.new()
	root.name = "Terrain"
	parent.add_child(root)
	var trick: HoldoutTrick = data.trick.new() if data.trick != null else HoldoutTrick.new()
	trick.name = "Trick"
	trick.map = data
	trick.setup(layout, segs, half)
	if Game.presentation:
		trick.draw(parent, root, layout)
	parent.add_child(trick)
	info["trick"] = trick
	_structures(parent, data, layout, info)
	var landings := []
	for i in layout.pads.size():
		landings.append([i, lanes[i].length(), v3(layout.pads[i])])
	for m in layout.get("mids", []):
		landings.append([int(m[0]), float(m[1]), lanes[int(m[0])].point_at(m[1])])
	info["landings"] = landings
	var nulls := []
	nulls.resize(maxi(3, lanes.size()))
	info[Game.TEAM_BLUE] = {"fountain": v3(layout.spawn), "core": info.cores[0], "core_towers": [], "gates": info.gates, "minion_spawns": nulls, "lanes": range(lanes.size())}
	# Red has no base: nothing to siege, no fountain, no waves of its own.
	info[Game.TEAM_RED] = {"core": null, "core_towers": [], "gates": [], "minion_spawns": nulls, "lanes": range(lanes.size())}
	var reactor := HoldoutReactor.new()
	reactor.setup(reactor_rules)
	reactor.places.assign(layout.reactors.map(func(p): return v3(p)))
	parent.add_child(reactor)
	reactor.global_position = reactor.places[0]
	info["reactor"] = reactor
	Game.map_info = info
	trick.built(info)
	return info


static func _structures(parent: Node3D, data: HoldoutMapData, layout: Dictionary, info: Dictionary) -> void:
	info["towers"] = []
	info["gates"] = []
	info["cores"] = []
	info["ruins"] = []
	for t in layout.towers:
		var tower := Tower.new()
		tower.configure(Game.TEAM_BLUE, int(t[2]))
		tower.position = v3(t)
		parent.add_child(tower)
		var lane: Lane = Game.nearest_lane(tower.position)
		lane.structures[Game.TEAM_BLUE].append(tower)
		info.towers.append(tower)
	for g in layout.gates:
		var gate := LaneGate.new()
		gate.configure(Game.TEAM_BLUE, data.gate_hp, data.gate_armor)
		gate.lane = Game.lanes[int(g[4])]
		gate.position = v3(g)
		parent.add_child(gate)
		gate.face_point(Vector3(g[2], 0, g[3]))
		gate.lane.structures[Game.TEAM_BLUE].append(gate)
		info.gates.append(gate)
	for c in layout.cores:
		var core := HoldoutCore.new()
		core.configure(Game.TEAM_BLUE)
		core.max_hp = data.core_hp
		core.hp = core.max_hp
		core.position = v3(c)
		parent.add_child(core)
		info.cores.append(core)
