class_name TriangleMap
extends RefCounted
## Builds the 3v3v3 map from a TriangleLayout (data/map/triangle.tres): an
## equilateral triangle with a base at each corner (blue bottom-left, red
## bottom-right, green top), one lane along each edge shared by the two bases
## at its ends, two towers and a gate per team on each of its two lanes, two
## core towers and a core per base, one jungle zone per team between its two
## lanes (three minor camps and a major camp) shaped by solid hull blocks and
## brush clouds like Relay Prime's jungle, the Relay Gate pit at the center
## and, on modes with Salvage drones, three drone pockets, one between each
## pair of jungles. A low rim runs round the deck and Game.map_bounds keeps
## everyone on it.
##
##   (-z is up on screen)        green
##                                 ●
##                  Green-Blue   ╱ G ╲   Red-Green
##                             ╱ ·   · ╲
##                           ╱  · gate ·  ╲
##                         ╱ B  ·     ·  R  ╲
##                    blue ●─────────────────● red
##                              Blue-Red
##   (B, R, G: jungle zones; ·: drone pockets)
##
## Returns map info and fills Game.lanes / Game.map_info, in the same shape as
## ThreeLaneMap, with these additions: map_info[team]["lanes"] lists the lane
## indexes the team plays (its own end first: [outgoing, incoming]);
## map_info[team]["minion_spawns"] is indexed by lane and holds null for the
## lane the team doesn't play; map_info["pits"]["pockets"] holds the three
## drone pockets (pocket i between team i's and team i + 1's jungles) and
## "pocket_order" the order packs visit them (clockwise on screen).

const PIT_GLOW := ThreeLaneMap.PIT_GLOW


static func build(parent: Node3D, layout: TriangleLayout) -> Dictionary:
	Game.map_half = Vector2(layout.corner_cut, layout.corner_cut)
	Game.floor_size = Vector2(layout.floor_size, layout.floor_size)
	Game.tower_early_damage_taken = layout.tower_early_damage_taken
	Game.tower_early_seconds = layout.tower_early_seconds

	# Nobody walks, dashes or is knocked off the triangle into the void.
	var bounds := PackedVector2Array()
	for p in deck_outline(layout):
		bounds.append(Vector2(p.x, p.z) * (1.0 - EDGE_INSET / layout.corner_cut))
	Game.map_bounds = bounds

	# Lanes: one per edge, lane i from team i's end to team i + 1's.
	var lanes: Array = []
	for i in 3:
		var lane_name: String = layout.lane_names[i] if i < layout.lane_names.size() else "Lane %d" % (i + 1)
		var lane := Lane.new(lane_name, layout.lane_points(i), layout.lane_width)
		var ends := TriangleLayout.lane_teams(i)
		lane.team_a = ends[0]
		lane.team_b = ends[1]
		lanes.append(lane)
	Game.lanes = lanes
	# The base walls (map/base_walls.gd), cut off at the deck's edge; they go
	# into the map's one LaneWalls with the jungle blocks (_terrain).
	var edge := PackedVector2Array()
	for p in deck_outline(layout):
		edge.append(Vector2(p.x, p.z))
	var base_walls := BaseWalls.for_layout(layout, lanes, Game.TEAMS, edge)

	_ground(parent, layout)
	_terrain(parent, layout, base_walls)
	var centers := {}
	for t in Game.TEAMS:
		centers[t] = layout.world(layout.base_center(), t)
	BaseWalls.build(parent, base_walls, func(p: Vector3) -> Color: return Game.team_color(BaseWalls.nearest_team(p, centers)))
	DeltaLook.base_walls(parent)
	DeltaLook.light(parent)
	var strips: Array = []
	for i in lanes.size():
		strips.append(_lane_strip(parent, lanes[i], i, BaseWalls.strip_points(lanes[i], layout, i)))
	if Game.presentation:
		var side_strip := SideLaneStrip.new()
		side_strip.name = "SideLaneStrip"
		side_strip.strips = strips
		parent.add_child(side_strip)

	var result := {"layout": layout, "lanes": lanes}
	for t in Game.TEAMS:
		var gates: Array = []
		var spawns: Array = [null, null, null]
		var own_lanes: Array = []
		for i in lanes.size():
			var lane: Lane = lanes[i]
			if not lane.has_team(t):
				continue
			own_lanes.append(i)
			var dists: PackedFloat32Array = layout.lane_tower_distances[i] if i < layout.lane_tower_distances.size() else PackedFloat32Array([30.0, 17.0])
			var outer := Tower.new()
			outer.configure(t)
			parent.add_child(outer)
			outer.global_position = lane.team_point(t, dists[0])

			var inner := Tower.new()
			inner.configure(t, TowerRules.INNER)
			inner.prerequisite = outer
			parent.add_child(inner)
			inner.global_position = lane.team_point(t, dists[1])

			var gate := LaneGate.new()
			gate.configure(t, layout.gate_hp, layout.gate_armor)
			gate.prerequisite = inner
			gate.lane = lane
			parent.add_child(gate)
			gate.global_position = lane.team_point(t, layout.gate_distance_for(i))
			gate.face_point(lane.team_point(t, layout.gate_distance_for(i) + 5.0))
			gates.append(gate)

			lane.structures[t] = [outer, inner, gate]
			spawns[i] = lane.team_point(t, layout.minion_spawn_distance)
		# Outgoing lane (the team's own end is the lane's start) first.
		own_lanes.sort_custom(func(a, b): return lanes[a].team_a == t and lanes[b].team_a != t)

		var core_towers: Array = []
		for p in layout.core_towers:
			var ct := Tower.new()
			ct.configure(t, TowerRules.CORE)
			ct.prerequisite = gates
			ct.prerequisite_any = true
			parent.add_child(ct)
			ct.global_position = layout.world(p, t)
			core_towers.append(ct)

		var core := CoreStructure.new()
		core.configure(t)
		core.prerequisite = core_towers
		parent.add_child(core)
		core.global_position = layout.world(layout.core, t)

		var fountain := layout.world(layout.fountain, t)
		LaneMap._fountain(parent, fountain, t)
		result[t] = {
			"fountain": fountain,
			"core": core,
			"core_towers": core_towers,
			"gates": gates,
			"minion_spawns": spawns,
			"lanes": own_lanes,
		}

	# The Relay Gate at the center, the same distance from every base, and the
	# three drone pockets between the jungles.
	var relay := layout.world(layout.relay_pit, Game.TEAM_BLUE)
	var gate_on: bool = Game.mode_rules().relay_gate
	if gate_on:
		_pit(parent, relay, layout.pit_radius, "RELAY GATE")
		if Game.presentation:
			var portal := NpcModels.relay_gate()
			parent.add_child(portal)
			portal.global_position = relay
			portal.scale = Vector3.ONE * 0.8
	var pockets: Array = []
	for i in 3:
		pockets.append(layout.pocket(i))
	if Game.mode_rules().salvage_drones:
		for p in pockets:
			_pit(parent, p, layout.pit_radius, "SALVAGE")
		# "salvage" is where the first pack lands. Team systems move each new pack
		# to the next pocket clockwise on screen: "pocket_order" lists them so.
		result["pits"] = {"salvage": pockets[0], "relay": relay, "radius": layout.pit_radius, "pockets": pockets, "pocket_order": [0, 2, 1]}
	else:
		# No drones on this mode: the pockets are open ground (with brush)
		# between the jungles, not objectives.
		result["pits"] = {"relay": relay, "radius": layout.pit_radius}
	# No Relay Gate on this mode: the center is open ground ("center" marks it),
	# with the capture reactor on it when the mode has one.
	if not gate_on:
		result["pits"].erase("relay")
		result["pits"]["center"] = relay
	var reactor_rules: ReactorRules = Game.mode_rules().reactor
	if reactor_rules != null:
		var reactor := CaptureReactor.new()
		reactor.setup(reactor_rules)
		parent.add_child(reactor)
		reactor.global_position = relay
		result["reactor"] = reactor
		result["pits"]["reactor"] = relay

	# Jungle: one zone per team, blue's as laid out, the others turned.
	var camps: Array = []
	for t in Game.TEAMS:
		var variants := ["minor_a", "minor_b", "minor_c"]
		for i in layout.minor_camps.size():
			var c := ThreeLaneMap._camp(parent, layout.world(layout.minor_camps[i], t), layout.minor_camp, false)
			c.model_id = variants[i % variants.size()]
			camps.append(c)
		for i in layout.major_camps.size():
			var c := ThreeLaneMap._camp(parent, layout.world(layout.major_camps[i], t), layout.major_camp, true)
			c.side = t
			c.cell_kind = layout.major_camp_cells[i] if i < layout.major_camp_cells.size() else ""
			c.alternate_cells = layout.alternate_cells
			camps.append(c)
	result["camps"] = camps

	Game.map_info = result
	return result


## How far inside the deck's edge the walkable bounds sit, in meters (along
## the corner directions; the rim wall stands in this strip).
const EDGE_INSET := 1.4


## Jungle blocks (solid, block walking and sight, units path round them),
## brush clouds and the rim, from the layout's wedge pieces (TriangleLayout).
static func _terrain(parent: Node3D, layout: TriangleLayout, base_walls := PackedVector4Array()) -> void:
	FogOverlay.tinted.clear()
	var root := Node3D.new()
	root.name = "Terrain"
	parent.add_child(root)
	_rim(root, layout)
	var blocks := layout.all_images(layout.blocks)
	Game.obstacles = PackedVector3Array()
	if not blocks.is_empty():
		Game.walls = LaneWalls.new(base_walls, layout.wall_thickness, PackedVector3Array(), layout.corner_cut, blocks)
		DeltaLook.blocks(root, layout, blocks)
	var clouds := layout.all_clouds()
	Game.clouds = clouds
	DeltaLook.clouds(root, clouds)


## A low hull wall along the deck's edge with glowing pylons at the corners
## and along each side, so the edge of the map reads at a glance.
static func _rim(root: Node3D, layout: TriangleLayout) -> void:
	if not Game.presentation:
		return  # The dedicated server draws nothing.
	var c := deck_outline(layout)
	var body := DeltaLook.wall_material(0.7, 0.8)
	var pylon_mat := DarkRelay.hull_mat(DeltaLook.COPING.darkened(0.2))
	var tip_mat := DarkRelay.glow_mat(DeltaLook.EMBER, 1.5)  # Glow budget.
	# The wall: a sculpted hull ring (MapSculpt) 0.5 m inside the edge, on the deck.
	var n := c.size()
	var ins: Array[Vector2] = []
	for i in n:
		var d := c[(i + 1) % n] - c[i]
		var inn := Vector2(-d.z, d.x).normalized()
		var mid := (c[i] + c[(i + 1) % n]) * 0.5
		if inn.dot(Vector2(-mid.x, -mid.z)) < 0.0:
			inn = -inn
		ins.append(inn)
	var loop := PackedVector2Array()
	for i in n:
		var o := (ins[(i - 1 + n) % n] + ins[i]).normalized()
		loop.append(Vector2(c[i].x, c[i].z) + o * 0.5 / maxf(o.dot(ins[i]), 0.35))
	var wall_meshes := MapSculpt.ring_meshes(loop, 0.7, 0.8, [])
	var pylon := MapSculpt.pylon(0.45, 0.28, 1.4)
	var tip_mesh := SphereMesh.new()
	tip_mesh.radius = 0.16
	tip_mesh.height = 0.32
	for i in n:
		var a := c[i]
		var b := c[(i + 1) % n]
		var d := b - a
		var inward := Vector3(ins[i].x, 0.0, ins[i].y)
		var w := MeshInstance3D.new()
		w.name = "DeckRim%d" % i
		w.mesh = wall_meshes[i]
		w.material_override = body
		# Its far LODs hold slivers that the wall shader turns into NaN pixels,
		# which glow as white blobs. The ring is small, so keep it whole.
		w.lod_bias = 128.0
		root.add_child(w)
		var steps := maxi(1, int(d.length() / 14.0))
		for k in steps:
			var p := a.lerp(b, float(k) / steps) + inward * 0.5
			var pyl := MeshInstance3D.new()
			pyl.mesh = pylon
			pyl.material_override = pylon_mat
			pyl.position = p + Vector3(0, 0.7, 0)
			root.add_child(pyl)
			var tip := MeshInstance3D.new()
			tip.mesh = tip_mesh
			tip.material_override = tip_mat
			tip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			tip.position = p + Vector3(0, 1.5, 0)
			root.add_child(tip)


## The deck's outline, counter-clockwise on screen: a triangle wide enough
## to hold the lanes, with its three corners cut off behind the fountains.
static func deck_outline(layout: TriangleLayout) -> PackedVector3Array:
	var out := PackedVector3Array()
	var dir := layout.fountain.normalized()
	var side := Vector2(-dir.y, dir.x)
	var half := (layout.corner_reach - layout.corner_cut) * tan(PI / 6.0)
	for t in Game.TEAMS:
		for s in [1.0, -1.0]:
			out.append(layout.world(dir * layout.corner_cut + side * half * s, t))
	return out


## The nebula far below, and a triangular deck of hull plating to stand on
## (deck_material: Relay Prime's plated deck, with a plaza round each base).
static func _ground(parent: Node3D, layout: TriangleLayout) -> void:
	if not Game.presentation:
		return  # The dedicated server draws nothing.
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Game.floor_size
	ground.mesh = plane
	ground.material_override = DeltaLook.abyss_material()
	ground.position.y = Terrain.NEBULA_DEPTH
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ground.add_to_group(MapMood.SKY)
	parent.add_child(ground)

	var c := deck_outline(layout)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	# A fan from the center (the outline is convex), wound clockwise seen
	# from above so the deck faces up and takes the sun on its top side.
	for i in c.size():
		for p in [Vector3.ZERO, c[(i + 1) % c.size()], c[i]]:
			st.set_uv(Vector2(p.x, p.z) * 0.1)
			st.add_vertex(p)
	var deck := MeshInstance3D.new()
	deck.name = "DeltaDeck"
	deck.mesh = st.commit()
	deck.material_override = DeltaLook.deck_material(layout)
	deck.position.y = -0.02
	deck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(deck)

	# A neutral glowing rim along the deck's edges.
	for i in c.size():
		var a := c[i]
		var b := c[(i + 1) % c.size()]
		var d := b - a
		var rim := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(d.length(), 0.15, 0.25)
		rim.mesh = box
		rim.position = (a + b) * 0.5 + Vector3(0, 0.05, 0)
		rim.rotation.y = atan2(-d.z, d.x)
		rim.material_override = DarkRelay.glow_mat(DeltaLook.EMBER.darkened(0.45), 0.3)
		rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(rim)
	DeltaLook.apron(parent, c)


## Radius of the lighter plaza round each base, in meters.
const DECK_PLAZA_RADIUS := 19.2


## Lane plating as on the 5v5 map: one unbroken ribbon per lane with round
## bends (map/lane_ribbon.gd). The edge strips take the color of the end of
## the lane they are nearer, with the signal-white line at the midpoint.
static func _lane_strip(parent: Node3D, lane: Lane, index: int, pts: PackedVector3Array) -> MeshInstance3D:
	if not Game.presentation:
		return null  # The dedicated server draws nothing.
	var mi := MeshInstance3D.new()
	mi.name = "LaneStrip%d" % index
	mi.mesh = LaneRibbon.mesh(pts, lane.width, lane.width * 0.5)
	mi.position.y = 0.01 + 0.002 * index
	mi.material_override = DeltaLook.lane_material(lane)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func _pit(parent: Node3D, pos: Vector3, r: float, label: String) -> void:
	ThreeLaneMap._pit(parent, pos, r, label)
