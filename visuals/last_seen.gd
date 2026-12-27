class_name LastSeen
extends Node3D
## Last-seen markers: when an enemy champion drops out of your team's sight,
## a fading ghost ring stays where they were for FADE seconds, with an arrow
## pointing the way they were moving. The minimap draws the same ghosts
## (ui/minimap.gd reads LastSeen.ghosts). Presentation only: it reads
## Game.can_see, so it works offline and online alike, and it only ever
## shows where your team last saw them, never where they are now.
##
## Lit Hull look: the ghost is an NpcCue marker in the enemy's team color
## (dashed edge, chevrons, a few motes drifting off it as it fades) with an
## ink-edged arrowhead pointing the way they were heading.

const FADE := 3.0
## Ghost marker radius (m) and peak alpha.
const RADIUS := 0.7
const ALPHA := 0.75

## Ghosts showing now: {unit, pos: Vector3, dir: Vector3 (flat, may be
## zero), left: float (seconds), color: Color, initial: String}.
static var ghosts: Array = []

## Per enemy champion (instance id): [seen last frame, last position,
## position a moment before, so the arrow follows recent movement].
var _track := {}
var _marks := {}
var _view_team := -1


func _ready() -> void:
	ghosts = []
	process_priority = 70


func _process(delta: float) -> void:
	var vt := Game.viewer_team()
	if vt != _view_team or (vt < 0 and not ghosts.is_empty()):
		_view_team = vt
		_track.clear()
		ghosts.clear()
		_draw_marks()
	if vt < 0 or Game.vision == null:
		return
	for u in Game.units:
		if not is_instance_valid(u) or not u.is_champion or u.team == vt:
			continue
		var id: int = u.get_instance_id()
		var seen: bool = u.alive and Game.can_see(vt, u)
		var tr: Array = _track.get(id, [false, u.global_position, u.global_position])
		if seen:
			var moved: Vector3 = u.global_position - tr[1]
			tr[2] = tr[1] if moved.length() > 0.02 else tr[2]
			tr[1] = u.global_position
			_drop(u)
		elif tr[0] and u.alive:
			var dir: Vector3 = tr[1] - tr[2]
			dir.y = 0.0
			ghosts.append({"unit": u, "pos": tr[1], "dir": dir.normalized() if dir.length() > 0.05 else Vector3.ZERO,
				"left": FADE, "color": u.team_color, "initial": u.unit_name.substr(0, 1)})
		if not u.alive:
			_drop(u)
		tr[0] = seen
		_track[id] = tr
	for g in ghosts:
		g.left -= delta
	if not ghosts.is_empty():
		ghosts = ghosts.filter(func(g): return g.left > 0.0 and is_instance_valid(g.unit))
	_draw_marks()


## Starts over (a replay jumped to another moment).
func forget() -> void:
	_track.clear()
	ghosts.clear()
	_draw_marks()


## Forgets any ghost of `u` (seen again, or dead).
func _drop(u) -> void:
	if not ghosts.is_empty():
		ghosts = ghosts.filter(func(g): return g.unit != u)


func _draw_marks() -> void:
	if ghosts.is_empty() and _marks.is_empty():
		return
	var live := {}
	for g in ghosts:
		var key: int = g.unit.get_instance_id()
		live[key] = true
		var m: Node3D = _marks.get(key)
		if m == null:
			m = _make_mark(g)
			_marks[key] = m
		m.global_position = Vector3(g.pos.x, 0.12, g.pos.z)
		if g.dir != Vector3.ZERO:
			m.look_at(m.global_position + g.dir, Vector3.UP)
		var a := ALPHA * clampf(g.left / FADE, 0.0, 1.0)
		var ring := m.get_node_or_null("CueMarker") as MeshInstance3D
		if ring != null:
			(ring.material_override as ShaderMaterial).set_shader_parameter("col", Color(g.color, a))
		var arrow := m.get_node_or_null("Arrow") as MeshInstance3D
		if arrow != null:
			arrow.transparency = 1.0 - a / ALPHA
	for key in _marks.keys():
		if not live.has(key):
			_marks[key].queue_free()
			_marks.erase(key)


## A ghost: an NpcCue marker in the enemy's color, with an ink-edged
## arrowhead in front (local -Z) when they were moving.
func _make_mark(g: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.name = "Ghost"
	add_child(root)
	NpcCue.marker(root, RADIUS, Color(g.color, ALPHA), 4, 0.0, 0.3)
	if g.dir != Vector3.ZERO:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_normal(Vector3.UP)
		# Ink underlay a little larger, then the arrowhead in team color.
		var c0 := Vector3(0, 0, -1.12)
		for layer in [[1.3, ArtDirection.INK, 0.0], [1.0, Color(g.color.lightened(0.15), 1.0), 0.004]]:
			var k: float = layer[0]
			var col: Color = layer[1]
			var lift: float = layer[2]
			var tip := c0 + (Vector3(0, 0, -1.48) - c0) * k
			var notch := c0 + (Vector3(0, 0, -1.0) - c0) * k
			var left := c0 + (Vector3(-0.34, 0, -0.84) - c0) * k
			var right := c0 + (Vector3(0.34, 0, -0.84) - c0) * k
			for v in [left, notch, tip, right, tip, notch]:
				st.set_color(col)
				st.add_vertex(v + Vector3(0, lift, 0))
		var arrow := MeshInstance3D.new()
		arrow.name = "Arrow"
		arrow.mesh = st.commit()
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.vertex_color_use_as_albedo = true
		mat.albedo_color = Color(1, 1, 1, ALPHA)
		arrow.material_override = mat
		arrow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(arrow)
	return root
