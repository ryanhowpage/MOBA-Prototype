class_name TeamDoors
extends Node3D
## Doors in a base wall that only one team walks through (The Spire's home
## yards, map/lane_map.gd). A door is a gap in Game.walls, so its own team
## walks and finds its way through it like any opening. To every other team it
## is a wall: Game.walls_for() gives them a copy of the walls with the door
## closed to find a way round, and stop() holds them at its face.
##
## Doors only block walking, as walls do: dashes, blinks, knockbacks and shots
## pass over them, and whoever lands in one is put out on the nearer side.
## They don't block sight. Maps without doors leave Game.team_doors empty and
## pay nothing for any of this.
##
## This node draws them: a low curtain of light between the wall's two posts
## and a sill on the deck, in the owner's color, thin when you can walk through
## and barred when you can't.

const HEIGHT := 1.45

var _mats: Array[ShaderMaterial] = []
var _teams: PackedInt32Array = []
var _shown_for := -99


## Sets the map's doors ({"team", "a", "b"}, from wall end to wall end) and
## each team's walls: `open` (the wall pieces with the gaps) plus every door
## that isn't theirs.
static func install(doors: Array[Dictionary], open: PackedVector4Array, thickness: float, map_half: float, blocks: Array[PackedVector2Array]) -> void:
	Game.team_walls = []
	for team in Game.TEAM_NEUTRAL + 1:
		var segs := open.duplicate()
		for d in doors:
			if d.team != team:
				segs.append(Vector4(d.a.x, d.a.y, d.b.x, d.b.y))
		Game.team_walls.append(LaneWalls.new(segs, thickness, PackedVector3Array(), map_half, blocks))
	Game.team_doors = doors


## Puts `unit` back on the side of any closed door it walked into. `from`
## (where this step began) says which side that is; without it, the nearer.
static func stop(unit, from = null) -> void:
	var p := Vector2(unit.global_position.x, unit.global_position.z)
	var reach: float = Game.walls.half + unit.radius
	for d in Game.team_doors:
		if d.team == unit.team:
			continue
		var a: Vector2 = d.a
		var along: Vector2 = d.b - a
		var length := along.length()
		along /= length
		var side := along.orthogonal()
		var off := (p - a).dot(side)
		var was := off
		if from is Vector3:
			was = (Vector2(from.x, from.z) - a).dot(side)
		if absf(off) >= reach and was * off >= 0.0:
			continue
		# The walls hold units past the door's ends. A step that crossed the
		# whole door is judged where it crossed.
		var t := (p - a).dot(along)
		if was * off < 0.0:
			t = lerpf((Vector2(from.x, from.z) - a).dot(along), t, was / (was - off))
		if t < 0.0 or t > length:
			continue
		p += side * ((reach if was >= 0.0 else -reach) - off)
		unit.global_position = Vector3(p.x, unit.global_position.y, p.y)


## `p` (where a unit of `team` wants to walk), moved out of any door closed to
## it, to the side of the door it is on. A spot inside one can't be reached, and
## the way there would be a straight line into the first wall.
static func goal_outside(team: int, p: Vector3, radius: float) -> Vector3:
	var q := Vector2(p.x, p.z)
	var reach: float = Game.walls.half + radius + 0.02
	for d in Game.team_doors:
		if d.team == team:
			continue
		var on := Geometry2D.get_closest_point_to_segment(q, d.a, d.b)
		if q.distance_to(on) >= reach:
			continue
		var side: Vector2 = (d.b - d.a).normalized().orthogonal()
		q = on + side * (reach if (q - on).dot(side) >= 0.0 else -reach)
	return Vector3(q.x, p.y, q.y)


## True if a unit of `team` standing at `p` (`radius` wide) is clear of every
## door closed to it.
static func clear(team: int, p: Vector2, radius: float) -> bool:
	for d in Game.team_doors:
		if d.team != team and p.distance_to(Geometry2D.get_closest_point_to_segment(p, d.a, d.b)) < Game.walls.half + radius - 0.01:
			return false
	return true


# --------------------------------------------------------------- the look

## The curtain: a slab of light as deep as DEPTH, so it shows from the game's
## camera, which looks along the base walls.
const CURTAIN := """
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, depth_draw_never;
uniform vec3 col : source_color;
uniform float height = 1.45;
// 0: you can walk through it. 1: closed to you.
uniform float shut = 0.0;
varying vec3 at;
varying float top;
void vertex() {
	at = VERTEX;
	top = step(0.5, NORMAL.y);
}
void fragment() {
	float up = at.y / height + 0.5;
	// Lines of light climbing slowly, brightest at the foot.
	float rise = fract(up * 5.0 - TIME * 0.35);
	float line = smoothstep(0.0, 0.12, rise) * (1.0 - smoothstep(0.18, 0.5, rise));
	float a = mix(0.2, 0.06, up) + line * 0.14 * (1.0 - up);
	// Closed: slanted bars, so it reads as shut without the color.
	float bar = abs(fract((at.x + at.z + up * 1.45) / 0.72) - 0.5) * 2.0;
	float w = fwidth(bar);
	a += shut * (0.14 + 0.5 * smoothstep(0.55 - w, 0.55 + w, bar));
	// The rail along the top.
	a = mix(a, 0.3 + 0.6 * shut, top);
	ALBEDO = col;
	ALPHA = clamp(a, 0.0, 0.92);
}
"""
## The sill on the deck: chevrons leading through a door you can use, slanted
## bars before one you can't.
const SILL := """
shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never;
uniform vec3 col : source_color;
uniform vec2 half_size = vec2(2.0, 1.7);
uniform float shut = 0.0;
varying vec2 at;
void vertex() {
	at = VERTEX.xz;
}
void fragment() {
	vec2 d = half_size - abs(at);
	float w = fwidth(at.x) + fwidth(at.y);
	float out_from = abs(at.y);
	float chev = abs(fract((out_from + abs(at.x) * 0.55) / 1.1) - 0.5) * 2.0;
	float open_look = smoothstep(0.62 - w, 0.62 + w, chev) * (1.0 - smoothstep(1.0, 1.4, abs(at.x)));
	float bars = abs(fract((at.x + at.y) / 0.9) - 0.5) * 2.0;
	float shut_look = smoothstep(0.5 - w, 0.5 + w, bars);
	float edge = 1.0 - smoothstep(0.08, 0.08 + w, min(d.x, d.y));
	float a = mix(open_look * 0.42, shut_look * 0.5, shut) * (1.0 - 0.75 * out_from / half_size.y);
	ALBEDO = col;
	ALPHA = clamp(a + edge * 0.55 * (1.0 - 0.6 * out_from / half_size.y), 0.0, 0.85);
}
"""
const DEPTH := 0.36
## How far the sill runs out each side of the door.
const SILL_OUT := 1.7

static var _shaders := {}


static func _mat(code: String, params: Dictionary) -> ShaderMaterial:
	if not _shaders.has(code):
		_shaders[code] = Shader.new()
		_shaders[code].code = code
	var m := ShaderMaterial.new()
	m.shader = _shaders[code]
	for k in params:
		m.set_shader_parameter(k, params[k])
	return m


## Draws Game.team_doors under `parent`.
static func draw(parent: Node3D) -> void:
	if not Game.presentation or Game.team_doors.is_empty():
		return
	var root := TeamDoors.new()
	root.name = "TeamDoors"
	# The minimap draws the doors itself (ui/minimap.gd).
	root.add_to_group(SpireLook.NO_MINIMAP)
	parent.add_child(root)
	for d in Game.team_doors:
		var a := Vector3(d.a.x, 0.0, d.a.y)
		var b := Vector3(d.b.x, 0.0, d.b.y)
		var width := a.distance_to(b) - BaseWalls.THICKNESS
		var col := Game.team_color(d.team)
		var curtain := BoxMesh.new()
		curtain.size = Vector3(width, HEIGHT, DEPTH)
		var sill := PlaneMesh.new()
		sill.size = Vector2(width, SILL_OUT * 2.0)
		root._add(curtain, _mat(CURTAIN, {"col": col, "height": HEIGHT}), (a + b) * 0.5 + Vector3(0, HEIGHT * 0.5 + 0.02, 0), b - a, d.team)
		root._add(sill, _mat(SILL, {"col": col, "half_size": sill.size * 0.5}), (a + b) * 0.5 + Vector3(0, 0.03, 0), b - a, d.team)


func _add(mesh: Mesh, m: ShaderMaterial, at: Vector3, along: Vector3, team: int) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = at
	mi.rotation.y = atan2(-along.z, along.x)
	add_child(mi)
	_mats.append(m)
	_teams.append(team)


func _process(_delta: float) -> void:
	var viewer := Game.viewer_team()
	if viewer == _shown_for:
		return
	_shown_for = viewer
	for i in _mats.size():
		_mats[i].set_shader_parameter("shut", 0.0 if viewer < 0 or viewer == _teams[i] else 1.0)
