class_name LaneMap
extends RefCounted
## Builds The Spire: one lane that swings through the middle in an S (the
## Switchback), with a lane tower, an inner tower, a gate, two core towers and
## a core per side, and a fountain behind each core. A straight base wall
## crosses the deck at each inner tower, which stands in the middle of the
## wall's opening; the gate (super minions while it is down) is just inside.
## The core towers stand either side of the lane in front of the core; both
## must fall before the core can be hit, as on every map. A rim wall runs
## round the deck (edge) and nobody can leave it.
##
##   blue fountain  core  core twrs  gate  inner|wall   outer      outer   wall|inner  gate  core twrs  core  red fountain
##     -58.1      -50.4    -44.4    -39.6   -33.6     (-15.5,11) (15.5,-11)  33.6      39.6    44.4    50.4     58.1
##
## The map is the same for both teams turned half way round (turned): red's
## copy of a point (x, z) is (-x, -z). Everything below is blue's half. Each
## team's outer tower guards its own side of the bend, and the ground behind
## that tower is its home yard: two camps, brush and two doors in the base
## wall that only that team can walk through (Game.team_doors). So a team
## pushed back to its base still has camps to take and more ways out than the
## one opening the enemy waits at.
##
## The end walls stand at Game.MAP_HALF_X = 65.6 (inner face 66.1), behind the
## base plazas. The deck is 44 m wide between the side clamp lines
## (HALF.y = 22). The Practice Range keeps its own narrower deck
## (Game.MAP_HALF_Z), with the same floor and rim (_ground, edge).

## Half-size of The Spire's deck between the clamp lines (Game.map_half).
const HALF := Vector2(Game.MAP_HALF_X, 22.0)
## How much longer The Spire's lane is than its first layout (fountains 92 m
## apart at 1.0, 110.4 m at 1.2).
const LENGTH_SCALE := 1.2
## Blue's outer tower, on the lane's south bend.
const OUTER := Vector2(-15.5, 11.0)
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
const LANE_WIDTH := 7.0
## Blue's half of the lane from its minion spawn to the middle: straight out
## of the base, down the south side past the outer tower, then across the
## middle to red's half. 113 m in all, so the waves meet 17.7 s after they
## spawn (3.2 m/s), well inside the 30 s wave interval.
const LANE_HALF: PackedVector2Array = [
	Vector2(-MINION_SPAWN_X, 0.0), Vector2(-35.0, 0.0), Vector2(-32.3, 0.7), Vector2(-30.4, 2.4),
	Vector2(-24.6, 9.4), Vector2(-22.0, 11.0), Vector2(-9.5, 11.0), Vector2(-7.0, 9.6),
]
## Brush (static clouds, see core/sight_blockers.gd), as rectangles on the
## ground plane (x, z, width, depth): the strip between the yard's long block
## and the rim, the outside of the bend past the outer tower, and one just
## outside the base wall beside the south door.
const BRUSH: Array[Rect2] = [
	Rect2(-9.0, -22.5, 3.5, 6.0),
	Rect2(-13.0, 16.0, 7.0, 6.5),
	Rect2(-33.2, 11.0, 4.7, 6.2),
]
## The lighter plaza round each base (the deck shader), centered on the core:
## 15.2 m, 1.6x the first plaza, so it takes in the core towers, the core and
## the fountain and stops just behind the base wall.
const BASE_PLAZA_RADIUS := 15.2
## The base wall: straight across the deck at the inner tower (x = +-INNER_X),
## with the tower in the middle of a BASE_CHOKE_WIDTH opening, 4.5 m clear on
## each side of it (map/base_walls.gd).
const BASE_CHOKE_WIDTH := 12.8
## Blue's two doors in its base wall, as (z from, z to): one into the home
## yard in the north, one behind the outer tower in the south. Only blue walks
## through them; the other team is stopped as by a wall.
const DOORS: Array[Vector2] = [Vector2(-15.5, -11.5), Vector2(17.2, 20.8)]
## The gate (super-minion spawner, entities/lane_gate.gd): 6 m inside the
## choke, between the inner tower and the core towers.
const GATE_X := INNER_X + 6.0
const COVER_HEIGHT := 1.6
## Blue's home camps, in the yard north of its half of the lane: about 11 s
## from its own fountain and 20 s from the enemy's.
const HOME_CAMPS: Array[Vector2] = [Vector2(-18.5, -9.0), Vector2(-14.5, -17.5)]
const CAMP_DATA: CampData = preload("res://data/map/spire_camp.tres")
const GATE_HP := 3000.0
const GATE_ARMOR := 30.0


## Red's copy of a point on blue's half: the map turned half way round.
static func turned(p: Vector2, team: int) -> Vector2:
	return p if team == Game.TEAM_BLUE else -p


static func _at(p: Vector2, team: int) -> Vector3:
	var q := turned(p, team)
	return Vector3(q.x, 0.0, q.y)


## The whole lane, from blue's minion spawn to red's.
static func lane_points() -> PackedVector3Array:
	var out := PackedVector3Array()
	for p in LANE_HALF:
		out.append(_at(p, Game.TEAM_BLUE))
	for i in LANE_HALF.size():
		out.append(_at(LANE_HALF[LANE_HALF.size() - 1 - i], Game.TEAM_RED))
	return out


static func build(parent: Node3D) -> Dictionary:
	# The single lane as a path, so minions and bots use the same code as on
	# the three-lane map.
	var points := lane_points()
	SpireLook.ground(parent, _plated(points), LANE_WIDTH, HALF)
	edge(parent, HALF, SpireLook.FROST_MAP, false)
	var lane := Lane.new("Middle", points, LANE_WIDTH)
	var result := {}
	for t in [Game.TEAM_BLUE, Game.TEAM_RED]:
		var outer := Tower.new()
		outer.configure(t)
		parent.add_child(outer)
		outer.global_position = _at(OUTER, t)

		var inner := Tower.new()
		inner.configure(t, TowerRules.INNER)
		inner.prerequisite = outer
		parent.add_child(inner)
		inner.global_position = _at(Vector2(-INNER_X, 0.0), t)

		# Behind the inner tower: the gate. While it is down the other team's
		# minions spawn as super minions (core/main.gd).
		var core_towers: Array = []
		var gate := make_gate(parent, t, lane, inner)

		for z in [-CORE_TOWER_Z, CORE_TOWER_Z]:
			var ct := Tower.new()
			ct.configure(t, TowerRules.CORE)
			ct.prerequisite = gate
			parent.add_child(ct)
			ct.global_position = _at(Vector2(-CORE_TOWER_X, z), t)
			core_towers.append(ct)

		var core := CoreStructure.new()
		core.configure(t)
		core.prerequisite = core_towers
		parent.add_child(core)
		core.global_position = _at(Vector2(-CORE_X, 0.0), t)

		var fountain := _at(Vector2(-FOUNTAIN_X, 0.0), t)
		var spawn := _at(Vector2(-MINION_SPAWN_X, 0.0), t)
		_fountain(parent, fountain, t)
		result[t] = {
			"fountain": fountain,
			"minion_spawn": spawn,
			"minion_spawns": [spawn],
			"outer": outer,
			"inner": inner,
			"gates": [gate],
			"core_towers": core_towers,
			"core": core,
		}
		lane.structures[t] = [outer, inner, gate]
	result["lanes"] = [lane]
	# The fog of war is drawn on the deck only: nothing to hide in the open sky.
	result["fog_size"] = SpireLook.plate_size(HALF)
	_beacon(parent, result)
	Game.lanes = [lane]
	Game.floor_size = FLOOR_SIZE
	# The base walls and the cover blocks: the map's one LaneWalls (they block
	# walking and sight). The doors are gaps in it, closed per team.
	var walls := base_wall_segments()
	var blocks := cover_blocks()
	Game.walls = LaneWalls.new(walls, BaseWalls.THICKNESS, PackedVector3Array(), HALF.x, blocks)
	TeamDoors.install(doors(), walls, BaseWalls.THICKNESS, HALF.x, blocks)
	BaseWalls.build(parent, walls, func(p: Vector3) -> Color: return Game.team_color(Game.TEAM_BLUE if p.x < 0.0 else Game.TEAM_RED))
	SpireLook.base_walls(parent)
	TeamDoors.draw(parent)
	SpireLook.cover(parent, blocks, COVER_HEIGHT)
	_camps(parent, result)
	Game.map_info = result
	_brush(parent)
	return result


## `t`'s gate, standing (also how a destroyed one comes back:
## LaneGate.rebuild).
static func make_gate(parent: Node, t: int, lane: Lane, inner) -> LaneGate:
	var gate := LaneGate.new()
	gate.configure(t, GATE_HP, GATE_ARMOR)
	gate.prerequisite = inner
	gate.lane = lane
	parent.add_child(gate)
	gate.global_position = _at(Vector2(-GATE_X, 0.0), t)
	gate.face_point(_at(Vector2(100.0, 0.0), t))
	return gate


## The lane's plating runs on through the bases to the fountains.
static func _plated(points: PackedVector3Array) -> PackedVector3Array:
	var out := PackedVector3Array([_at(Vector2(-FOUNTAIN_X, 0.0), Game.TEAM_BLUE)])
	out.append_array(points)
	out.append(_at(Vector2(-FOUNTAIN_X, 0.0), Game.TEAM_RED))
	return out


## `poly` (on blue's half) for both teams, wound clockwise as LaneWalls and
## the brush expect.
static func _both(poly: PackedVector2Array, out: Array[PackedVector2Array]) -> void:
	for t in [Game.TEAM_BLUE, Game.TEAM_RED]:
		var img := PackedVector2Array()
		for v in poly:
			img.append(turned(v, t))
		if not Geometry2D.is_polygon_clockwise(img):
			img.reverse()
		out.append(img)


static func _corners(r: Rect2) -> PackedVector2Array:
	return PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])


## The Spire's six brush patches (BRUSH for both teams).
static func brush_patches() -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	for r in BRUSH:
		_both(_corners(r), out)
	return out


## The brush, into Game.clouds for vision and drawn like Relay Prime's clouds.
static func _brush(parent: Node3D) -> void:
	var clouds := brush_patches()
	Game.clouds = clouds
	if not Game.presentation:
		return
	var root := Node3D.new()
	root.name = "SpireBrush"
	parent.add_child(root)
	Terrain._clouds(root, clouds)
	SpireLook.reeds(root, clouds)


## Both base walls: straight across the deck at each inner tower, into the
## rim on both sides, with the opening round the tower and the doors.
static func base_wall_segments() -> PackedVector4Array:
	var end := HALF.y + Terrain.RIM_INSET + 0.4
	var gaps: Array[Vector2] = [Vector2(-BASE_CHOKE_WIDTH, BASE_CHOKE_WIDTH) * 0.5]
	gaps.append_array(DOORS)
	gaps.sort()
	var out := PackedVector4Array()
	for t in [Game.TEAM_BLUE, Game.TEAM_RED]:
		var z := -end
		for gap in gaps + [Vector2(end, end)]:
			var a := turned(Vector2(-INNER_X, z), t)
			var b := turned(Vector2(-INNER_X, gap.x), t)
			out.append(Vector4(a.x, a.y, b.x, b.y))
			z = gap.y
	return out


## Every team's doors: {"team", "a", "b"}, from wall end to wall end.
static func doors() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for t in [Game.TEAM_BLUE, Game.TEAM_RED]:
		for d in DOORS:
			out.append({"team": t, "a": turned(Vector2(-INNER_X, d.x), t), "b": turned(Vector2(-INNER_X, d.y), t)})
	return out


## Cover: solid hull blocks (they block walking and sight, and units path
## round them like Relay Prime's jungle blocks). The big wedge fills the
## inside of the bend, so each yard is its own room; the small ones give
## corners to juke round. Every gap is 2 m or more. Plain outlines: each
## outward corner is a pathing waypoint (map/lane_walls.gd), and every extra
## corner makes path queries slower. Built here, not in a constant: a typed
## constant array of PackedVector2Array read back stray corners and froze
## matches.
static func cover_blocks() -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	# The wedge between the lane and the home yard.
	_both(PackedVector2Array([Vector2(-24.5, -1.5), Vector2(-19.0, 5.0), Vector2(-10.5, 5.0),
		Vector2(-6.5, 0.0), Vector2(-9.5, -3.2), Vector2(-23.0, -3.2)]), out)
	# The yard's far side, toward the middle.
	_both(_corners(Rect2(-9.0, -16.5, 3.5, 7.5)), out)
	# Between the yard's two camps and the door.
	_both(_corners(Rect2(-25.0, -18.5, 3.5, 3.9)), out)
	# South of the outer tower, on the way to the south door.
	_both(_corners(Rect2(-23.0, 17.2, 4.5, 2.4)), out)
	# Just outside the base opening, north of the lane.
	_both(_corners(Rect2(-33.0, -7.6, 5.2, 2.0)), out)
	return out


## Each team's two home camps (HOME_CAMPS, CAMP_DATA). `side` is the team
## whose yard they stand in; anyone can take them.
static func _camps(parent: Node3D, result: Dictionary) -> void:
	var camps: Array = []
	for t in [Game.TEAM_BLUE, Game.TEAM_RED]:
		for p in HOME_CAMPS:
			var c := JungleCamp.new()
			c.setup(CAMP_DATA, false)
			c.side = t
			parent.add_child(c)
			c.global_position = _at(p, t)
			camps.append(c)
	result["camps"] = camps


## The Spire Beacon (Game.mode_rules().reactor, data/spire_beacon.tres): a
## capture objective at mid-lane, where the waves meet, or where a team's outer
## tower stood while that team is behind on towers. Main ticks it, since The
## Spire has no team systems. Also marks it as a pit for the minimap.
static func _beacon(parent: Node3D, result: Dictionary) -> void:
	var rules: ReactorRules = Game.mode_rules().reactor
	if rules == null:
		return
	var beacon := CaptureReactor.new()
	beacon.name = "SpireBeacon"
	beacon.setup(rules)
	parent.add_child(beacon)
	beacon.global_position = Vector3.ZERO
	beacon.sites = {-1: Vector3.ZERO, Game.TEAM_BLUE: _at(OUTER, Game.TEAM_BLUE), Game.TEAM_RED: _at(OUTER, Game.TEAM_RED)}
	result["reactor"] = beacon
	result["pits"] = {"reactor": Vector3.ZERO, "radius": rules.radius}


## The Spire's edge: a plated rim wall (SpireLook.rim) round the box of
## half-extents `half`, and Game.map_bounds at its inner face, so walks,
## dashes, blinks, leaps, knockbacks and pulls all end on the deck instead of
## out in the nebula (every clamp and each unit's per-frame push out of terrain
## honor map_bounds). The box is convex, so the one outline covers it all.
## Also used by the Practice Range, which plays on a deck like the Spire's
## with a `straight_lane` down the middle.
static func edge(parent: Node3D, half := Vector2(Game.MAP_HALF_X, Game.MAP_HALF_Z), frost: Texture2D = SpireLook.RANGE_FROST_MAP, straight_lane := true) -> void:
	Game.map_half = half
	Game.map_bounds = Terrain.rim_bounds(half)
	# Only the rim is fog-tinted here; drop the last map's materials.
	FogOverlay.tinted.clear()
	# Plates the whole walled area, over a slab with the spire's structure
	# below it, so the ground beside the lane reads as solid floor and the open
	# sky starts only outside the wall. The lane strip draws on top.
	SpireLook.deck(parent, half, CORE_X, BASE_PLAZA_RADIUS, LANE_WIDTH * 0.5 if straight_lane else -1.0, frost)
	SpireLook.rim(parent, half, frost != SpireLook.RANGE_FROST_MAP)


## Size of the nebula floor. Bigger than the playable area so the camera
## never sees its edge.
const FLOOR_SIZE := Vector2(170.0 * LENGTH_SCALE, 90)


## The Practice Range's floor: the lane plating straight along x.
static func _ground(parent: Node3D) -> void:
	SpireLook.ground(parent, PackedVector3Array([Vector3(-FOUNTAIN_X, 0, 0), Vector3(FOUNTAIN_X, 0, 0)]), LANE_WIDTH,
		Vector2(Game.MAP_HALF_X, Game.MAP_HALF_Z), SpireLook.RANGE_FROST_MAP)


static func _fountain(parent: Node3D, pos: Vector3, t: int) -> void:
	# The turret that stops spawn camping (entities/fountain_turret.gd).
	var turret := FountainTurret.new()
	turret.configure(t)
	parent.add_child(turret)
	turret.global_position = Vector3(pos.x, 0.0, pos.z)
	if not Game.presentation:
		return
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

	# The docking pad's edge (Lit Hull cue style, visuals/npc_cue.gd): a
	# dashed team edge crawling slowly, inward ticks and a few motes
	# circling it, instead of a plain glowing circle.
	var edge := Node3D.new()
	edge.name = "FountainEdge"
	parent.add_child(edge)
	edge.global_position = Vector3(pos.x, 0.0, pos.z)
	NpcCue.marker(edge, 6.0, Color(team_col, 0.75), 10, 0.05, 0.06)
