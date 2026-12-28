extends FxKit
## Vela's effects: sails of light that fill and snap, the solar wind made
## visible in long pale wisps, and the sun itself behind her. Her rifle's
## flash and the flying shot aren't here.

const GOLD := Color("FFD36A")
const FOIL := Color("A6E4FF")
const SAIL := preload("res://visuals/fx_kits/vela_sail.gdshader")

static var _mesh: ArrayMesh


func _init() -> void:
	shader = preload("res://visuals/fx_kits/vela.gdshader")
	grounds = ["heading", "two_sails", "zigzag", "sun_rays", "wind_curls", "compass_rose", "small_sun"]


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"heading":
			_wind(root, FOIL, 0.55 * sc, 1.3 * sc, 0.5, 1.1)
		"two_sails":
			_wind(root, FOIL, 1.0 * sc, 1.9 * sc, 0.8, 1.6)
		"zigzag":
			_wind(root, FOIL, 0.7 * sc, 1.4 * sc, 0.5, 1.2)
		"sun_rays":
			_wind(root, GOLD, 0.95 * sc, 2.0 * sc, 0.9, 1.8)
		"compass_rose":
			# Full Sail is ready: her sails fill with gold.
			sails(root, 0.0, 1.7 * sc, GOLD, 0.8)
			_wind(root, GOLD, 0.75 * sc, 1.5 * sc, 0.7, 1.3)
			_scraps(root, GOLD, sc, 10)
		"small_sun":
			_wind(root, GOLD, 0.65 * sc, 1.3 * sc, 0.5, 1.0)
			_burst_rays(root, Vector3(0, 1.1 * sc, -0.2), 1.25 * sc, GOLD, 8, 0.45)
		_:
			_wind(root, FOIL, 0.7 * sc, 1.2 * sc, 0.6, 1.2)


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	var d := AbilityFx.aim_dir(ev, u)
	var sc := AbilityFx._scale(u)
	var turn := atan2(d.x, d.z)
	match rec.ground:
		"heading":
			# The wind goes with the shot, corkscrewing down its path.
			sails(root, turn, 1.35 * sc, FOIL, 0.55, 0.1)
			var far := minf(float(ev.get("rng", 12.0)), 6.5)
			var lie := Basis(Quaternion(Vector3.UP, d))
			var path := []
			for i in 4:
				path.append([Transform3D(lie * Basis(Vector3.UP, TAU * i / 4.0) * Basis.from_scale(Vector3(0.16 + 0.07 * i, far * (1.0 - 0.13 * i), 0.16 + 0.07 * i)), Vector3(0, 1.0, 0) + d * 0.9), 0.02 * i, 0.24])
			StrandFx.up(root, StrandFx.helix(1.6, 2.4), StrandFx.tint(rec.color), path, 0.55, {"draw_time": 0.2, "wisp": 0.85, "spin": 9.0})
		"two_sails":
			sails(root, turn, 2.35 * sc, FOIL, 1.0)
			_scraps(root, FOIL, sc, 14)
			var gust := []
			for i in 3:
				gust.append([Transform3D(Basis(Vector3.UP, turn + PI) * Basis.from_scale(Vector3.ONE * (0.8 + 0.5 * i) * sc), Vector3(0, 0.25 + 0.4 * i, 0)), 0.05 * i, 0.26])
			StrandFx.up(root, StrandFx.arc(2.2), StrandFx.tint(rec.color), gust, 0.7, {"swell": Vector2(0.5, 1.5), "wisp": 0.5})
		"zigzag":
			var wake := Wake.new()
			wake.rider = u
			AbilityFx.spawn_into_world(wake, u.global_position)
			# The sails go with her.
			var ride := AbilityFx.attach_root(u, 0.8)
			if ride != null:
				sails(ride, turn, 1.6 * sc, FOIL, 0.65, 0.08)
		"sun_rays":
			_sunrise(root, turn, sc)
			var ride := AbilityFx.attach_root(u, float(ev.get("dur", 6.0)) + 0.5)
			if ride != null:
				var shine := Shine.new()
				shine.rider = u
				shine.left = float(ev.get("dur", 6.0))
				ride.add_child(shine)


## Sail Shot going through someone: gold sparks and torn foil.
func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	if rec.ground != "heading":
		return
	_burst_rays(root, Vector3.ZERO, 0.95 * sc, GOLD, 9, 0.35)
	_wind(root, FOIL, 0.6 * sc, 0.9 * sc, 0.5, 1.0, -0.5 * sc)


## The sun comes up behind her: a bright disc with long rays, under full sail.
func _sunrise(root: Node3D, turn: float, sc: float) -> void:
	# Far enough back and soft enough that she stays easy to see in front of it.
	var at := Vector3(0, 1.75 * sc, -0.9)
	var sun := AbilityFx.sprite(Color(GOLD, 0.75), 2.0 * sc, "dot", at)
	root.add_child(sun)
	var mat: StandardMaterial3D = sun.material_override
	var tw := sun.create_tween()
	sun.scale = Vector3.ONE * 0.2
	tw.tween_property(sun, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.75).set_ease(Tween.EASE_IN)
	_burst_rays(root, at, 2.3 * sc, GOLD, 16, 0.95)
	sails(root, turn, 2.6 * sc, GOLD, 1.2)
	StrandFx.up(root, StrandFx.hoop(), StrandFx.tint(GOLD), [
		[Transform3D(Basis(Vector3.RIGHT, PI / 2.0 - 0.6) * Basis.from_scale(Vector3.ONE * 1.25 * sc), at), 0.05, 0.3]],
		0.9, {"swell": Vector2(0.4, 1.1), "taper": 0.0})
	_scraps(root, GOLD, sc, 18)


## Rays of light thrown out round `at`, in the plane that faces the camera.
static func _burst_rays(root: Node3D, at: Vector3, r: float, col: Color, count: int, life: float) -> void:
	var rays := []
	var face := Basis(Vector3.RIGHT, -0.7)
	for i in count:
		var a := TAU * (i + 0.5) / count
		var far := r * (1.0 if i % 2 == 0 else 0.62)
		var way := face * Vector3(cos(a), sin(a), 0)
		rays.append([at + way * r * 0.22, way * far, 0.24 * r, 0.03 * RiseFx.odd(i)])
	RayFx.light(root, StrandFx.tint(col), rays, life, {"taper": 0.8, "tip": 0.7, "boil": 0.3})


## Wisps of wind winding up round a body.
static func _wind(root: Node3D, col: Color, r: float, tall: float, life: float, turns: float, foot := 0.05) -> void:
	var out := []
	for i in 3:
		out.append([Transform3D(Basis(Vector3.UP, TAU * i / 3.0) * Basis.from_scale(Vector3(r, tall * (0.75 + 0.2 * i), r)), Vector3(0, foot, 0)), 0.04 * i, 0.22])
	StrandFx.up(root, StrandFx.helix(turns, 1.25), StrandFx.tint(col), out, life, {"spin": 7.0, "draw_time": life * 0.4, "wisp": 0.6})


## Scraps of foil caught in the gust.
static func _scraps(root: Node3D, col: Color, sc: float, count: int) -> void:
	AbilityFx.particles(root, {"tex": "tri", "col": col.lerp(Color.WHITE, 0.3), "pos": Vector3(0, 0.8 * sc, 0), "sphere": 0.6 * sc, "amount": count,
		"life": 0.9, "speed": 2.4 * sc, "dir": Vector3.UP, "spread": 70.0, "gravity": Vector3(0, -0.6, 0), "damping": 1.5, "size": 0.13, "spin": true, "once": true})


## Two sails `tall` m high that open to both sides behind her, for `life`
## seconds. She faces `turn`; they keep enough of their face to the camera to
## be seen whichever way that is.
static func sails(root: Node3D, turn: float, tall: float, col: Color, life: float, open := 0.18) -> void:
	if _mesh == null:
		_mesh = _sail_mesh()
	var both := Sails.new()
	both.life = life
	var mat := ShaderMaterial.new()
	mat.shader = SAIL
	var tint := StrandFx.tint(col)
	mat.set_shader_parameter("deep", SkinKit.toned(tint[0]))
	mat.set_shader_parameter("mid", SkinKit.toned(tint[1]))
	mat.set_shader_parameter("seam", SkinKit.toned(GOLD))
	mat.set_shader_parameter("life", life)
	mat.set_shader_parameter("open", open)
	both.mat = mat
	root.add_child(both)
	both.global_position = root.global_position + Vector3(0, 0.55, 0) - Vector3(sin(turn), 0, cos(turn)) * 0.3
	both.global_rotation = Vector3(0, 0.5 * sin(turn), 0)
	for side in [-1.0, 1.0]:
		var m := AbilityFx._mesh(both, _mesh, mat, Vector3(0.1 * side, 0, 0), Vector3.ZERO)
		m.basis = Basis(Vector3.BACK, -0.22 * side) * Basis.from_scale(Vector3(tall * 0.8 * side, tall, tall))
		m.extra_cull_margin = 1.0


## One sail: its mast on x = 0, one unit tall, with a curved free edge.
static func _sail_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 10
	for y in N + 1:
		for x in N + 1:
			var u := Vector2(x, y) / N
			var wide := 0.78 * pow(1.0 - u.y, 0.75) + 0.02
			st.set_uv(u)
			st.add_vertex(Vector3(u.x * wide, u.y + 0.10 * sin(PI * u.x) * (u.y - 0.6) , 0))
	for y in N:
		for x in N:
			var i := y * (N + 1) + x
			for k in [i, i + N + 1, i + 1, i + 1, i + N + 1, i + N + 2]:
				st.add_index(k)
	return st.commit()


class Sails extends Node3D:
	var mat: ShaderMaterial
	var life := 1.0
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		mat.set_shader_parameter("age", _t)
		if _t > life:
			queue_free()


## Tack's wake: wisps of wind laid along the path she really took. It stops
## where the viewer can't see her.
class Wake extends SkinKit.Trail:
	const STEP := 0.55
	var rider: Node3D
	var _last := Vector3.INF
	var _dash_watch := AbilityFx.DashWatch.new()
	var _t := 0.0

	func _advance(delta: float) -> void:
		_t += delta
		if not AbilityFx._ok(rider) or _t > 1.2 or (_dash_watch.over(rider, _t)):
			queue_free()
			return
		var here := Vector3(rider.global_position.x, 0, rider.global_position.z)
		if _last == Vector3.INF:
			_last = here
		var way := here - _last
		if way.length() < STEP:
			return
		var from := _last
		_last = here
		if not AbilityFx.viewer_sees(rider):
			return
		var root := AbilityFx.spawn_root(from, 0.8)
		if root == null:
			return
		var lie := Basis(Quaternion(Vector3.UP, way.normalized()))
		var side := way.normalized().cross(Vector3.UP)
		var out := []
		for i in 4:
			var at := side * (0.5 * RiseFx.odd(i * 5) - 0.25) + Vector3(0, 0.25 + 0.34 * i, 0)
			out.append([Transform3D(lie * Basis.from_scale(Vector3(1, way.length() * 2.4, 1)), at - way * 0.6), 0.02 * i, 0.3])
		StrandFx.up(root, StrandFx.line(), StrandFx.tint(FOIL), out, 0.6, {"wriggle": 0.14, "wriggle_size": 1.0, "wisp": 0.5})


## Solar Sail while it lasts: gold wind turns round her feet and light drifts
## up off her. It goes out with the buff.
class Shine extends Node3D:
	var rider: Node3D
	var left := 6.0
	var _wind: StrandFx.Strands
	var _motes: CPUParticles3D
	var _t := 0.0

	func _ready() -> void:
		var out := []
		for i in 2:
			out.append([Transform3D(Basis(Vector3.UP, PI * i) * Basis.from_scale(Vector3(0.75, 0.9, 0.75)), Vector3(0, 0.08, 0)), 0.0, 0.2])
		_wind = StrandFx.up(self, StrandFx.helix(0.9, 0.8), StrandFx.tint(GOLD), out, 600.0, {"spin": 4.0, "wisp": 0.5})
		_motes = AbilityFx.particles(self, {"tex": "spark", "col": GOLD, "ring": [0.3, 0.7], "pos": Vector3(0, 0.1, 0), "amount": 12,
			"life": 1.0, "speed": 1.3, "dir": Vector3.UP, "spread": 8.0, "size": 0.08})

	func _process(delta: float) -> void:
		_t += delta
		var on: bool = AbilityFx._ok(rider) and rider.get("alive") == true
		left = left - delta if on else 0.0
		_wind.mat.set_shader_parameter("strength", clampf(minf(_t / 0.4, left / 0.4), 0.0, 1.0))
		if left <= 0.0:
			_motes.emitting = false
			_wind.visible = false
			set_process(false)
