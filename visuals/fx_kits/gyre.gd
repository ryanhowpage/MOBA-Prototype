extends FxKit
## Gyre's effects: gas-giant weather. Banded cloud, long threads of wind, and
## storms that turn around whoever she guards (abilities/ally_storm.gd).

## Shadow, body and light of her clouds: high cream cloud, and the amber storm.
const CREAM := ["9C7A34", "FFF0C4", "FFFDEB"]
const AMBER := ["8A5310", "F2B04A", "FFF0B8"]
## Threads of wind: outer glow, body, heart.
const WIND := ["C99A3A", "FFE9A8", "FFFFFF"]

static var _funnel_mat: ShaderMaterial

func _init() -> void:
	shader = preload("res://visuals/fx_kits/gyre.gdshader")
	grounds = ["low_pressure", "squall_line", "storm_wall", "calm_eye", "red_spot"]


## Wind winding up around `r`, `height` tall.
static func twist(root: Node3D, r: float, height: float, life: float, count := 3, top := 1.15, spin := 7.0) -> void:
	var lines := []
	for i in count:
		var tall := height * (0.75 + 0.35 * RiseFx.odd(i + count))
		lines.append([Transform3D(Basis(Vector3.UP, TAU * i / count) * Basis.from_scale(Vector3(r, tall, r)), Vector3(0, 0.08, 0)),
			0.05 * i, 0.22])
	StrandFx.up(root, StrandFx.helix(0.8, top), WIND, lines, life, {"spin": -spin, "swell": Vector2(0.75, 1.1), "wisp": 0.8, "climb": 0.25})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"squall_line":
			twist(root, 0.75 * sc, 1.3 * sc, 0.5)
			PuffFx.burst(root, Color(CREAM[0]), Color(CREAM[1]), PuffFx.ring(7, 0.5 * sc, 0.55 * sc, 1.6, 0.5), 0.6, 0.55)
		"storm_wall", "red_spot":
			var tones: Array = AMBER if rec.ground == "red_spot" else CREAM
			twist(root, 0.7 * sc, 2.1 * sc, 0.8, 4, 1.5)
			PuffFx.burst(root, Color(tones[0]), Color(tones[1]), PuffFx.ring(9, 0.6 * sc, 0.6 * sc, 3.2, 0.7), 0.8, 0.6)
		"calm_eye":
			twist(root, 0.85 * sc, 1.9 * sc, 0.7, 4, 0.7)
		_:
			twist(root, 0.7 * sc, 1.1 * sc, 0.6)


## Pressure Front catches a dasher: a tight whirl drags at its feet.
func struck(_ev: Dictionary, _u, target, root: Node3D, _rec: Dictionary) -> bool:
	var sc := AbilityFx._scale(target)
	twist(root, 0.95 * sc, 1.0 * sc, 0.9, 4, 0.8, 9.0)
	PuffFx.burst(root, Color(CREAM[0]), Color(CREAM[1]), PuffFx.ring(8, 0.95 * sc, 0.5 * sc, -0.8, 0.3), 0.8, 0.5)
	return true


## Squall: a rolling front of cloud tears down the cone, curved lines of wind
## ahead of it.
func cone(strike, root: Node3D, _rec: Dictionary) -> bool:
	var far: float = strike.length
	var half := deg_to_rad(float(strike.angle) * 0.5)
	var arcs := []
	for i in 7:
		var odd := RiseFx.odd(i * 3 + 1)
		var size := far * (0.97 - 0.05 * (i % 3))
		arcs.append([Transform3D(Basis(Vector3.UP, half * 0.5 * (odd - 0.5)) * Basis.from_scale(Vector3(size, 1, size)),
			Vector3(0, 0.25 + 0.28 * i * (0.7 + 0.4 * odd), 0)), 0.035 * i, 0.34])
	StrandFx.up(root, StrandFx.arc(half * 1.7), WIND, arcs, 0.62, {"swell": Vector2(0.12, 1.0), "wisp": 0.7})
	# Straight gusts that streak out through the middle.
	var gusts := []
	for i in 7:
		var a := half * 0.85 * (i / 3.0 - 1.0)
		var lay := Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, PI / 2.0 - 0.05)
		gusts.append([Transform3D(lay * Basis.from_scale(Vector3(1, far * 0.62, 1)), Vector3(sin(a), 0, cos(a)) * far * 0.3 + Vector3(0, 0.3 + 0.9 * RiseFx.odd(i + 5), 0)),
			0.04 + 0.1 * RiseFx.odd(i * 7), 0.2])
	StrandFx.up(root, StrandFx.line(), WIND, gusts, 0.5, {"wisp": 0.6})
	# Three waves of cloud, each thrown harder than the last.
	var clouds := []
	for row in 3:
		var count := 8 + 3 * row
		for i in count:
			var odd := RiseFx.odd(i * 5 + row * 11)
			var a := half * 0.9 * (2.0 * (i + 0.5) / count - 1.0) + 0.1 * (odd - 0.5)
			var way := Vector3(sin(a), 0, cos(a))
			var reach := far * (0.45 + 0.22 * row) * (0.85 + 0.2 * odd)
			clouds.append([way * 0.7 + Vector3(0, 0.3 + 0.3 * odd, 0), way * reach * 5.0 + Vector3(0, 1.2 * odd, 0),
				0.8 + 0.34 * row * (0.6 + 0.5 * odd), 0.03 * (2 - row)])
	PuffFx.burst(root, Color(CREAM[0]), Color(CREAM[1]), clouds, 0.78, 0.62, {"drag": 5.0, "rise": 0.5, "grow": 1.9})
	return true


## Eye of the Storm: the wind folds around them both and closes overhead.
func help(root: Node3D, _rec: Dictionary, sc: float, _u, _src) -> bool:
	VeilFx.raise(root, CREAM, 0.95 * sc, 1.7 * sc, 1.1, {"spin": 5.0, "climb": 1.6, "cover": 0.45, "thick": 0.6, "flare": -0.25})
	twist(root, 0.95 * sc, 1.9 * sc, 1.0, 4, 0.45)
	return true


## She rides the wind: threads stream behind her and cloud boils off the path.
func dash(u, _rec: Dictionary) -> bool:
	var wake := Wake.new()
	wake.rider = u
	return AbilityFx.spawn_into_world(wake, Vector3(u.global_position.x, 0, u.global_position.z))


## Basic attack: the little storm off her palm, spinning point first.
func bolt(node: Node3D, _rec: Dictionary, _u) -> void:
	# A twister on its side, point first, with dust torn off its open end.
	var spin := HandShots.spinner(node, 9.0)
	for i in 2:
		var cone := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.height = 1.0
		mesh.top_radius = 0.045 + 0.02 * i
		mesh.bottom_radius = 0.2 + 0.1 * i
		mesh.radial_segments = 20
		mesh.rings = 6
		mesh.cap_top = false
		mesh.cap_bottom = false
		cone.mesh = mesh
		cone.material_override = _funnel()
		cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cone.transform = Transform3D(HandShots.FORE, Vector3(0, 0, -0.1 - 0.12 * i))
		spin.add_child(cone)
	StrandFx.up(spin, StrandFx.helix(2.5, 0.12), WIND, [[Transform3D(HandShots.FORE * Basis.from_scale(Vector3(0.32, 1.0, 0.32)), Vector3(0, 0, -0.62)), 0.0, 0.06]],
		HandShots.FLIGHT, {"taper": 0.3, "wisp": 0.3})
	HandShots.streak(node, AMBER, 0.7, 0.2, Vector3(0, 0, 0.42))


static func _funnel() -> ShaderMaterial:
	if _funnel_mat == null:
		_funnel_mat = ShaderMaterial.new()
		_funnel_mat.shader = preload("res://visuals/fx_kits/gyre_funnel.gdshader")
		_funnel_mat.set_shader_parameter("dark", Color(AMBER[0]))
		_funnel_mat.set_shader_parameter("mid", Color(WIND[1]))
		_funnel_mat.set_shader_parameter("light", Color(CREAM[2]))
	return _funnel_mat


func loose(f: Node3D, _rec: Dictionary, _u) -> void:
	HandShots.hoop(f, WIND, 0.36, 0.28)
	HandShots.hoop(f, WIND, 0.24, 0.28, 0.32, 0.1, 0.05)
	PuffFx.burst(f, Color(CREAM[0]), Color(CREAM[1]), HandShots.puffs(5, 0.26, 1.0, 1.4), 0.4, 0.45)


func landed(root: Node3D, _rec: Dictionary, _u) -> void:
	var lie := Node3D.new()
	lie.position.y = -0.55
	root.add_child(lie)
	twist(lie, 0.3, 0.95, 0.45, 3, 1.7, 14.0)
	PuffFx.burst(root, Color(CREAM[0]), Color(CREAM[1]), HandShots.puffs(7, 0.32, 1.8, 0.7), 0.45, 0.5)



class Wake extends Node3D:
	const STEP := 0.8
	var rider: Node3D
	var _skin := SkinKit.painting
	var _last := Vector3.INF
	var _dash_watch := AbilityFx.DashWatch.new()
	var _t := 0.0
	var _n := 0
	var _ended := false

	func _process(delta: float) -> void:
		_t += delta
		if _ended:
			return
		if not AbilityFx._ok(rider) or _t > 1.5 or (_dash_watch.over(rider, _t)):
			_ended = true
			get_tree().create_timer(1.0, false).timeout.connect(queue_free)
			return
		var here := Vector3(rider.global_position.x, 0, rider.global_position.z)
		if _last == Vector3.INF:
			_last = here
		var way := here - _last
		if way.length() < STEP:
			return
		var from := to_local(_last)
		_last = here
		_n += 1
		if not AbilityFx.viewer_sees(rider):
			return
		var side := way.normalized().cross(Vector3.UP)
		var lay := Basis(Quaternion(Vector3.UP, way.normalized()))
		var lines := []
		for i in 3:
			var out := side * (i - 1) * 0.42 + Vector3(0, 0.45 + 0.55 * RiseFx.odd(_n * 3 + i), 0)
			lines.append([Transform3D(lay * Basis.from_scale(Vector3(1, way.length() * 2.4, 1)), from + out - way), 0.0, 0.2])
		var previous := SkinKit.painting
		SkinKit.painting = _skin
		StrandFx.up(self, StrandFx.line(), WIND, lines, 0.45, {"wisp": 0.4, "wriggle": 0.08})
		var puffs := []
		for i in 3:
			var odd := RiseFx.odd(_n * 5 + i)
			puffs.append([from + Vector3(0, 0.3, 0) + side * (odd - 0.5), side * (i - 1) * 1.4 + Vector3(0, 0.5 * odd, 0), 0.55 + 0.3 * odd, 0.03 * i])
		PuffFx.burst(self, Color(CREAM[0]), Color(CREAM[1]), puffs, 0.7, 0.5)
		SkinKit.painting = previous
