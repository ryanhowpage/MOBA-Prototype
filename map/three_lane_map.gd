class_name ThreeLaneMap
extends RefCounted
## Builds the 5v5 map from a MapLayout (data/map/three_lane.tres): a mirrored
## square with blue's base in the bottom-left corner and red's in the top-right,
## three lanes (top, middle, bottom) with a row of towers (three on Relay
## Prime) and a gate per team on each, two core towers and a core per base, a river from corner to corner
## with the Salvage drone pit on one side and the Relay gate pit on the other,
## and four jungle quadrants of three minor camps and one major camp each.
##
##   (-z is up on screen)       red base
##        top lane ┌───────────────●
##                 │ ╲ relay   ╱   │
##                 │   ╲     ╱ mid │
##                 │  river╳       │
##                 │   ╱     ╲     │
##                 │ ╱ salvage ╲   │ bottom lane
##        blue base●───────────────┘
##
## Returns map info and fills Game.lanes / Game.map_info.

const PIT_GLOW := Color("9B7BFF")

## Lane plating, as on the single lane, but laid along each segment. Team
## edge strips take the color of the half of the map they are on (split by
## the river), with a signal-white line where the lane crosses the river.
const LANE_SHADER := """
shader_type spatial;
render_mode shadows_disabled;

uniform vec3 hull_col : source_color;
uniform vec3 seam_col : source_color;
uniform vec3 blue_col : source_color;
uniform vec3 red_col : source_color;
uniform vec3 mid_col : source_color;
uniform float half_width = 4.5;
uniform float edge_glow = 3.0;
varying vec3 world_pos;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
#AA
#DETAIL
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// UV.x: metres along the lane ribbon; UV.y: 0..1 across it.
	vec2 l = vec2(UV.x, (UV.y - 0.5) * half_width * 2.0);
	vec2 plate = vec2(2.5, half_width * 2.0 / 3.0);
	vec2 cell = floor(l / plate);
	vec2 f = fract(l / plate);
	float seam = max(aa_line(min(f.x, 1.0 - f.x), 0.025), aa_line(min(f.y, 1.0 - f.y), 0.04));
	vec3 col = hull_col * (0.85 + 0.3 * hash(cell));
	// Wear: worn grime in world space, and scuffs dragged along the lane.
	float grime = noise(world_pos.xz * 0.11) * 0.6 + noise(world_pos.xz * 0.37) * 0.4;
	col *= 0.78 + 0.34 * grime;
	float scuff = noise(vec2(l.x * 0.12, l.y * 2.6) + 4.0);
	col *= 1.0 - 0.18 * smoothstep(0.62, 0.85, scuff) * (1.0 - aa_step(half_width - 0.6, abs(l.y)));
	col *= 0.99 + 0.12 * (noise(world_pos.xz * 3.7) - 0.5) * aa_detail(world_pos.xz, 3.7);
	// Bolts at each plate's corners and a raised lip along the lane edges.
	vec2 fe = min(f, 1.0 - f) * plate;
	float bolt = aa_soft_line(0.05, 0.08, length(fe - vec2(0.28)));
	col = mix(col, hull_col * 1.8, bolt * (1.0 - aa_step(0.5, fe.x)) * (1.0 - aa_step(0.5, fe.y)));
	col = mix(col, seam_col, seam * 0.8);
	// Lit Hull detail (MapLook): brushed plating and worn scratches.
	vec3 dt = ml_plane(world_pos.xz * 1.3);
	col *= dt.x;
	col = mix(col, hull_col * 1.35, dt.y * 0.35);
	float edge = abs(l.y);
	col *= 1.0 + 0.35 * aa_smooth(half_width - 0.7, half_width - 0.45, edge) * (1.0 - aa_smooth(half_width - 0.45, half_width - 0.35, edge));
	float strip = aa_smooth(half_width - 0.3, half_width - 0.24, edge) * (1.0 - aa_smooth(half_width - 0.18, half_width - 0.12, edge));
	// A dark curb along each edge: the lane ends crisply against the deck
	// and the team strip glows over a dark channel on the light plating.
	col *= 1.0 - 0.72 * aa_smooth(half_width - 0.4, half_width - 0.32, edge);
	float side = (world_pos.x - world_pos.z) * 0.7071;
	vec3 team = side < 0.0 ? blue_col : red_col;
	float fade = smoothstep(0.0, 6.0, abs(side));
	vec3 glow = team * strip * fade * edge_glow;
	float mid = aa_soft_line(0.06, 0.12, abs(side));
	glow += mid_col * mid * 0.9;
	ALBEDO = col;
	ROUGHNESS = 0.55 + dt.z;
	METALLIC = 0.3;
	EMISSION = glow;
}
"""

## The river: a slow current of violet light through the void.
const RIVER_SHADER := """
shader_type spatial;
render_mode unshaded, shadows_disabled;

uniform vec3 deep_col : source_color;
uniform vec3 flow_col : source_color;
uniform vec4 top_current = vec4(0.0);
uniform vec4 bottom_current = vec4(0.0);
uniform float river_len = 100.0;
uniform float half_width = 5.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
#AA
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 l = (UV - 0.5) * vec2(river_len, half_width * 2.0);
	float n = noise(vec2(l.x * 0.25 - TIME * 0.6, l.y * 0.8)) * 0.6 + noise(vec2(l.x * 0.6 - TIME * 1.1, l.y * 1.7)) * 0.4;
	float bank = smoothstep(half_width, half_width - 0.6, abs(l.y));
	vec3 col = mix(deep_col, flow_col, 0.22 + n * 0.4);
	float edge = smoothstep(half_width - 0.5, half_width - 0.2, abs(l.y)) * bank;
	col += flow_col * edge * 0.9;
	vec4 current = l.x < 0.0 ? top_current : bottom_current;
	col = mix(col, current.rgb, current.a);
	ALBEDO = col;
	ALPHA = bank * 0.9;
}
"""


static func build(parent: Node3D, layout: MapLayout) -> Dictionary:
	# The box round the playable area (the kite's corners on Relay Prime).
	var half := layout.map_half + layout.base_corner_pull
	Game.map_half = Vector2(half, half)
	Game.floor_size = Vector2(layout.floor_size, layout.floor_size)
	Game.tower_early_damage_taken = layout.tower_early_damage_taken
	Game.tower_early_seconds = layout.tower_early_seconds
	# The playable area ends at the rim wall's inner face (map/terrain.gd):
	# every clamp, and each unit's per-frame push out of terrain, keep units
	# inside it, whatever moved them (walks, dashes, blinks, knockbacks, swaps).
	Game.map_bounds = Terrain.kite_bounds(layout)

	# Lanes (shared by both teams; paths run blue end to red end).
	var lanes: Array = []
	for i in layout.lane_paths.size():
		var pts := PackedVector3Array()
		for p in layout.lane_paths[i]:
			pts.append(layout.world(p, Game.TEAM_BLUE))
		var lane_name: String = layout.lane_names[i] if i < layout.lane_names.size() else "Lane %d" % (i + 1)
		lanes.append(Lane.new(lane_name, pts, layout.lane_width))
	Game.lanes = lanes
	# The base walls, with an opening at each lane's last tower; they go into
	# the map's one LaneWalls with the jungle (Terrain.build).
	var base_walls := BaseWalls.for_layout(layout, lanes, [Game.TEAM_BLUE, Game.TEAM_RED], Terrain.kite(layout.map_half + Terrain.RIM_INSET + 0.4, layout.base_corner_pull))

	_ground(parent, layout)
	Terrain.build(parent, layout, base_walls)
	var centers := {}
	for t in [Game.TEAM_BLUE, Game.TEAM_RED]:
		centers[t] = layout.world(layout.base_center(), t)
	BaseWalls.build(parent, base_walls, func(p: Vector3) -> Color: return Game.team_color(BaseWalls.nearest_team(p, centers)))
	for i in lanes.size():
		_lane_strip(parent, lanes[i], i, BaseWalls.strip_points(lanes[i], layout, i))

	var result := {"layout": layout, "lanes": lanes}
	for t in [Game.TEAM_BLUE, Game.TEAM_RED]:
		var gates: Array = []
		var spawns: Array = []
		for i in lanes.size():
			var lane: Lane = lanes[i]
			var dists: PackedFloat32Array = layout.lane_tower_distances[i] if i < layout.lane_tower_distances.size() else PackedFloat32Array([40.0, 20.0])
			# Towers from the outermost in: each is shielded until the one in front falls.
			var chain: Array = []
			for d in dists:
				var tower := Tower.new()
				tower.configure(t, TowerRules.OUTER if chain.is_empty() else TowerRules.INNER)
				if not chain.is_empty():
					tower.prerequisite = chain.back()
				parent.add_child(tower)
				tower.global_position = lane.team_point(t, d)
				chain.append(tower)

			var gate := LaneGate.new()
			gate.configure(t, layout.gate_hp, layout.gate_armor)
			gate.prerequisite = chain.back() if not chain.is_empty() else null
			gate.lane = lane
			parent.add_child(gate)
			gate.global_position = lane.team_point(t, layout.gate_distance_for(i))
			gate.face_point(lane.team_point(t, layout.gate_distance_for(i) + 5.0))
			gates.append(gate)

			lane.structures[t] = chain + [gate]
			spawns.append(lane.team_point(t, layout.minion_spawn_distance))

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
		}

	# Objective pits on the river (neutral: same spot for both teams).
	var salvage := layout.world(layout.salvage_pit, Game.TEAM_BLUE)
	var relay := layout.world(layout.relay_pit, Game.TEAM_BLUE)
	_pit(parent, salvage, layout.pit_radius, "SALVAGE DRONES")
	_pit(parent, relay, layout.pit_radius, "RELAY GATE", true)
	# "hauler": this map has the Salvage Hauler, which docks at the drone pit
	# in place of the drone pack once unlocked.
	result["pits"] = {"salvage": salvage, "relay": relay, "hauler": true, "radius": layout.pit_radius}

	# Jungle camps: blue's two quadrants as laid out, red's mirrored.
	var camps: Array = []
	for t in [Game.TEAM_BLUE, Game.TEAM_RED]:
		var variants := ["minor_a", "minor_b", "minor_c"]
		for i in layout.minor_camps.size():
			var c := _camp(parent, layout.world(layout.minor_camps[i], t), layout.minor_camp, false)
			c.model_id = variants[i % variants.size()]  # each minor camp gets its own creature
			camps.append(c)
		for i in layout.major_camps.size():
			var c := _camp(parent, layout.world(layout.major_camps[i], t), layout.major_camp, true)
			c.side = t
			c.cell_kind = layout.major_camp_cells[i] if i < layout.major_camp_cells.size() else ""
			camps.append(c)
		# Extra camps (Overclock Sentinel, Raider pack, Scrap scouts) in the
		# strips outside the old side lanes; a buff camp gives a timed buff.
		for i in mini(layout.extra_camps.size(), layout.extra_camp_data.size()):
			if layout.extra_camp_data[i] != null:
				var c := _camp(parent, layout.world(layout.extra_camps[i], t), layout.extra_camp_data[i], false)
				c.side = t
				camps.append(c)
	var koi: Array = []
	for spot in layout.koi_spots:
		var c := _camp(parent, Vector3(spot.x, 0, spot.y), layout.koi_camp, false)
		(c as PrismKoiCamp).river_width = layout.river_width
		c.side = koi.size()  # Layout order: blue's river half, then red's.
		koi.append(c)
		camps.append(c)
	result["koi"] = koi
	result["camps"] = camps

	# Repair Nodes: the layout's quadrant mirrored into all four.
	var nodes: Array = []
	for spot in layout.repair_nodes:
		for q in Terrain._quadrants(spot):
			var n := RepairNode.new()
			n.configure(layout)
			parent.add_child(n)
			n.global_position = Vector3(q.x, 0, q.y)
			nodes.append(n)
	result["repair_nodes"] = nodes

	Game.map_info = result
	return result


static func _camp(parent: Node3D, pos: Vector3, d: CampData, major: bool) -> JungleCamp:
	var c := PrismKoiCamp.new() if d.model_id == "prism_koi" else JungleCamp.new()
	c.setup(d, major)
	parent.add_child(c)
	c.global_position = pos
	return c


static func _ground(parent: Node3D, layout: MapLayout) -> void:
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Game.floor_size
	ground.mesh = plane
	var neb := ShaderMaterial.new()
	neb.shader = Shader.new()
	neb.shader.code = ShaderAA.code(LaneMap.NEBULA_SHADER)
	neb.set_shader_parameter("void_col", MapLook.SPACE)
	neb.set_shader_parameter("haze_col", DarkRelay.NEBULA.darkened(0.45))
	ground.material_override = neb
	# Far below the deck (map/terrain.gd), so the map floats over the nebula.
	ground.position.y = Terrain.NEBULA_DEPTH
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(ground)

	# River from the top-left corner to the bottom-right corner.
	var river := MeshInstance3D.new()
	var rlen := layout.map_half * 2.0 * sqrt(2.0)
	var river_clip := Game.map_bounds
	if layout.river_corner_round > 0.0 and Game.lanes.size() == 3:
		# Relay Prime: the river stops under the middle of the top and bottom
		# lanes instead of running out past them to the rim wall.
		var loop := PackedVector2Array()
		for v in Game.lanes[0].points:
			loop.append(Vector2(v.x, v.z))
		var back: PackedVector3Array = Game.lanes[2].points
		for k in range(back.size() - 1, -1, -1):
			loop.append(Vector2(back[k].x, back[k].z))
		var cut := Geometry2D.intersect_polygons(river_clip, loop)
		if cut.size() == 1:
			river_clip = cut[0]
	river.mesh = _river_mesh(rlen, layout.river_width, river_clip)
	river.position.y = 0.005
	var rmat := ShaderMaterial.new()
	rmat.shader = Shader.new()
	rmat.shader.code = ShaderAA.code(RIVER_SHADER)
	rmat.set_shader_parameter("deep_col", DarkRelay.LIGHT_RIVER if layout.light_palette else DarkRelay.VOID.lightened(0.04))
	rmat.set_shader_parameter("flow_col", DarkRelay.LIGHT_RIVER_FLOW if layout.light_palette else DarkRelay.NEBULA)
	rmat.set_shader_parameter("river_len", rlen)
	rmat.set_shader_parameter("half_width", layout.river_width * 0.5)
	river.material_override = rmat
	river.add_to_group("prime_river")
	river.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(river)


## The river's strip (corner to corner along z = x), cut off at the rim
## wall's inner face (`bounds`) so its ends never hang past the wall. UVs as
## a PlaneMesh of size (rlen, width) laid along the river: UV.x along it,
## UV.y across.
static func _river_mesh(rlen: float, width: float, bounds: PackedVector2Array) -> ArrayMesh:
	var u := Vector2(1, 1).normalized()
	var w := Vector2(-1, 1).normalized()
	var hl := rlen * 0.5
	var hw := width * 0.5
	var rect := PackedVector2Array([-u * hl - w * hw, u * hl - w * hw, u * hl + w * hw, -u * hl + w * hw])
	var polys: Array = [rect]
	if bounds.size() >= 3:
		polys = Geometry2D.intersect_polygons(rect, bounds)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for poly in polys:
		var idx := Geometry2D.triangulate_polygon(poly)
		for t in range(0, idx.size(), 3):
			var tri := [poly[idx[t]], poly[idx[t + 1]], poly[idx[t + 2]]]
			# Same facing as the deck's triangles (Terrain._deck).
			if (tri[1] - tri[0]).cross(tri[2] - tri[0]) < 0.0:
				tri.reverse()
			for p in tri:
				st.set_normal(Vector3.UP)
				st.set_uv(Vector2(p.dot(u) / rlen + 0.5, p.dot(w) / width + 0.5))
				st.add_vertex(Vector3(p.x, 0.0, p.y))
	return st.commit()


## One unbroken ribbon of plating per lane, with round bends
## (map/lane_ribbon.gd), running half a lane width past both ends.
static func _lane_strip(parent: Node3D, lane: Lane, index: int, pts: PackedVector3Array) -> void:
	var mi := MeshInstance3D.new()
	mi.name = "LaneStrip%d" % index
	mi.mesh = LaneRibbon.mesh(pts, lane.width, lane.width * 0.5)
	mi.position.y = 0.01 + 0.002 * index
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = MapLook.shader_code(LANE_SHADER)
	mat.set_shader_parameter("hull_col", MapLook.LANE)
	mat.set_shader_parameter("seam_col", MapLook.LANE_SEAM)
	mat.set_shader_parameter("blue_col", Game.team_color(Game.TEAM_BLUE))
	mat.set_shader_parameter("red_col", Game.team_color(Game.TEAM_RED))
	mat.set_shader_parameter("mid_col", DarkRelay.SIGNAL)
	mat.set_shader_parameter("half_width", lane.width * 0.5)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


## An objective pit: a sunken hex pad with a glowing neutral rim and a label.
## The Relay gate's pit (`relay`) gets the Relay floor (the same plate as the
## arena, see RelayArena.floor_material) and a raised outer lip, so it never
## reads as lane or jungle deck. Both are visual only: units walk over them.
static func _pit(parent: Node3D, pos: Vector3, r: float, label: String, relay := false) -> void:
	var pad := MeshInstance3D.new()
	var hex := CylinderMesh.new()
	hex.radial_segments = 6
	hex.top_radius = r
	hex.bottom_radius = r
	hex.height = 0.04
	pad.mesh = hex
	pad.position = pos + Vector3(0, 0.02, 0)
	pad.material_override = RelayArena.floor_material(r, true) if relay else Unit.make_ground_mat(Color(DarkRelay.HULL_EDGE, 0.85))
	if relay:
		pad.name = "RelayPitFloor"
		_pit_lip(parent, pos, r)
	parent.add_child(pad)

	var rim := MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.ring_segments = 6
	ring.rings = 6
	ring.inner_radius = r - 0.12
	ring.outer_radius = r + 0.05
	rim.mesh = ring
	rim.position = pos + Vector3(0, 0.05, 0)
	rim.scale.y = 0.3
	rim.material_override = DarkRelay.glow_mat(PIT_GLOW, 1.6)
	rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(rim)
	# Slow motes circling the rim (the marker style of visuals/npc_cue.gd).
	if Game.presentation:
		var motes := Node3D.new()
		motes.name = "PitMotes"
		motes.position = pos
		parent.add_child(motes)
		var p := NpcFx._emit(motes, {"pos": Vector3(0, 0.08, 0), "col": Color(PIT_GLOW, 0.7), "amount": 10, "life": 3.0,
			"ring": [r * 0.9, r], "speed": 0.12, "dir": Vector3.UP, "spread": 10.0, "size": 0.18, "damping": 0.0})
		p.tangential_accel_min = 0.3
		p.tangential_accel_max = 0.45

	var l := Label3D.new()
	l.text = label
	l.font_size = 64
	l.pixel_size = 0.01
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.modulate = Color(PIT_GLOW, 0.8)
	l.outline_size = 8
	l.position = pos + Vector3(0, 0.6, r + 0.8)
	parent.add_child(l)


## The Relay gate pit's edge: a low hex lip just outside the pad, its top
## glowing, so the pit reads as sunk into the deck. Visual only.
static func _pit_lip(parent: Node3D, pos: Vector3, r: float) -> void:
	var lip := MeshInstance3D.new()
	lip.name = "RelayPitEdge"
	var ring := TorusMesh.new()
	ring.ring_segments = 6
	ring.rings = 6
	ring.inner_radius = r + 0.05
	ring.outer_radius = r + 0.55
	lip.mesh = ring
	lip.position = pos + Vector3(0, 0.02, 0)
	lip.scale.y = 0.45
	# Lit Hull: the Relay gate's weathered alloy (visuals/npc_look.gd) with
	# an ink outline, not the old dark hull.
	var lip_mat := ArtDirection.paint_mat(NpcLook.RELAY_GATE[1].lerp(NpcLook.RELAY_GATE[0], 0.45))
	ArtDirection.add_ink(lip_mat, 0.03)
	lip.material_override = lip_mat
	parent.add_child(lip)
	var glow := MeshInstance3D.new()
	var g := TorusMesh.new()
	g.ring_segments = 6
	g.rings = 6
	g.inner_radius = r + 0.42
	g.outer_radius = r + 0.52
	glow.mesh = g
	glow.position = pos + Vector3(0, 0.13, 0)
	glow.scale.y = 0.3
	glow.material_override = DarkRelay.glow_mat(PIT_GLOW, 1.8)
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(glow)
