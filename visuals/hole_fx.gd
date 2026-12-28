class_name HoleFx
extends RefCounted
## A collapsed star for ability effects: a black ball that swallows the light, a
## bright ring where light bends round it and a soft disc of matter swirling in
## (visuals/shaders/fx_hole.gdshader); or, with "star" in `opts`, a blinding
## neutron star with the same disc. It opens, holds and crushes itself shut.

const SHADER := preload("res://visuals/shaders/fx_hole.gdshader")
const BALL := preload("res://visuals/shaders/fx_hole_ball.gdshader")
## How far the disc and the glow reach, in radii of the ball.
const DISC := 3.4
const HALO := 3.0


class Hole extends Node3D:
	var mats: Array[ShaderMaterial] = []
	var age := 0.0
	var life := 1.0
	var open := 0.2
	var shut := 0.15
	## Its size when it has opened, and at the end of its life as a share of that.
	var r := 0.5
	var swell := 1.0
	var disc: MeshInstance3D

	func _process(delta: float) -> void:
		age += delta
		var a := clampf(age / maxf(open, 0.01), 0.0, 1.0)
		var into := 1.0 - pow(1.0 - a, 3.0)
		var out := clampf((life - age) / maxf(shut, 0.01), 0.0, 1.0)
		var size := r * into * lerpf(1.0, swell, clampf(age / life, 0.0, 1.0)) * sqrt(out)
		visible = size > 0.004
		scale = Vector3.ONE * maxf(size, 0.004)
		for m in mats:
			m.set_shader_parameter("age", age)
			m.set_shader_parameter("power", minf(into, 0.3 + 0.7 * out))


## Opens one `r` wide at `at` under `root` for `life` seconds. `colors` are the
## outer glow, the body and the heart. `opts`: star (true for a neutron star),
## tilt (the disc's lean in radians), open, shut, swell, spin.
static func open(root: Node3D, at: Vector3, r: float, colors: Array, life: float, opts := {}) -> Hole:
	colors = SkinKit.toned_all(colors)
	var h := Hole.new()
	h.name = "Hole"
	h.r = r
	h.life = maxf(life, 0.05)
	h.open = opts.get("open", minf(0.25, life * 0.4))
	h.shut = opts.get("shut", minf(0.12, life * 0.3))
	h.swell = opts.get("swell", 1.0)
	var star: bool = opts.get("star", false)
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 24
	ball.rings = 12
	_part(h, ball, 0, colors, star, 0.0)
	var flat := PlaneMesh.new()
	flat.size = Vector2.ONE * DISC * 2.0
	h.disc = _part(h, flat, 1, colors, star, opts.get("spin", 1.0))
	h.disc.rotation = Vector3(opts.get("tilt", 0.35), 0, opts.get("roll", -0.25))
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * HALO * 2.0
	_part(h, quad, 2, colors, star, 0.0)
	h.scale = Vector3.ONE * 0.004
	root.add_child(h)
	h.position = at
	return h


static func _part(h: Hole, mesh: Mesh, kind: int, colors: Array, star: bool, spin: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = SHADER if kind > 0 else BALL
	m.render_priority = kind
	m.set_shader_parameter("part", kind)
	m.set_shader_parameter("star", 1.0 if star else 0.0)
	m.set_shader_parameter("spin", spin)
	for i in 3:
		m.set_shader_parameter(["deep", "mid", "hot"][i], Color(colors[i]))
	mi.material_override = m
	h.mats.append(m)
	h.add_child(mi)
	return mi
