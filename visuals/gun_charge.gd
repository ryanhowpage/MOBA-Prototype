class_name GunCharge
extends RefCounted
## The light that runs through a gun as it fires: up the open rails, vents or
## coils from the breech, out of the muzzle with the shot, then the tail
## drains out after it. Looks only: it never delays or changes a shot.
##
## A Voyager's model owns one per gun and calls it from the hooks that already
## reach every client, so it needs nothing in the network protocol:
##
##   var _laser: GunCharge
##   _laser = GunCharge.new(self, _gun, {"path": [breech, muzzle], "color": c})  # end of _build()
##   func update_state(...):  super(...); _laser.update(delta, winding_up)
##   func on_attack():        super(); _laser.fire()            # the shot just left
##   func on_cast(kind):      super(kind); _laser.cast(1.5)     # an ability with no wind-up
##
## Options (all but `path` may be left out):
##   path     points from breech to muzzle, in the gun node's space (2 or more)
##   shape    "channel" (one beam), "rails" (a strand each side, `gap` apart)
##            or "vents" (light shows only at `openings`)
##   openings places on the path (gun space) that flare as the light passes:
##            coils, vents, windows. At most 8.
##   shot     "beam" (fills the gun), "slug" (a short bolt) or "plasma" (a ball)
##   radius   half the width of the gap the light runs through: one number, or
##            one per path point where the gap changes. The beam never gets
##            wider; a stronger shot fills more of the gap and burns brighter.
##   color, gap, exit (seconds after the release the light leaves the
##   muzzle; leave it at 0 when the pose kicks the gun at the release)
##
## Its nodes are made on the first shot, not in _build(), so a sculpted mesh's
## fingerprint never sees them. Without a display it does nothing.

const RINGS := 40
const SIDES := 10
## How long the tail takes to leave after the front has.
const DRAIN := 0.2
## A wind-up that ends without a shot lets the light die this fast.
const FIZZLE := 0.12
const FLASH := 0.16
const BODY := {"beam": 1.0, "slug": 0.3, "plasma": 0.12}
const FADE := {"beam": 0.3, "slug": 0.22, "plasma": 0.08}

enum { IDLE, CHARGING, LEAVING, DRAINING, FIZZLING }

## Tests turn this on to run it without a display.
static var force := false

var model: Node3D
var gun: Node3D
var path := PackedVector3Array()
var shape := "channel"
var shot := "beam"
var color := Color(0.35, 0.95, 1.0)
var radii := PackedFloat32Array([0.06])
var gap := 0.05
var exit := 0.0
var openings := PackedVector3Array()

## Where the light's front and back are now (0 breech, 1 muzzle).
var head := 0.0
var tail := 0.0
var phase := IDLE

var _dists := PackedFloat32Array()
var _marks := PackedFloat32Array()
var _power := 1.0
var _gain := 0.0
var _speed := 0.0
var _flash := 0.0
var _waited := 0.0
var _root: Node3D
var _beam_mat: ShaderMaterial
var _front: MeshInstance3D
var _muzzle: MeshInstance3D
var _flares: Array[MeshInstance3D] = []
var _light: OmniLight3D
var _sparks: CPUParticles3D

static var _quad: QuadMesh


func _init(owner: Node3D, gun_node: Node3D, options: Dictionary) -> void:
	model = owner
	gun = gun_node
	path = PackedVector3Array(options["path"])
	shape = options.get("shape", shape)
	shot = options.get("shot", shot)
	color = options.get("color", color)
	var r = options.get("radius", 0.06)
	radii = PackedFloat32Array(r if r is Array or r is PackedFloat32Array else [r])
	gap = options.get("gap", gap)
	exit = options.get("exit", exit)
	openings = PackedVector3Array(options.get("openings", []))
	_dists = PackedFloat32Array([0.0])
	for i in range(1, path.size()):
		_dists.append(_dists[i - 1] + path[i].distance_to(path[i - 1]))
	for o in openings:
		if _marks.size() < 8:
			_marks.append(_nearest(o))


## Seconds the unit wearing `m` winds up an attack, or `fallback` for a model
## on its own (menus, previews).
static func windup_time(m: Node, fallback := 0.15) -> float:
	var n := m.get_parent()
	while n != null:
		if "windup_fraction" in n and n.has_method("current_attack_speed"):
			return maxf(float(n.windup_fraction) / maxf(n.current_attack_speed(), 0.01), 0.02)
		n = n.get_parent()
	return fallback


## Every frame, with whether an attack is winding up now.
func update(delta: float, winding: bool) -> void:
	if winding and phase in [IDLE, DRAINING, FIZZLING] and _shown():
		_start(1.0)
		phase = CHARGING
		# The front reaches the muzzle at the release (or `exit` later) and
		# leaves with the shot.
		var windup := windup_time(model)
		_speed = 1.0 / (windup + exit)
	if phase == IDLE and _flash <= 0.0:
		return
	_flash = maxf(_flash - delta / FLASH, 0.0)
	match phase:
		CHARGING:
			head = minf(head + _speed * delta, 0.97)
			_gain = lerpf(0.6, 1.0, head)
			if winding:
				_waited = 0.0
			else:
				_waited += delta
				if _waited > 0.05:
					phase = FIZZLING
		LEAVING:
			head = minf(head + _speed * delta, 1.0)
			_gain = 1.0
			if head >= 1.0:
				_leave()
		DRAINING:
			tail = minf(tail + delta / (DRAIN * (0.75 + 0.25 * _power)), 1.0)
			_gain = 1.0 - 0.5 * tail
			if tail >= 1.0:
				phase = IDLE
		FIZZLING:
			_gain -= delta / FIZZLE
			if _gain <= 0.0:
				phase = IDLE
	if phase in [CHARGING, LEAVING]:
		tail = maxf(head - float(BODY.get(shot, 1.0)), 0.0)
	_draw()


## The attack was released: the light runs the rest of the way and leaves.
## `power` makes it thicker and brighter (1 is a normal attack).
func fire(power := 1.0) -> void:
	_run(power, maxf(exit, 0.001) if phase == CHARGING else maxf(exit, 0.04), phase == CHARGING)


## A shot with no wind-up: the light runs the whole gun in `lead` seconds.
## Match it to the moment the pose kicks.
func cast(power := 1.0, lead := 0.04) -> void:
	_run(power, lead, false)


## True while any light is still in the gun: hold the barrel on the firing
## line until it has left.
func busy() -> bool:
	return phase in [CHARGING, LEAVING, DRAINING]


## Drops the light at once (death, a hidden or replaced gun).
func stop() -> void:
	phase = IDLE
	_flash = 0.0
	if _root != null and is_instance_valid(_root):
		_root.visible = false


func _run(power: float, seconds: float, from_charge: bool) -> void:
	if not _shown():
		return
	if from_charge:
		_power = power
	else:
		_start(power)
	phase = LEAVING
	_speed = (1.0 - head) / maxf(seconds, 0.001)


func _start(power: float) -> void:
	_build()
	_power = power
	head = 0.0
	tail = 0.0
	_waited = 0.0
	_gain = 0.6


func _leave() -> void:
	phase = DRAINING
	_flash = 1.0
	_sparks.amount = roundi(7 + 7 * _power)
	_sparks.restart()


func _shown() -> bool:
	return is_instance_valid(gun) and gun.is_inside_tree() and (force or DisplayServer.get_name() != "headless")


## The point `u` of the way along the path.
func point(u: float) -> Vector3:
	var d := clampf(u, 0.0, 1.0) * _dists[-1]
	for i in range(1, path.size()):
		if d <= _dists[i]:
			return path[i - 1].lerp(path[i], (d - _dists[i - 1]) / maxf(_dists[i] - _dists[i - 1], 0.0001))
	return path[-1]


## Half the width of the gap `u` of the way along the path.
func radius_at(u: float) -> float:
	if radii.size() < path.size():
		return radii[0]
	var d := clampf(u, 0.0, 1.0) * _dists[-1]
	for i in range(1, path.size()):
		if d <= _dists[i]:
			return lerpf(radii[i - 1], radii[i], (d - _dists[i - 1]) / maxf(_dists[i] - _dists[i - 1], 0.0001))
	return radii[path.size() - 1]


## How much of the gap a shot of the current power fills.
func fill() -> float:
	return clampf(0.7 + 0.3 * (_power - 1.0), 0.6, 1.0)


func _nearest(p: Vector3) -> float:
	var best := INF
	var at := 0.0
	for i in range(1, path.size()):
		var q := Geometry3D.get_closest_point_to_segment(p, path[i - 1], path[i])
		if q.distance_to(p) < best:
			best = q.distance_to(p)
			at = _dists[i - 1] + q.distance_to(path[i - 1])
	return at / maxf(_dists[-1], 0.0001)


func _draw() -> void:
	if _root == null or not is_instance_valid(_root):
		return
	_root.visible = phase != IDLE or _flash > 0.0
	if not _root.visible:
		return
	var lit := _gain * (0.7 + 0.3 * _power) if phase != IDLE else 0.0
	_beam_mat.set_shader_parameter("head", head)
	_beam_mat.set_shader_parameter("tail", tail)
	_beam_mat.set_shader_parameter("gain", lit)
	_beam_mat.set_shader_parameter("fill", fill())
	var running := phase in [CHARGING, LEAVING, FIZZLING]
	_front.position = point(head)
	_flare(_front, lit if running else 0.0, radius_at(head) * fill() * (2.6 if shot == "plasma" else 2.0))
	_flare(_muzzle, _flash * _flash * 1.3, radii[-1] * fill() * (3.2 + 1.6 * (1.0 - _flash)))
	for i in _flares.size():
		# Each coil or vent flares as the front passes and fades behind it.
		var past := head - _marks[i]
		var glow := exp(-past * 5.0) if past >= 0.0 else exp(past * 30.0)
		if phase == DRAINING:
			glow *= 1.0 - tail
		_flare(_flares[i], lit * glow * 0.55, radius_at(_marks[i]) * fill() * 2.0)
	_light.position = point(head) + Vector3.UP * radius_at(head) * 2.0
	_light.light_energy = (lit * 0.9 if running else 0.0) + _flash * 1.8 * _power


func _flare(mi: MeshInstance3D, gain: float, size: float) -> void:
	mi.visible = gain > 0.01
	var m: ShaderMaterial = mi.material_override
	m.set_shader_parameter("gain", gain)
	m.set_shader_parameter("size", size)


func _build() -> void:
	if _root != null and is_instance_valid(_root):
		return
	_flares.clear()
	_root = Node3D.new()
	_root.name = "GunCharge"
	gun.add_child(_root)
	_beam_mat = ShaderMaterial.new()
	_beam_mat.shader = preload("res://visuals/shaders/fx_gun_beam.gdshader")
	_beam_mat.set_shader_parameter("color", color)
	_beam_mat.set_shader_parameter("tail_fade", FADE.get(shot, 0.3))
	_beam_mat.set_shader_parameter("vented", 1.0 if shape == "vents" else 0.0)
	var marks := _marks.duplicate()
	marks.resize(8)
	_beam_mat.set_shader_parameter("openings", marks)
	_beam_mat.set_shader_parameter("opening_count", _marks.size())
	var beam := MeshInstance3D.new()
	beam.mesh = _tube([-gap, gap] if shape == "rails" else [0.0])
	beam.material_override = _beam_mat
	_add(beam)
	_front = _make_flare(0.0)
	_muzzle = _make_flare(1.0)
	_muzzle.position = path[-1]
	for u in _marks:
		var f := _make_flare(0.0)
		f.position = point(u)
		_flares.append(f)
	_light = OmniLight3D.new()
	_light.light_color = color
	_light.omni_range = 1.6
	_light.light_energy = 0.0
	_light.shadow_enabled = false
	_root.add_child(_light)
	_sparks = _make_sparks()
	_root.add_child(_sparks)


func _add(mi: MeshInstance3D) -> void:
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(mi)


func _make_flare(star: float) -> MeshInstance3D:
	if _quad == null:
		_quad = QuadMesh.new()
		_quad.size = Vector2(2, 2)
	var mi := MeshInstance3D.new()
	mi.mesh = _quad
	var m := ShaderMaterial.new()
	m.shader = preload("res://visuals/shaders/fx_gun_flare.gdshader")
	m.set_shader_parameter("color", color)
	m.set_shader_parameter("star", star)
	mi.material_override = m
	_add(mi)
	return mi


## Hot specks thrown forward out of the muzzle.
func _make_sparks() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.one_shot = true
	p.explosiveness = 0.95
	p.lifetime = 0.35
	p.position = path[-1]
	p.direction = (path[-1] - path[-2]).normalized()
	p.spread = 10.0
	p.gravity = Vector3(0, -3.0, 0)
	p.initial_velocity_min = 1.5
	p.initial_velocity_max = 4.5
	p.damping_min = 4.0
	p.damping_max = 7.0
	p.local_coords = false
	p.particle_flag_align_y = true
	var curve := Curve.new()
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(1, 0))
	p.scale_amount_curve = curve
	p.scale_amount_min = 0.5
	var speck := SphereMesh.new()
	speck.radius = 0.008
	speck.height = 0.09
	speck.radial_segments = 6
	speck.rings = 3
	p.mesh = speck
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = color.lerp(Color.WHITE, 0.4) * 1.8
	p.material_override = m
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


## A round tube along the path for each sideways offset, UV.x running 0..1
## from breech to muzzle and TANGENT along it.
func _tube(offsets: Array) -> ArrayMesh:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var tans := PackedFloat32Array()
	var uvs := PackedVector2Array()
	var widths := PackedVector2Array()
	var idx := PackedInt32Array()
	for off: float in offsets:
		var base := verts.size()
		for r in RINGS + 1:
			var u := float(r) / RINGS
			var d := (point(minf(u + 0.02, 1.0)) - point(maxf(u - 0.02, 0.0))).normalized()
			var side := d.cross(Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT).normalized()
			var up := side.cross(d)
			var wide := radius_at(u)
			for s in SIDES + 1:
				var a := TAU * s / SIDES
				var n := side * cos(a) + up * sin(a)
				verts.append(point(u) + side * off + n * wide)
				norms.append(n)
				tans.append_array([d.x, d.y, d.z, 1.0])
				uvs.append(Vector2(u, float(s) / SIDES))
				widths.append(Vector2(wide, 0.0))
		for r in RINGS:
			for s in SIDES:
				var i := base + r * (SIDES + 1) + s
				var j := i + SIDES + 1
				idx.append_array([i, i + 1, j, i + 1, j + 1, j])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_TANGENT] = tans
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_TEX_UV2] = widths
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh
