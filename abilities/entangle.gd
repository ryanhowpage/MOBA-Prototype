class_name Entangle
extends Node3D
## Damage sharing between two units: for `duration` seconds, `share` of the
## damage either end takes goes to the other one instead (after the other
## one's own resists), and both get `move_pct` move speed. With share 0.5 the
## pair splits everything evenly (Ansible's Quantum Pair). A reusable system:
## any ability can make one (see AbilityRunner "quantum_pair").
##
## The logic sets Unit.split_with / split_share / split_time on both ends a
## few times a second (Unit.take_damage moves the damage), so it ends on its
## own if either end dies or the node goes. Online clients build it with
## visual_only (the braided beam only); the server runs it ("tangle" effects).

const TICK := 0.2

var caster = null
var target = null
var team := 0
var ability: AbilityData = null
var share := 0.5
var move_pct := 0.0
var duration := 5.0
var fx_style := ""
var visual_only := false
var _time := 0.0
var _next_tick := 0.0
var _root: Node3D
var _strands: Array[MeshInstance3D] = []
var _knots: Array[MeshInstance3D] = []
var _col := Color(0.71, 0.55, 1.0)
var _accent := Color.WHITE


func _ready() -> void:
	if fx_style == "" and caster != null and is_instance_valid(caster) and ability != null:
		fx_style = FxCatalog.key_for(caster, ability)
	_build_visual()


func _process(delta: float) -> void:
	_time += delta
	if not visual_only:
		while _time >= _next_tick:
			_next_tick += TICK
			if not _tick():
				queue_free()
				return
	_animate()
	if _time >= duration:
		queue_free()


## The time left, for an online client joining partway.
func time_left() -> float:
	return maxf(0.0, duration - _time)


func _ends_ok() -> bool:
	return caster != null and target != null and is_instance_valid(caster) and is_instance_valid(target) \
		and caster.alive and target.alive


func _tick() -> bool:
	if not _ends_ok():
		return false
	var hold := TICK + 0.15
	for pair in [[caster, target], [target, caster]]:
		var u = pair[0]
		u.split_with = pair[1]
		u.split_share = share
		u.split_time = maxf(u.split_time, minf(hold, duration - _time + 0.05))
		if move_pct > 0.0:
			u.apply_haste(move_pct, 0.0, hold)
	return true


func _exit_tree() -> void:
	if visual_only:
		return
	# Let go at once rather than at the next decay.
	for u in [caster, target]:
		if u != null and is_instance_valid(u) and u.split_with != null and (u.split_with == caster or u.split_with == target):
			u.split_time = 0.0
			u.split_with = null


## Every live Entangle `u` is an end of.
static func on(u) -> Array:
	var out := []
	if Game.world == null or u == null:
		return out
	for n in Game.world.get_children():
		if n is Entangle and not n.is_queued_for_deletion() and (n.caster == u or n.target == u):
			out.append(n)
	return out


# ------------------------------------------------------------ visuals

func _build_visual() -> void:
	if not AbilityFx.enabled():
		return
	var rec := FxCatalog.recipe(fx_style, "quantum_pair")
	_col = rec.color
	_accent = rec.accent
	_root = Node3D.new()
	add_child(_root)
	# Two strands braided around each other, and four knots riding them.
	var cm := CylinderMesh.new()
	cm.top_radius = 0.035
	cm.bottom_radius = 0.035
	cm.height = 1.0
	cm.radial_segments = 6
	for i in 2:
		var mi := MeshInstance3D.new()
		mi.mesh = cm
		mi.material_override = DarkRelay.glow_mat(_col if i == 0 else _accent, 3.0)
		mi.top_level = true
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_root.add_child(mi)
		_strands.append(mi)
	var sm := SphereMesh.new()
	sm.radius = 0.09
	sm.height = 0.18
	var knot_mat := DarkRelay.glow_mat(Color.WHITE.lerp(_col, 0.4), 4.0)
	for i in 4:
		var k := MeshInstance3D.new()
		k.mesh = sm
		k.material_override = knot_mat
		k.top_level = true
		_root.add_child(k)
		_knots.append(k)


func _animate() -> void:
	if _root == null:
		return
	if caster == null or target == null or not is_instance_valid(caster) or not is_instance_valid(target):
		_root.visible = false
		return
	# The beam runs between the pair, so it would point at either end the
	# viewer can't see: draw it only while both are seen.
	if not (AbilityFx.viewer_sees(caster) and AbilityFx.viewer_sees(target)):
		_root.visible = false
		return
	_root.visible = true
	var p: Vector3 = caster.global_position + Vector3(0, 1.2, 0)
	var q: Vector3 = target.global_position + Vector3(0, 1.2, 0)
	var d := q - p
	if d.length() < 0.1:
		_root.visible = false
		return
	var side := d.cross(Vector3.UP).normalized()
	if side.length() < 0.1:
		side = Vector3.RIGHT
	for i in 2:
		# Each strand bows out to one side and back, swapping as it turns.
		var wob := sin(_time * 5.0 + PI * i) * 0.18
		var mid := (p + q) * 0.5 + side * wob + Vector3(0, cos(_time * 5.0 + PI * i) * 0.12, 0)
		_aim(_strands[i], p, mid, q)
	for i in _knots.size():
		var f := fmod(_time * 0.8 + float(i) / _knots.size(), 1.0)
		var pos := p.lerp(q, f) + side * sin(f * PI * 2.0 + _time * 5.0) * 0.18
		_knots[i].global_position = pos
		var pulse := 0.8 + 0.4 * sin(_time * 9.0 + i)
		_knots[i].scale = Vector3.ONE * pulse


## Stretches `mi` from `a` through `m` (bent at the middle, drawn as one
## straight piece from a to b, nudged toward m).
func _aim(mi: MeshInstance3D, a: Vector3, m: Vector3, b: Vector3) -> void:
	var c := (a + b) * 0.5
	var lift := m - c
	var from := a + lift * 0.6
	var to := b + lift * 0.6
	var d := to - from
	var l := d.length()
	if l < 0.05:
		mi.visible = false
		return
	mi.visible = true
	var up := d / l
	var x := up.cross(Vector3.FORWARD if absf(up.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	var z := x.cross(up).normalized()
	mi.global_transform = Transform3D(Basis(x, up * l, z), (from + to) * 0.5)
