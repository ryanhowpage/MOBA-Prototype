class_name LaneMap
extends RefCounted
## Builds the Phase 1 map (The Spire): one straight lane along the X axis
## with two lane towers, a gate, two core towers and a core per side, and a
## fountain behind each core. A straight base wall crosses the deck at each
## inner tower, which stands in the middle of the wall's opening; the gate
## (super minions once it falls) is just inside. The core towers stand either
## side of the lane in front of the core; both must fall before the core can
## be hit, as on every map. A rim wall runs round the deck (edge) and nobody
## can leave it.
##
##   blue fountain  core  core twrs  gate  inner|wall  outer        outer  wall|inner  gate  core twrs  core  red fountain
##     -58.1      -50.4    -44.4    -39.6   -33.6     -16.8   0    16.8     33.6    39.6    44.4    50.4     58.1
##
## Every distance along the lane is the original layout (fountains at +-46)
## times LENGTH_SCALE, so the spacing stays in proportion, except the
## fountains, moved back into the walled bases. The end walls stand at
## Game.MAP_HALF_X = 65.6 (inner face 66.1), behind the base plazas. The deck
## is 35 m wide between the side clamp lines (Game.MAP_HALF_Z = 17.5; it was
## 22 m) so there is room to fight and dodge beside the lane, which stays
## centered on z = 0.

## How much longer The Spire's lane is than its first layout (fountains 92 m
## apart at 1.0, 110.4 m at 1.2). Minions walk 46.8 m to the middle instead of 39 m (about
## 14.6 s instead of 12.2 s at 3.2 m/s), well inside the 30 s wave interval.
const LENGTH_SCALE := 1.2
const OUTER_X := 14.0 * LENGTH_SCALE
const INNER_X := 28.0 * LENGTH_SCALE
const CORE_X := 42.0 * LENGTH_SCALE
## Core towers: one each side of the lane, CORE_TOWER_Z off its center line
## (5 m since The Spire was widened: they stand just off the lane, inside the
## larger base).
const CORE_TOWER_X := 37.0 * LENGTH_SCALE
const CORE_TOWER_Z := 5.0
## The fountain stands 7.7 m behind the core (it was 4.8 m), inside the
## walled base; the end walls moved out to 65.6 m to make room.
const FOUNTAIN_X := 58.1
const MINION_SPAWN_X := 39.0 * LENGTH_SCALE
## Brush (static clouds, see core/sight_blockers.gd): one patch each side of
## the lane between each team's outer and inner tower, so a Voyager can wait
## unseen beside the wave. Blue's north patch as (x from, x to, z from, z to);
## the others are its mirror images across the lane and the middle.
const BRUSH := Vector4(-29.0, -21.0, 5.0, 9.6)
## The lighter plaza round each base (the deck shader), centered on the core:
## 15.2 m, 1.6x the first plaza, so it takes in the core towers, the core and
## the fountain and stops just behind the base wall.
const BASE_PLAZA_RADIUS := 15.2
## The base wall: straight across the deck at the inner tower (x = +-INNER_X),
## with the tower in the middle of a BASE_CHOKE_WIDTH opening, 4.5 m clear on
## each side of it (map/base_walls.gd).
const BASE_CHOKE_WIDTH := 12.8
## The gate (super-minion spawner, entities/lane_gate.gd): 6 m inside the
## choke, between the inner tower and the core towers.
const GATE_X := INNER_X + 6.0
## Cover: solid hull blocks on the flanks (they block walking and sight, and
## units path round them like Relay Prime's jungle blocks), so fights beside
## the lane have corners to juke round. Blue's north quarter, as rectangles on
## the ground plane (x, z, width, depth); mirrored copies
## (cover_blocks) fill the other three quarters, so both teams and both
## flanks play the same. One block frames each flank camp's pocket near the
## middle, and one stands past each brush patch, between it and the rim.
## Every gap is 2 m or more. Plain boxes: each outward corner is a pathing
## waypoint (map/lane_walls.gd), and every extra corner makes path queries
## slower. Rect2 constants, not a typed array of PackedVector2Array: such a
## constant read back stray corners and froze matches.
const COVER_BLOCKS: Array[Rect2] = [
	# Beside the camp pocket, x -11.5 to -7.5, z 7.7 to 10.3.
	Rect2(-11.5, 7.7, 4.0, 2.6),
	# Past the brush, x -26.6 to -23.4, z 12.3 to 14.7.
	Rect2(-26.6, 12.3, 3.2, 2.4),
]
const COVER_HEIGHT := 1.6
## Flank camps: one each side of the lane at mid (x = 0, z = +-CAMP_Z), the
## same walk from both bases, in a pocket between the cover blocks. Inside
## the Beacon's reveal radius, so its holder sees who takes them.
const CAMP_Z := 13.0
const CAMP_DATA: CampData = preload("res://data/map/spire_camp.tres")
const GATE_HP := 3000.0
const GATE_ARMOR := 30.0


static func build(parent: Node3D) -> Dictionary:
	_ground(parent)
	edge(parent)
	# The single lane as a path, so minions and bots use the same code as on
	# the three-lane map.
	var lane := Lane.new("Middle", PackedVector3Array([Vector3(-MINION_SPAWN_X, 0, 0), Vector3(MINION_SPAWN_X, 0, 0)]), 7.0)
	var result := {}
	for t in [Game.TEAM_BLUE, Game.TEAM_RED]:
		var side := -1.0 if t == Game.TEAM_BLUE else 1.0
		var outer := Tower.new()
		outer.configure(t)
		parent.add_child(outer)
		outer.global_position = Vector3(side * OUTER_X, 0, 0)

		var inner := Tower.new()
		inner.configure(t, TowerRules.INNER)
		inner.prerequisite = outer
		parent.add_child(inner)
		inner.global_position = Vector3(side * INNER_X, 0, 0)

		# Behind the inner tower: the gate. Destroying it makes the other
		# team's minions spawn as super minions (core/main.gd).
		var gate := LaneGate.new()
		gate.configure(t, GATE_HP, GATE_ARMOR)
		gate.prerequisite = inner
		gate.lane = lane
		parent.add_child(gate)
		gate.global_position = Vector3(side * GATE_X, 0, 0)
		gate.face_point(Vector3(-side * 100.0, 0, 0))

		var core_towers: Array = []
		for z in [-CORE_TOWER_Z, CORE_TOWER_Z]:
			var ct := Tower.new()
			ct.configure(t, TowerRules.CORE)
			ct.prerequisite = gate
			parent.add_child(ct)
			ct.global_position = Vector3(side * CORE_TOWER_X, 0, z)
			core_towers.append(ct)

		var core := CoreStructure.new()
		core.configure(t)
		core.prerequisite = core_towers
		parent.add_child(core)
		core.global_position = Vector3(side * CORE_X, 0, 0)

		_fountain(parent, Vector3(side * FOUNTAIN_X, 0, 0), t)
		result[t] = {
			"fountain": Vector3(side * FOUNTAIN_X, 0, 0),
			"minion_spawn": Vector3(side * MINION_SPAWN_X, 0, 0),
			"minion_spawns": [Vector3(side * MINION_SPAWN_X, 0, 0)],
			"outer": outer,
			"inner": inner,
			"gates": [gate],
			"core_towers": core_towers,
			"core": core,
		}
		lane.structures[t] = [outer, inner, gate]
	result["lanes"] = [lane]
	_beacon(parent, result)
	Game.lanes = [lane]
	Game.map_half = Vector2(Game.MAP_HALF_X, Game.MAP_HALF_Z)
	Game.floor_size = FLOOR_SIZE
	# The base walls and the cover blocks: the map's one LaneWalls (they block
	# walking and sight).
	var walls := base_wall_segments()
	var blocks := cover_blocks()
	Game.walls = LaneWalls.new(walls, BaseWalls.THICKNESS, PackedVector3Array(), Game.MAP_HALF_X, blocks)
	BaseWalls.build(parent, walls, func(p: Vector3) -> Color: return Game.team_color(Game.TEAM_BLUE if p.x < 0.0 else Game.TEAM_RED))
	var cover := MapLayout.new()
	cover.block_height = COVER_HEIGHT
	var cover_root := Node3D.new()
	cover_root.name = "SpireCover"
	parent.add_child(cover_root)
	Terrain._blocks(cover_root, cover, blocks)
	_camps(parent, result)
	Game.map_info = result
	_brush(parent)
	return result


## The Spire's four brush patches (BRUSH mirrored), into Game.clouds for
## vision and drawn like Relay Prime's clouds.
static func _brush(parent: Node3D) -> void:
	var clouds: Array[PackedVector2Array] = []
	for sx in [1.0, -1.0]:
		for sz in [1.0, -1.0]:
			var x0: float = BRUSH.x * sx
			var x1: float = BRUSH.y * sx
			var z0: float = BRUSH.z * sz
			var z1: float = BRUSH.w * sz
			# A rough octagon so the patch doesn't read as a box.
			var cx := (x0 + x1) * 0.5
			var cz := (z0 + z1) * 0.5
			var hx := absf(x1 - x0) * 0.5
			var hz := absf(z1 - z0) * 0.5
			var poly := PackedVector2Array()
			for i in 8:
				var a := TAU * (i + 0.5) / 8.0
				poly.append(Vector2(cx + cos(a) * hx * 1.08, cz + sin(a) * hz * 1.08))
			clouds.append(poly)
	Game.clouds = clouds
	var root := Node3D.new()
	root.name = "SpireBrush"
	parent.add_child(root)
	Terrain._clouds(root, clouds)
## Both base walls: straight across the deck at each inner tower, into the
## rim on both sides, with the opening round the tower.
static func base_wall_segments() -> PackedVector4Array:
	var half_z := Game.MAP_HALF_Z + Terrain.RIM_INSET + 0.4
	var out := BaseWalls.straight(-INNER_X, half_z, BASE_CHOKE_WIDTH)
	out.append_array(BaseWalls.straight(INNER_X, half_z, BASE_CHOKE_WIDTH))
	return out


## COVER_BLOCKS in all four quarters (mirrored across the lane and the
## middle), each wound clockwise as LaneWalls expects.
static func cover_blocks() -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	for r in COVER_BLOCKS:
		var poly := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
		for sx in [1.0, -1.0]:
			for sz in [1.0, -1.0]:
				var img := PackedVector2Array()
				for v in poly:
					img.append(Vector2(v.x * sx, v.y * sz))
				if not Geometry2D.is_polygon_clockwise(img):
					img.reverse()
				out.append(img)
	return out


## The two flank camps (CAMP_DATA) at mid, north and south of the lane.
## Nobody's side (side -1): both teams are the same distance away.
static func _camps(parent: Node3D, result: Dictionary) -> void:
	var camps: Array = []
	for z in [-CAMP_Z, CAMP_Z]:
		var c := JungleCamp.new()
		c.setup(CAMP_DATA, false)
		parent.add_child(c)
		c.global_position = Vector3(0, 0, z)
		camps.append(c)
	result["camps"] = camps


## The Spire Beacon (Game.mode_rules().reactor, data/spire_beacon.tres): a
## capture objective at mid-lane, where the waves meet. Main ticks it, since
## The Spire has no team systems. Also marks it as a pit for the minimap.
static func _beacon(parent: Node3D, result: Dictionary) -> void:
	var rules: ReactorRules = Game.mode_rules().reactor
	if rules == null:
		return
	var beacon := CaptureReactor.new()
	beacon.name = "SpireBeacon"
	beacon.setup(rules)
	parent.add_child(beacon)
	beacon.global_position = Vector3.ZERO
	result["reactor"] = beacon
	result["pits"] = {"reactor": Vector3.ZERO, "radius": rules.radius}


## The Spire's edge: the same plated rim wall as Relay Prime's (Terrain.rim_wall)
## round the map_half box, and Game.map_bounds at its inner face, so walks,
## dashes, blinks, leaps, knockbacks and pulls all end on the deck instead of
## out in the nebula (every clamp and each unit's per-frame push out of terrain
## honor map_bounds). The box is convex, so the one outline covers it all.
## Also used by the Practice Range, which plays on the Spire's deck.
static func edge(parent: Node3D) -> void:
	Game.map_half = Vector2(Game.MAP_HALF_X, Game.MAP_HALF_Z)
	Game.map_bounds = Terrain.rim_bounds(Game.map_half)
	# Only the rim is fog-tinted here; drop the last map's materials.
	FogOverlay.tinted.clear()
	_deck(parent, Game.map_half)
	Terrain.rim_wall(parent, Game.map_half)


## Plates the whole walled area with Relay Prime's hull deck (Terrain's
## DECK_SHADER, no river, a lighter plaza round each base) over a slab with
## running lights, so the ground beside the lane reads as solid floor and the
## open nebula starts only outside the wall. The lane strip draws on top.
static func _deck(parent: Node3D, half: Vector2) -> void:
	# Out to the wall's outer face, so no nebula shows at its foot.
	var size := (half + Vector2.ONE * (Terrain.RIM_INSET + Terrain.RIM_THICK)) * 2.0
	var deck := MeshInstance3D.new()
	deck.name = "SpireDeck"
	var plane := PlaneMesh.new()
	plane.size = size
	deck.mesh = plane
	deck.position.y = 0.004
	var m := ShaderMaterial.new()
	m.shader = Terrain._shader(Terrain.DECK_SHADER)
	m.set_shader_parameter("hull_col", MapLook.DECK)
	m.set_shader_parameter("seam_col", MapLook.DECK_SEAM)
	m.set_shader_parameter("glow_col", DarkRelay.NEBULA)
	m.set_shader_parameter("blue_col", Game.team_color(Game.TEAM_BLUE))
	m.set_shader_parameter("red_col", Game.team_color(Game.TEAM_RED))
	var base_x := CORE_X
	m.set_shader_parameter("blue_base", Vector2(-base_x, 0.0))
	m.set_shader_parameter("red_base", Vector2(base_x, 0.0))
	m.set_shader_parameter("plaza_radius", BASE_PLAZA_RADIUS)
	# No river on this map: a negative half-width draws no channel or banks.
	m.set_shader_parameter("river_half", -10.0)
	m.set_shader_parameter("deck_half", half)
	deck.material_override = m
	deck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(deck)

	# The slab under the deck, so the map reads as a platform over the nebula.
	var slab := MeshInstance3D.new()
	slab.name = "SpireSlab"
	var box := BoxMesh.new()
	box.size = Vector3(size.x, 4.0, size.y)
	slab.mesh = box
	slab.position.y = -2.03
	slab.material_override = DarkRelay.hull_mat(DarkRelay.HULL.darkened(0.45))
	slab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(slab)
	# Running lights along the slab's sides.
	var strip_mat := DarkRelay.glow_mat(DarkRelay.UI_LINE, 1.6)
	for side in 4:
		var a := side * PI * 0.5
		var along_x := side % 2 == 0
		var s := MeshInstance3D.new()
		var sb := BoxMesh.new()
		sb.size = Vector3((size.x if along_x else size.y) * 0.96, 0.08, 0.04)
		s.mesh = sb
		s.material_override = strip_mat
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		s.rotation.y = a
		var off := (size.y if along_x else size.x) * 0.5 + 0.02
		s.position = Vector3(sin(a) * off, -0.8, cos(a) * off)
		parent.add_child(s)


## Size of the nebula floor. Bigger than the playable area so the camera
## never sees its edge.
const FLOOR_SIZE := Vector2(170.0 * LENGTH_SCALE, 90)

## Off-lane: open nebula. Near-black space with slow violet haze and a few
## faint stars.
const NEBULA_SHADER := """
shader_type spatial;
render_mode unshaded, shadows_disabled;

uniform vec3 void_col : source_color;
uniform vec3 haze_col : source_color;
varying vec3 world_pos;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
#AA
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 5; i++) { v += a * noise(p); p *= 2.03; a *= 0.5; }
	return v;
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz * 0.06;
	float t = TIME * 0.015;
	float h = fbm(p + vec2(t, -t * 0.6) + fbm(p * 1.7 - t) * 0.8);
	float haze = smoothstep(0.38, 0.85, h);
	vec3 col = mix(void_col, haze_col, haze * 0.55);
	// Sparse stars that twinkle slowly.
	vec2 sp = world_pos.xz * 0.8;
	vec2 cell = floor(sp);
	float s = hash(cell);
	vec2 center = vec2(hash(cell + 7.1), hash(cell + 3.3)) * 0.8 + 0.1;
	// Pixel width from the unbroken coordinate: fract() jumps at cell edges.
	float pw = max(length(fwidth(sp)), 1e-5);
	float dot_ = (1.0 - smoothstep(0.04 - max(0.02, pw * 0.7), 0.04 + max(0.02, pw * 0.7), length(fract(sp) - center))) * clamp(0.08 / pw, 0.0, 1.0);
	float star = step(0.9, s) * dot_ * (0.6 + 0.4 * sin(TIME * (1.0 + s * 3.0) + s * 40.0));
	col += vec3(0.75, 0.8, 1.0) * star * 0.8;
	ALBEDO = col;
}
"""

## The lane: dark hull plating with panel seams, team-lit guide strips along
## both edges (your color on your half) and a faint signal-white center line.
const LANE_SHADER := """
shader_type spatial;
render_mode shadows_disabled;

uniform vec3 hull_col : source_color;
uniform vec3 seam_col : source_color;
uniform vec3 blue_col : source_color;
uniform vec3 red_col : source_color;
uniform vec3 mid_col : source_color;
uniform float edge_glow = 3.0;
uniform float half_width = 3.5;
varying vec3 world_pos;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
#AA
#DETAIL

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 w = world_pos.xz;
	// Plates 2.5 m long, three across; each a slightly different shade (patched).
	vec2 plate = vec2(2.5, half_width * 2.0 / 3.0);
	vec2 cell = floor(w / plate);
	vec2 f = fract(w / plate);
	float seam = max(aa_line(min(f.x, 1.0 - f.x), 0.025), aa_line(min(f.y, 1.0 - f.y), 0.04));
	vec3 col = hull_col * (0.85 + 0.3 * hash(cell));
	col = mix(col, seam_col, seam * 0.8);
	// Lit Hull detail (MapLook): brushed plating and worn scratches.
	vec3 dt = ml_plane(world_pos.xz * 1.3);
	col *= dt.x;
	col = mix(col, hull_col * 1.35, dt.y * 0.35);
	// Guide strips: thin glowing bands just inside each edge.
	float edge = abs(w.y);
	float strip = aa_smooth(half_width - 0.3, half_width - 0.24, edge) * (1.0 - aa_smooth(half_width - 0.18, half_width - 0.12, edge));
	// A dark curb along each edge: the lane ends crisply against the deck
	// and the team strip glows over a dark channel on the light plating.
	col *= 1.0 - 0.72 * aa_smooth(half_width - 0.4, half_width - 0.32, edge);
	vec3 team = w.x < 0.0 ? blue_col : red_col;
	float fade = smoothstep(0.0, 6.0, abs(w.x));
	vec3 glow = team * strip * fade * edge_glow;
	// Center line so you can read how far the wave has pushed.
	float mid = aa_soft_line(0.05, 0.1, abs(w.x));
	glow += mid_col * mid * 0.9;
	ALBEDO = col;
	ROUGHNESS = 0.55 + dt.z;
	METALLIC = 0.3;
	EMISSION = glow;
}
"""


static func _ground(parent: Node3D) -> void:
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = FLOOR_SIZE
	ground.mesh = plane
	var neb := ShaderMaterial.new()
	neb.shader = Shader.new()
	neb.shader.code = ShaderAA.code(NEBULA_SHADER)
	neb.set_shader_parameter("void_col", DarkRelay.VOID)
	neb.set_shader_parameter("haze_col", DarkRelay.NEBULA.darkened(0.45))
	ground.material_override = neb
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(ground)

	var lane := MeshInstance3D.new()
	var strip := PlaneMesh.new()
	strip.size = Vector2(FOUNTAIN_X * 2.0, 7)
	lane.mesh = strip
	lane.position.y = 0.01
	var plating := ShaderMaterial.new()
	plating.shader = Shader.new()
	plating.shader.code = MapLook.shader_code(LANE_SHADER)
	plating.set_shader_parameter("hull_col", MapLook.LANE)
	plating.set_shader_parameter("seam_col", MapLook.LANE_SEAM)
	plating.set_shader_parameter("blue_col", Color(0.3, 0.55, 1.0))
	plating.set_shader_parameter("red_col", Color(1.0, 0.32, 0.28))
	plating.set_shader_parameter("mid_col", DarkRelay.SIGNAL)
	plating.set_shader_parameter("half_width", 3.5)
	lane.material_override = plating
	parent.add_child(lane)


static func _fountain(parent: Node3D, pos: Vector3, t: int) -> void:
	# The turret that stops spawn camping (entities/fountain_turret.gd).
	var turret := FountainTurret.new()
	turret.configure(t)
	parent.add_child(turret)
	turret.global_position = Vector3(pos.x, 0.0, pos.z)
	var team_col := Game.team_color(t)
	var mi := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 6.0
	disc.bottom_radius = 6.0
	disc.height = 0.04
	mi.mesh = disc
	mi.position = pos + Vector3(0, 0.03, 0)
	mi.material_override = Unit.make_ground_mat(Color(team_col, 0.08))
	parent.add_child(mi)

	# Glowing rim: the docking pad's edge lights.
	var rim := MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 5.9
	ring.outer_radius = 6.05
	rim.mesh = ring
	rim.position = pos + Vector3(0, 0.05, 0)
	rim.scale.y = 0.3
	rim.material_override = DarkRelay.glow_mat(team_col, 2.0)
	rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(rim)
