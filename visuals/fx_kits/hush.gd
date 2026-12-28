extends FxKit
## Hush's effects: a broken broadcast. Waveforms that spike and go flat, bars
## of static, and after-images made of snow.

const SNOW := preload("res://visuals/fx_kits/hush_static.gdshader")
## Glow, body and heart of a signal, and of the voice under it.
const SIGNAL := ["1590A8", "4FEDF7", "F0FFFF"]
const WHISPER := ["5A22B0", "CA9CFF", "FBF4FF"]
const CYAN := Color("4FEDF7")
const VIOLET := Color("B98CFF")
const DARK := ["04121A", "4FEDF7", "F0FFFF"]

static var _waves := {}
static var _quad: QuadMesh


## A set of static panels drawn at once.
class Snow extends MultiMeshInstance3D:
	var mat: ShaderMaterial
	var age := 0.0
	## How high it stands off the deck.
	var tall := 0.0

	func _process(delta: float) -> void:
		age += delta
		mat.set_shader_parameter("age", age)


func _init() -> void:
	shader = preload("res://visuals/fx_kits/hush.gdshader")
	grounds = ["feedback", "dead_air", "signal_jump", "dropout"]
	shapes = ["spike"]


## Panels of static under `root`, each [its foot, width, height, delay].
## "ghost" shapes them like a body, "fall" drops them to nothing like a level
## meter when the sound is cut.
static func snow(root: Node3D, panels: Array, life: float, look := {}) -> Snow:
	if _quad == null:
		_quad = QuadMesh.new()
		_quad.size = Vector2(1, 1)
		_quad.center_offset = Vector3(0, 0.5, 0)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _quad
	mm.instance_count = panels.size()
	var reach := AABB()
	for i in panels.size():
		var p: Array = panels[i]
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(p[1], p[2], p[1])), p[0]))
		mm.set_instance_custom_data(i, Color(p[3], maxf(life, 0.05), RiseFx.odd(i * 3 + 2), 0))
		reach = reach.expand(p[0]).expand(p[0] + Vector3(0, p[2], 0))
	var out := Snow.new()
	out.name = "Snow"
	out.multimesh = mm
	out.custom_aabb = reach.grow(1.0)
	out.tall = reach.end.y
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.mat = ShaderMaterial.new()
	out.mat.shader = SNOW
	out.mat.set_shader_parameter("mid", SkinKit.toned(CYAN))
	out.mat.set_shader_parameter("other", SkinKit.toned(VIOLET))
	for k: String in look:
		out.mat.set_shader_parameter(k, SkinKit.toned(look[k]) if look[k] is Color else look[k])
	out.material_override = out.mat
	root.add_child(out)
	return out


## Level-meter bars in a ring, lower on the camera's side.
static func bars(count: int, r: float, width: float, height: float, delay := 0.0) -> Array:
	var out := []
	for i in count:
		var a := TAU * i / count
		var side := Vector3(cos(a), 0, sin(a))
		out.append([side * r, width, height * (0.45 + 0.75 * RiseFx.odd(i * 7 + count)) * (1.0 - 0.45 * maxf(side.z, 0.0)), delay + 0.05 * RiseFx.odd(i)])
	return out


## A ring one unit in radius that ripples up and down `peaks` times, `high`
## tall: sound going around.
static func _ripple(peaks: int, high: float) -> ArrayMesh:
	var key := "ring%d/%.2f" % [peaks, high]
	if not _waves.has(key):
		var pts := []
		for i in 97:
			var a := TAU * i / 96.0
			pts.append(Vector3(cos(a), sin(a * peaks) * high * (0.5 + 0.5 * sin(a * 3.0)), sin(a)))
		pts[96] = pts[0]
		_waves[key] = StrandFx.strip(pts)
	return _waves[key]


## A burst of feedback one unit long up its Y axis, swinging wider toward the
## middle: the trace on Hush's visor.
static func _burst() -> ArrayMesh:
	if not _waves.has("burst"):
		var pts := [Vector3.ZERO]
		for i in 13:
			var u := (i + 1) / 14.0
			var tip := Vector3((0.5 if i % 2 == 0 else -0.5) * sin(PI * u) * (0.55 + 0.6 * RiseFx.odd(i + 4)), u, 0)
			pts.append(pts[-1].lerp(tip, 0.5))
			pts.append(tip)
		pts.append(Vector3(0, 1, 0))
		_waves["burst"] = StrandFx.strip(pts)
	return _waves["burst"]


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"feedback":
			snow(root, bars(7, 0.65 * sc, 0.2 * sc, 1.1 * sc), 0.45, {"fall": 1.0})
			_ring(root, 0.75 * sc, 0.9 * sc, 0.35, SIGNAL)
		"signal_jump":
			_vanish(root, sc)
		"dropout":
			_vanish(root, sc)
			snow(root, bars(12, 0.95 * sc, 0.24 * sc, 1.9 * sc), 0.65, {"fall": 1.0})
			_ring(root, 1.2 * sc, 1.2 * sc, 0.5, WHISPER)
		_:
			snow(root, bars(9, 0.75 * sc, 0.24 * sc, 1.5 * sc), 0.5)


func _ring(root: Node3D, r: float, y: float, life: float, colors: Array, swell := Vector2(0.4, 1.2)) -> void:
	StrandFx.up(root, _ripple(18, 0.35), colors, [[Transform3D(Basis.from_scale(Vector3(r, r, r)), Vector3(0, y, 0)), 0.0, 0.14]], life, {"swell": swell, "taper": 0.0, "spin": 4.0})


## The body breaks up into snow where it stood.
func _vanish(root: Node3D, sc: float) -> void:
	snow(root, [[Vector3(0, 0, 0), 1.15 * sc, 1.95 * sc, 0.0], [Vector3(0.22, 0, -0.1) * sc, 1.15 * sc, 1.95 * sc, 0.05], [Vector3(-0.22, 0, -0.2) * sc, 1.1 * sc, 1.9 * sc, 0.09]], 0.55, {"ghost": 1.0})
	snow(root, bars(6, 0.7 * sc, 0.16 * sc, 1.0 * sc), 0.4, {"fall": 1.0})


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	var sc := AbilityFx._scale(u)
	match rec.ground:
		"feedback":
			# The spike leaves as rings of sound, each wider than the last.
			var aim := AbilityFx.aim_dir(ev, u)
			var turn := RiftFx.turned(aim)
			var rings := []
			for i in 3:
				rings.append([Transform3D(turn * Basis.from_scale(Vector3.ONE * (0.35 + 0.22 * i) * sc), Vector3(0, 1.05 * sc, 0) + aim * (0.6 + 0.5 * i)), 0.04 * i, 0.16])
			StrandFx.up(root, _ripple(18, 0.35), SIGNAL, rings, 0.35, {"swell": Vector2(0.5, 1.15), "taper": 0.0})
		"signal_jump":
			var from := Vector3(u.global_position.x, 0, u.global_position.z)
			var to := AbilityFx.blink_dest(ev, u.global_position)
			if not Game.viewer_sees_landing(u.team, to):
				return
			var out := AbilityFx.spawn_root(to, 1.0)
			if out == null:
				return
			_vanish(out, sc)
			_ring(out, 1.2 * sc, 1.0 * sc, 0.45, WHISPER)
			# The signal that carried them, still hanging between the two spots.
			var way := from - to
			if way.length() > 0.5:
				var line := Transform3D(RiftFx.turned(way.normalized()) * Basis.from_scale(Vector3(0.55, way.length(), 0.55)), Vector3(0, 1.0 * sc, 0))
				StrandFx.up(out, _burst(), WHISPER, [[line, 0.0, 0.2]], 0.4, {"wriggle": 0.12})
				StrandFx.up(out, StrandFx.line(), SIGNAL, [[line, 0.0, 0.16]], 0.5, {"beads": 5.0, "bead_speed": -4.0})


func dash(u, rec: Dictionary) -> bool:
	if rec.ground != "dropout":
		return false
	var sc := AbilityFx._scale(u)
	TrackFx.dash(u, 0.95, func(root: Node3D, way: Vector3, n: int) -> void:
		var side := way.cross(Vector3.UP) * (0.16 if n % 2 == 0 else -0.16)
		snow(root, [[side, 1.15 * sc, 1.95 * sc, 0.0]], 0.5, {"ghost": 1.0})
		StrandFx.up(root, _burst(), WHISPER, [[Transform3D(RiftFx.turned(-way) * Basis.from_scale(Vector3(0.7, 1.3, 0.7)), Vector3(0, 1.0 * sc, 0)), 0.0, 0.15]], 0.35, {}))
	return true


## Dead Air charging: the levels climb.
func warn(area, tel: Node3D, _rec: Dictionary) -> void:
	snow(tel, bars(16, area.radius * 0.8, 0.26, 1.2), area.delay + 0.1)


func land(area, root: Node3D, rec: Dictionary, _mat: ShaderMaterial) -> void:
	var r: float = area.radius
	if rec.ground == "dropout":
		_dropout(root, r)
		return
	# Every level on the rim peaks at once, and the sound is cut.
	snow(root, bars(22, r * 0.82, r * 0.16, r * 0.95), 0.85, {"fall": 1.0})
	snow(root, bars(11, r * 0.48, r * 0.13, r * 0.6, 0.04), 0.7, {"fall": 1.0})
	var loud := []
	var flat := []
	for i in 3:
		loud.append([Transform3D(Basis.from_scale(Vector3.ONE * r * (0.86 - 0.16 * i)), Vector3(0, 0.45 + 0.5 * i, 0)), 0.03 * i, 0.2])
		flat.append([Transform3D(Basis.from_scale(Vector3.ONE * r * (0.86 - 0.16 * i)), Vector3(0, 0.45 + 0.42 * i, 0)), 0.26 + 0.03 * i, 0.12])
	StrandFx.up(root, _ripple(24, 0.22), SIGNAL, loud, 0.32, {"swell": Vector2(0.3, 1.0), "taper": 0.0, "spin": 3.0})
	# What is left is a flat line.
	StrandFx.up(root, StrandFx.hoop(), WHISPER, flat, 0.42, {"taper": 0.0, "climb": -0.9})


## Dropout: the picture goes. Walls of static close in and shut to a dot.
func _dropout(root: Node3D, r: float) -> void:
	snow(root, bars(14, r * 0.8, r * 0.34, r * 1.25), 0.8, {"fall": 1.0})
	RiftFx.sun(root, DARK, [[Vector3(0, 1.1, -0.2), r * 0.95, Vector3.UP, 0.02]], 0.6, {"stars": 0.0, "rag": 1.0})
	var spikes := []
	for i in 7:
		var a := TAU * i / 7.0 + 0.2
		var way := Vector3(cos(a), sin(a) * 0.8 + 0.25, 0.4 * sin(a)).normalized()
		spikes.append([Transform3D(RiftFx.turned(way) * Basis.from_scale(Vector3(0.5, r * 1.15, 0.5)), Vector3(0, 1.0, 0) + way * r * 0.35), 0.015 * i, 0.17])
	StrandFx.up(root, _burst(), WHISPER, spikes, 0.5)
	var shut := []
	for i in 2:
		shut.append([Transform3D(Basis.from_scale(Vector3.ONE * r * 0.95), Vector3(0, 0.35 + 0.7 * i, 0)), 0.12 + 0.06 * i, 0.18])
	StrandFx.up(root, _ripple(18, 0.35), SIGNAL, shut, 0.5, {"swell": Vector2(1.1, 0.08), "taper": 0.0})


## A shriek with a point: three traces crossed over one white line.
func head(node: Node3D, _rec: Dictionary, w: float) -> void:
	var back := Vector3.FORWARD
	var fly := RiftFx.turned(back)
	RayFx.light(node, SIGNAL, [[Vector3(0, 0, w * 1.4), back * 3.6, w * 0.8, 0.0]], 60.0, {"flow": 10.0, "tip": 0.6, "taper": 0.3, "foot": 0.12})
	var shriek := []
	for i in 3:
		shriek.append([Transform3D(Basis(Vector3.BACK, PI * i / 3.0 + 0.4) * fly * Basis.from_scale(Vector3(w * 1.9, 2.4, w * 1.9)), Vector3(0, 0, w * 1.2)), 0.0, w * 0.32])
	StrandFx.up(node, _burst(), SIGNAL, [shriek[0], shriek[1]], 60.0, {"wriggle": 0.10, "wriggle_size": 5.0})
	StrandFx.up(node, _burst(), WHISPER, [shriek[2]], 60.0, {"wriggle": 0.14, "wriggle_size": 5.0})
	TrackFx.shot(node, 1.25, func(root: Node3D, _way: Vector3, n: int) -> void:
		snow(root, [[Vector3(0, 0, 0), 0.22, 0.7 + 0.6 * RiseFx.odd(n), 0.0]], 0.45, {"fall": 1.0}), 0.6)


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	if rec.key == "hush:W" or rec.key == "hush:W_mark":
		return
	# The trace jumps out of the target on every side.
	var strike: bool = rec.key == "hush:E_hit"
	var spikes := []
	for i in 5:
		var a := PI * i / 5.0 + 0.3
		var way := Vector3(cos(a), sin(a), 0)
		var long := (2.1 if i % 2 == 0 else 1.4) * sc
		spikes.append([Transform3D(RiftFx.turned(way) * Basis.from_scale(Vector3(0.7 * sc, long, 0.7 * sc)), Vector3(0, 0, 0.15) - way * long * 0.5), 0.02 * i, 0.16 * sc])
	StrandFx.up(root, _burst(), WHISPER if strike else SIGNAL, spikes, 0.42, {"wriggle": 0.08})
	snow(root, [[Vector3(0, -1.0, 0.1) * sc, 1.25 * sc, 2.0 * sc, 0.0]], 0.4, {"ghost": 1.0})


## Dead Signal: nobody answers. The target's own trace spikes once around them
## and goes flat, and it stays flat.
func struck(_ev: Dictionary, _u, target, root: Node3D, _rec: Dictionary) -> bool:
	var sc := AbilityFx._scale(target)
	var r := 0.95 * sc
	StrandFx.up(root, _ripple(12, 0.8), SIGNAL, [[Transform3D(Basis.from_scale(Vector3.ONE * r), Vector3(0, 1.0 * sc, 0)), 0.0, 0.18]], 0.36, {"taper": 0.0, "swell": Vector2(0.6, 1.05), "spin": 5.0})
	StrandFx.up(root, StrandFx.hoop(), WHISPER, [[Transform3D(Basis.from_scale(Vector3.ONE * r), Vector3(0, 1.0 * sc, 0)), 0.28, 0.15]], 0.5, {"taper": 0.0, "climb": -1.4})
	snow(root, bars(12, r, 0.2 * sc, 1.35 * sc), 0.65, {"fall": 1.0})
	return true
