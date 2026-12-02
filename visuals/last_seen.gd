class_name LastSeen
extends Node3D
## Last-seen markers: when an enemy champion drops out of your team's sight,
## a fading ghost ring stays where they were for FADE seconds, with an arrow
## pointing the way they were moving. The minimap draws the same ghosts
## (ui/minimap.gd reads LastSeen.ghosts). Presentation only: it reads
## Game.can_see, so it works offline and online alike.

const FADE := 3.0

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
	ghosts = ghosts.filter(func(g): return g.left > 0.0 and is_instance_valid(g.unit))
	_draw_marks()


## Forgets any ghost of `u` (seen again, or dead).
func _drop(u) -> void:
	ghosts = ghosts.filter(func(g): return g.unit != u)


func _draw_marks() -> void:
	var live := {}
	for g in ghosts:
		var key: int = g.unit.get_instance_id()
		live[key] = true
		var m: MeshInstance3D = _marks.get(key)
		if m == null:
			m = _make_mark(g)
			_marks[key] = m
		m.global_position = Vector3(g.pos.x, 0.12, g.pos.z)
		if g.dir != Vector3.ZERO:
			m.look_at(m.global_position + g.dir, Vector3.UP)
		(m.material_override as StandardMaterial3D).albedo_color.a = 0.55 * clampf(g.left / FADE, 0.0, 1.0)
	for key in _marks.keys():
		if not live.has(key):
			_marks[key].queue_free()
			_marks.erase(key)


## A flat ring with a short arrowhead in front (local -Z), in the enemy's
## color.
func _make_mark(g: Dictionary) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r0 := 0.55
	var r1 := 0.72
	var n := 24
	for i in n:
		var a0 := TAU * i / n
		var a1 := TAU * (i + 1) / n
		var q := [Vector3(cos(a0) * r0, 0, sin(a0) * r0), Vector3(cos(a0) * r1, 0, sin(a0) * r1),
			Vector3(cos(a1) * r1, 0, sin(a1) * r1), Vector3(cos(a1) * r0, 0, sin(a1) * r0)]
		for k in [0, 1, 2, 0, 2, 3]:
			st.add_vertex(q[k])
	if g.dir != Vector3.ZERO:
		for v in [Vector3(-0.35, 0, -0.85), Vector3(0.35, 0, -0.85), Vector3(0, 0, -1.45)]:
			st.add_vertex(v)
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = Color(g.color, 0.55)
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m
