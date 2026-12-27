extends RefCounted
## Weather for the weather skins' effects (Eye Of The Storm, Storm Caller): rain
## that falls in a ring, small clouds, open cloud hands and a giant's face. The
## clouds are the same pictures the models wear (tools/voyager_meshes/clouds.py).
## Presentation only.

const RAIN := preload("res://visuals/fx_kits/skins/weather_rain.gdshader")
const CLOUD := preload("res://visuals/skins/cloud.gdshader")
const SMALL := preload("res://visuals/skins/clouds/small.png")
const FACE := preload("res://visuals/skins/clouds/giant_face.png")
const HAND := preload("res://visuals/skins/clouds/giant_hand.png")

static var _sheets := {}


## One cloud card. It gathers when it comes and thins out when it goes.
class Cloud extends MeshInstance3D:
	var mat: ShaderMaterial
	var life := 1.0
	var come := 0.2
	var go := 0.35
	var wait := 0.0
	## Meters a second it drifts, and how much bigger it gets over its life.
	var drift := Vector3.ZERO
	var grow := 1.0
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		var t := _t - wait
		visible = t > 0.0 and t < life
		if t >= life:
			queue_free()
			return
		if visible:
			position += drift * delta
			mat.set_shader_parameter("power", clampf(minf(t / come, (life - t) / go), 0.0, 1.0))
			var s := lerpf(1.0, grow, clampf(t / life, 0.0, 1.0))
			basis = Basis.from_scale(Vector3.ONE * s)


## Tells a rain's cards how old it is.
class Falling extends MeshInstance3D:
	var mats: Array[ShaderMaterial] = []
	var life := 1.0
	var delay := 0.0
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		visible = _t > delay
		if _t - delay > life:
			queue_free()
			return
		for m in mats:
			m.set_shader_parameter("age", _t - delay)


## Hangs one small cloud `size` wide at `at` for `life` seconds. `tones` are its
## [shade, lit side, light inside]. `look` takes shape (SMALL, FACE or HAND),
## storm, solid, eyes, relief, flip, seed, and the class's come, go, wait, drift
## and grow.
static func cloud(root: Node3D, at: Vector3, size: float, life: float, tones: Array, look := {}) -> Cloud:
	var c := Cloud.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * size
	c.mesh = quad
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.extra_cull_margin = size
	c.mat = ShaderMaterial.new()
	c.mat.shader = CLOUD
	c.material_override = c.mat
	c.position = at
	c.life = life
	var shape: Texture2D = look.get("shape", SMALL)
	var seed := float(look.get("seed", 0.0))
	c.mat.set_shader_parameter("shape", shape)
	if shape == SMALL:
		c.mat.set_shader_parameter("tile", Vector4((int(seed) % 4) * 0.25, 0, 0.25, 1))
	c.mat.set_shader_parameter("shade", Color(tones[0]))
	c.mat.set_shader_parameter("lit", Color(tones[1]))
	c.mat.set_shader_parameter("inner", Color(tones[2]))
	c.mat.set_shader_parameter("seed", seed * 1.7)
	c.mat.set_shader_parameter("power", 0.0)
	for k: String in look:
		if k in ["storm", "solid", "eyes", "relief", "flip", "eye_light"]:
			c.mat.set_shader_parameter(k, look[k])
		elif k in ["come", "go", "wait", "drift", "grow"]:
			c.set(k, look[k])
	root.add_child(c)
	return c


## `count` small clouds round a circle `r` wide at height `y`. Those nearest the
## camera (+Z) hang lower and are smaller, so they hide nobody.
static func herd(root: Node3D, count: int, r: float, y: float, size: float, life: float, tones: Array, look := {}, turn := 0.0) -> Array:
	var out := []
	for i in count:
		var a := TAU * (i + 0.3 * RiseFx.odd(i * 3)) / count + turn
		var near := maxf(sin(a), 0.0)
		var more := look.duplicate()
		more["seed"] = float(look.get("seed", 0.0)) + i
		more["wait"] = float(look.get("wait", 0.0)) + 0.03 * i
		more["flip"] = 1.0 if i % 2 else -1.0
		if look.has("out"):
			more["drift"] = Vector3(cos(a), 0.12, sin(a)) * float(look.out)
		out.append(cloud(root, Vector3(cos(a) * r, y * (1.0 - 0.45 * near), sin(a) * r), size * (0.85 + 0.35 * RiseFx.odd(i * 5)) * (1.0 - 0.25 * near), life, tones, more))
	return out



## Rain in a ring from `r_in` to `r_out` for `life` seconds, with the rings it
## leaves on the deck. `colors` are [foot, head] of a drop. `look` takes tall,
## rate, wide, power and delay.
static func rain(root: Node3D, r_in: float, r_out: float, count: int, life: float, colors: Array, look := {}) -> void:
	for deck in [false, true]:
		var f := Falling.new()
		f.mesh = _sheet(count if not deck else maxi(count / 2, 4))
		f.life = life
		f.delay = look.get("delay", 0.0)
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		f.custom_aabb = AABB(Vector3(-r_out - 1.0, -0.5, -r_out - 1.0), Vector3(2.0 * r_out + 2.0, 6.0, 2.0 * r_out + 2.0))
		var mat := ShaderMaterial.new()
		mat.shader = RAIN
		mat.set_shader_parameter("low", Color(colors[0]))
		mat.set_shader_parameter("high", Color(colors[1]))
		mat.set_shader_parameter("life", life)
		mat.set_shader_parameter("r_in", r_in)
		mat.set_shader_parameter("r_out", r_out)
		mat.set_shader_parameter("deck", deck)
		for k in ["tall", "rate", "wide", "power"]:
			if look.has(k):
				mat.set_shader_parameter(k, look[k])
		f.mats = [mat]
		f.material_override = mat
		f.visible = false
		root.add_child(f)


## `count` cards with random numbers of their own.
static func _sheet(count: int) -> ArrayMesh:
	if not _sheets.has(count):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in count:
			var own := Color(RiseFx.odd(i * 13 + 1), RiseFx.odd(i * 29 + 3), RiseFx.odd(i * 7 + 5), RiseFx.odd(i * 17 + 11))
			for uv in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
				st.set_color(own)
				st.set_uv(uv)
				st.add_vertex(Vector3(uv.x, uv.y, 0))
		_sheets[count] = st.commit()
	return _sheets[count]


## Wind that curls over at its end, like a line drawn by hand: a long sweep and
## a spiral, one unit long along +X, standing in X and Y.
static func curl() -> ArrayMesh:
	if not StrandFx._meshes.has("weather_curl"):
		var pts := []
		for i in 17:
			var u := i / 16.0
			pts.append(Vector3(-0.5 + 0.75 * u, 0.05 * sin(u * 5.0), 0))
		for i in range(1, 25):
			var u := i / 24.0
			var a := -PI / 2.0 + u * TAU * 1.25
			var r := 0.17 * (1.0 - 0.75 * u)
			pts.append(Vector3(0.25 + cos(a) * r, -0.048 + 0.17+ sin(a) * r, 0.02 * u))
		StrandFx._meshes["weather_curl"] = StrandFx.strip(pts)
	return StrandFx._meshes["weather_curl"]


## Curled wind lines round a circle `r` wide, the curls ahead in the turn.
static func curls(root: Node3D, count: int, r: float, high: float, size: float, life: float, colors: Array, look := {}, delay := 0.0) -> void:
	var out := []
	for i in count:
		var a := TAU * (i + 0.4 * RiseFx.odd(i * 5)) / count
		var near := maxf(cos(a), 0.0)
		var s := size * (0.75 + 0.5 * RiseFx.odd(i * 3 + count))
		out.append([Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3(s, s, s)), Vector3(sin(a) * r, high * (0.35 + 0.75 * RiseFx.odd(i * 7)) * (1.0 - 0.5 * near), cos(a) * r)), delay + 0.05 * i, 0.12 + 0.03 * size])
	var all := {"spin": -1.6, "taper": 0.25, "draw_time": minf(life * 0.45, 0.4)}
	all.merge(look, true)
	StrandFx.up(root, curl(), colors, out, life, all)
