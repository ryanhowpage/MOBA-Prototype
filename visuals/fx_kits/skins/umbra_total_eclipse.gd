extends "res://visuals/fx_kits/umbra.gd"
## Total Eclipse: a black disk and what is left of the sun behind it. Every
## ability slides the one over the other: form 1 in full daylight, form 2 in a
## sunset, form 3 with nothing but the white crown and the stars.

const Night := preload("res://visuals/fx_kits/skins/night.gd")
const Burning := preload("res://visuals/fx_kits/skins/burning.gd")
## The light of each form: edge, body, heart.
const SKY := [["D88A14", "FFCF5A", "FFF8DC"], ["C06A1C", "FFA658", "FFEBC8"], ["98A6D4", "F0F4FF", "FFFFFF"]]
const DARK := [Color("0A0A12"), Color("3A3A52")]
const STAR := "F4F6FF"

static var _moon_mesh: SphereMesh


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/umbra_total_eclipse.gdshader")


## The sun `size` wide at `at`, and the black disk that slides over it in
## `secs`; when they meet, the crown opens. Gone at `life`.
func _cover(root: Node3D, f: int, at: Vector3, size: float, secs: float, life: float) -> Node3D:
	var sky := Node3D.new()
	sky.position = at
	root.add_child(sky)
	OrbFx.hang(sky, OrbFx.SUN, SKY[f], [[Vector3.ZERO, size, 0.0]], secs + 0.12, {"dawn": 0.08, "dusk": 0.12, "boil": 1.5, "reach": 2.0})
	OrbFx.hang(sky, OrbFx.ECLIPSE, SKY[f], [[Vector3(0, 0, 0.02), size, secs, 0.8]], maxf(life - secs, 0.1), {"dawn": 0.06, "dusk": 0.3, "reach": 2.6 + 0.3 * f, "swell": Vector2(1.0, 1.08)})
	if _moon_mesh == null:
		_moon_mesh = SphereMesh.new()
		_moon_mesh.radius = 1.0
		_moon_mesh.height = 2.0
		_moon_mesh.radial_segments = 32
		_moon_mesh.rings = 16
	var ink := StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.albedo_color = Color(0.008, 0.008, 0.016)
	var moon := MeshInstance3D.new()
	moon.mesh = _moon_mesh
	moon.material_override = ink
	moon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	moon.scale = Vector3.ONE * size * 0.97
	sky.add_child(moon)
	# Toward the camera, so it passes in front of the sun.
	var eye := sky.get_viewport().get_camera_3d() if sky.is_inside_tree() else null
	var front := (sky.global_position.direction_to(eye.global_position) if eye != null else Vector3(0, 0.62, 0.78)) * size
	moon.position = front + Vector3(2.3 * size, 0.7 * size, 0)
	var tw := moon.create_tween()
	tw.tween_property(moon, "position", front, secs).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(moon.hide)
	return sky


func _stars(root: Node3D, f: int, count: int, at: Vector3, r: float, up: float, life := 0.9, delay := 0.0) -> void:
	Night.motes(root, STAR if f == 2 else SKY[f][1], count, at, r, up, 0.075 + 0.015 * f, life, delay)


func _dim(root: Node3D, puffs: Array, life: float, thick := 0.55) -> void:
	PuffFx.burst(root, DARK[0], DARK[1], puffs, life, thick, {"rise": 0.3, "dense": 0.35})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	var f := Burning.form(rec)
	match rec.key:
		"umbra:Q":
			_dim(root, PuffFx.ring(5, 0.45 * sc, 0.7 * sc, 1.4, 0.4), 0.45)
		"umbra:W":
			# First contact to totality in half a second, and then the light of
			# it runs out to everyone it covers.
			_cover(root, f, Vector3(0, 3.0, -0.55) * sc, (0.52 + 0.07 * f) * sc, 0.3, 1.1)
			Burning.hoops(root, SKY[f], [[0.30, 3.8, 0.22, 0.40], [0.75, 3.7, 0.30, 0.26]], 0.55, Vector2(0.15, 1.0))
			_dim(root, PuffFx.ring(16, 0.9 * sc, 1.6, 5.5, 0.3), 0.75, 0.4)
			_stars(root, f, 14 + 10 * f, Vector3(0, 1.0, 0), 3.4, 1.0, 1.0, 0.15)
		"umbra:E":
			_dim(root, PuffFx.ring(7, 0.55 * sc, 0.85 * sc, 1.2, 0.8), 0.65)
			Burning.hoops(root, SKY[f], [[0.9 * sc, 0.95 * sc, 0.0, 0.24]], 0.3, Vector2(1.0, 0.15))
		"umbra:R":
			_dim(root, PuffFx.ring(10, 0.7 * sc, 1.0 * sc, 3.2, 0.5), 0.75)
			_corona(root, f, 9 + 3 * f, 0.7 * sc, 2.3 * sc, 0.6)
		_:
			# Penumbra: a small sun behind his shoulder is covered, and the
			# crown of it stays round him as the shield.
			_cover(root, f, Vector3(0, 1.75, -0.6) * sc, (0.46 + 0.05 * f) * sc, 0.22, 0.9)
			Burning.hoops(root, SKY[f], [[0.5 * sc, 1.0 * sc, 0.15, 0.2], [1.3 * sc, 1.0 * sc, 0.2, 0.16]], 0.6, Vector2(1.25, 1.0))
			_stars(root, f, 6 + 6 * f, Vector3(0, 0.5, 0), 0.8 * sc, 1.4 * sc, 0.9, 0.1)


## Rays of the crown standing in a ring.
func _corona(root: Node3D, f: int, count: int, r: float, tall: float, life: float) -> void:
	var rays := []
	for i in count:
		var a := TAU * (i + 0.4 * RiseFx.odd(i)) / count
		var way := Vector3(cos(a), 0, sin(a))
		rays.append([way * r, (Vector3.UP + way * 0.35) * tall * (0.55 + 0.6 * RiseFx.odd(i * 3)) * (1.0 - 0.45 * maxf(sin(a), 0.0)), 0.24, 0.05 * RiseFx.odd(i * 5)])
	RayFx.light(root, SKY[f], rays, life, {"flow": 4.0, "foot": 0.3, "tip": 0.1, "taper": 0.8})


## Crescent Snap: the disk itself crosses the arc, with the sun's edge burning
## round it, out to the end of its reach.
func cone(strike, root: Node3D, rec: Dictionary) -> bool:
	var f := Burning.form(rec)
	var reach: float = strike.length
	var wide := deg_to_rad(float(strike.angle)) * 1.05
	SlashFx.cut(root, SKY[f], wide, [[SlashFx.at(0.75, reach * 0.98, 0.0, 0.05), 0.0, 1.0]], 0.75, {"swell": Vector2(0.35, 1.0), "sweep": 0.12, "dark": 1.0, "body": 0.6})
	SlashFx.cut(root, SKY[f], wide * 0.8, [[SlashFx.at(1.15, reach * 0.66, 0.0, -0.18), 0.05, -1.0]], 0.55, {"swell": Vector2(0.3, 1.0), "sweep": 0.12, "dark": 1.0, "body": 0.35})
	var turn := Node3D.new()
	root.add_child(turn)
	OrbFx.hang(turn, OrbFx.ECLIPSE, SKY[f], [[Vector3.ZERO, reach * (0.13 + 0.015 * f), 0.0, 0.4]], 0.42, {"dawn": 0.04, "dusk": 0.2, "reach": 2.6})
	turn.position = Vector3(0, 0.95, reach * 0.25)
	turn.create_tween().tween_property(turn, "position:z", reach * 0.80, 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	if f > 0:
		var rays := []
		for i in 5 + 3 * f:
			var a := wide * ((i + 0.5) / (5.0 + 3.0 * f) - 0.5)
			var way := Vector3(sin(a), 0, cos(a))
			rays.append([way * reach * 0.3 + Vector3(0, 0.8, 0), way * reach * (0.5 + 0.15 * RiseFx.odd(i)), 0.2, 0.05 + 0.02 * RiseFx.odd(i * 3)])
		RayFx.light(root, SKY[f], rays, 0.35, {"flow": 10.0, "foot": 0.3, "tip": 0.3, "taper": 0.7})
	AbilityFx.particles(root, {"tex": "dot", "col": Color(SKY[f][1]) * 1.6, "pos": Vector3(0, 0.8, reach * 0.35), "box": Vector3(reach * 0.25, 0.2, 0.3),
		"amount": 16 + 6 * f, "life": 0.45, "speed": reach * 1.7, "dir": Vector3(0, 0.12, 1), "spread": rad_to_deg(wide) * 0.4, "size": 0.1, "once": true})
	return true


## Eclipse Step: only the disk crosses the gap, with its thin bright edge.
func dash(u, rec: Dictionary) -> bool:
	var form := Burning.form(rec)
	var f := AbilityFx.Follow.new()
	f.target = u
	f.offset = Vector3(0, 0.95, 0)
	f.until_not_dashing = true
	f.face_motion = true
	f.max_time = 1.5
	f.linger = 0.7
	if not AbilityFx.spawn_into_world(f, u.global_position + f.offset):
		return true
	var seen := Seen.new()
	seen.unit = u
	f.add_child(seen)
	OrbFx.hang(f, OrbFx.ECLIPSE, SKY[form], [[Vector3.ZERO, 0.72 + 0.06 * form, 0.0, 0.3]], 60.0, {"dawn": 0.03, "reach": 2.0 + 0.3 * form})
	RayFx.light(f, SKY[form], [[Vector3(0.55, 0, 0), Vector3(0, 0, -2.2), 0.24, 0.0], [Vector3(-0.55, 0, 0), Vector3(0, 0, -2.2), 0.24, 0.0], [Vector3(0, 0.6, 0), Vector3(0, 0, -2.6), 0.24, 0.0]], 60.0, {"flow": 12.0, "foot": 0.05, "tip": 0.8, "taper": 0.8})
	AbilityFx.particles(f, {"tex": "smoke", "col": Color(0.03, 0.03, 0.07, 0.7), "add": false, "sphere": 0.5, "amount": 34, "life": 0.55,
		"speed": 0.5, "spread": 180.0, "size": 0.7, "grow": 1.5, "world": true})
	AbilityFx.particles(f, {"tex": "dot", "col": Color(SKY[form][1]) * 1.6, "sphere": 0.55, "amount": 20 + 8 * form, "life": 0.6,
		"speed": 0.3, "spread": 180.0, "size": 0.09, "world": true})
	return true


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	var f := Burning.form(rec)
	if rec.key != "umbra:E":
		HandShots.burst(root, SKY[f], 6 + 2 * f, 0.6 * sc, 0.14, 0.24, 0.0)
		return
	# The sun comes out again under them, all at once.
	var here := AbilityFx.spawn_root(Vector3(root.global_position.x, 0.0, root.global_position.z), 1.3)
	if here == null:
		return
	_corona(here, f, 9 + 3 * f, 0.5 * sc, 2.2 * sc, 0.5)
	Burning.hoops(here, SKY[f], [[0.15, 1.35 * sc, 0.0, 0.3], [0.5, 1.0 * sc, 0.05, 0.2]], 0.45)
	_dim(here, PuffFx.ring(8, 0.6 * sc, 0.9 * sc, 2.4, 1.0), 0.7)
	_stars(here, f, 8 + 6 * f, Vector3(0, 0.4, 0), 1.0 * sc, 1.6, 0.8)


## Totality on each ally: the covered sun over them and its ring closing on
## them as the shield.
func help(root: Node3D, rec: Dictionary, sc: float, u, src) -> bool:
	if rec.key != "umbra:W":
		return false
	if rec.cue != "shielded":
		return true
	var f := Burning.form(rec)
	if AbilityFx._ok(src) and u != src:
		StrandFx.cord(src, u, 0.5, SKY[f], [], 0.2)
		OrbFx.hang(root, OrbFx.ECLIPSE, SKY[f], [[Vector3(0, 2.7, -0.4) * sc, (0.27 + 0.04 * f) * sc, 0.1, 0.8]], 0.9, {"dawn": 0.15, "dusk": 0.35})
	Burning.hoops(root, SKY[f], [[0.4 * sc, 0.95 * sc, 0.15, 0.2], [1.2 * sc, 0.95 * sc, 0.2, 0.16]], 0.6, Vector2(1.5, 1.0))
	_stars(root, f, 5 + 4 * f, Vector3(0, 0.4, 0), 0.7 * sc, 1.3 * sc, 0.8, 0.2)
	return true


## Full Eclipse: the sun hangs over the zone and is covered as it opens. The
## horizon burns all the way round, and the stars come out inside.
func fill(field, zone: Node3D, rec: Dictionary) -> void:
	var f := Burning.form(rec)
	var r: float = field.ability.radius
	var last := maxf(field.ability.duration, 0.3)
	var wall := MeshInstance3D.new()
	var tube := CylinderMesh.new()
	tube.top_radius = r * 0.93
	tube.bottom_radius = r * 0.93
	tube.height = 2.6
	tube.cap_top = false
	tube.cap_bottom = false
	tube.radial_segments = 64
	tube.rings = 1
	wall.mesh = tube
	wall.position.y = 1.3
	wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var veil := ShaderMaterial.new()
	veil.shader = preload("res://visuals/fx_kits/skins/umbra_total_eclipse_veil.gdshader")
	veil.set_shader_parameter("last_light", Color([SKY[0][1], "FFA24A", "FFC48A"][f]))
	veil.set_shader_parameter("stars", 0.35 + 0.65 * f)
	wall.material_override = veil
	zone.add_child(wall)
	var tw := wall.create_tween()
	tw.tween_method(func(v: float) -> void: veil.set_shader_parameter("shown", v), 0.0, 1.0, 0.45).set_ease(Tween.EASE_OUT)
	tw.tween_interval(maxf(last - 0.9, 0.0))
	tw.tween_method(func(v: float) -> void: veil.set_shader_parameter("shown", v), 1.0, 0.0, 0.45)
	_cover(zone, f, Vector3(0, 3.3, -r * 0.36), 0.80 + 0.12 * f, 0.45, last)
	PilotFx.beat(zone, 0.7, maxf(last - 0.7, 0.1), 1.3, func(at: Node3D, _n: int) -> void:
		_stars(at, f, 10 + 8 * f, Vector3(0, 0.5, 0), r * 0.85, 1.6, 1.2), 0.35)
	_dim(zone, PuffFx.disc(14, r * 0.8, 1.6, 0.5), minf(last, 1.6), 0.4)


## A few bright specks at his feet, like light through leaves.
func idle(root: Node3D, _rec: Dictionary, champ) -> void:
	var sc: float = AbilityFx._scale(champ)
	AbilityFx.particles(root, {"tex": "dot", "col": Color(1.3, 1.15, 0.8, 0.8), "ring": [0.35 * sc, 0.65 * sc], "pos": Vector3(0, 0.1, 0),
		"amount": 7, "life": 1.5, "speed": 0.2, "dir": Vector3.UP, "spread": 30.0, "size": 0.07 * sc, "world": true})


## The disk has slid on and nothing is behind it: its edge closes to a bead,
## and the daylight comes back over the deck.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := Burning.form(rec)
	OrbFx.hang(root, OrbFx.ECLIPSE, SKY[f], [[Vector3(0, 2.6, 0) * sc, 0.40 * sc, 0.0, 0.8]], 0.6, {"dawn": 0.02, "dusk": 0.3, "swell": Vector2(1.0, 0.1), "reach": 3.0})
	RayFx.light(root, SKY[f], [[Vector3(0, 2.6, 0) * sc, Vector3(0, 10.0, 0), 0.24 + 0.08 * f, 0.1]], 0.45, {"flow": 18.0, "foot": 0.3, "tip": 0.2, "taper": 0.6})
	Burning.hoops(root, SKY[0], [[0.08, 1.7 * sc, 0.15, 0.3]], 0.7, Vector2(0.1, 1.0))
	_stars(root, f, 10 + 8 * f, Vector3(0, 1.0, 0), 1.0 * sc, 1.6 * sc, 1.0)
	return true


## The bead of light at his edge has won: it breaks out of the crescent he
## has become, and the day goes over the deck in one wide ring.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := Burning.form(rec)
	MomentKit.later(root, VoyagerMoments.BODY_GONE, func() -> void:
		OrbFx.hang(root, OrbFx.SUN, SKY[0], [[Vector3(0, 0.35, 0) * sc, 0.30 * sc, 0.0]], 0.55, {"dawn": 0.04, "dusk": 0.4, "swell": Vector2(0.3, 1.0), "reach": 3.0})
		Burning.rays(root, SKY[0], 7 + 2 * f, Vector3(0, 0.3, 0), 0.1, 1.3 * sc, 0.22, 0.6, 0.45)
		Burning.hoops(root, SKY[0], [[0.10, 1.9 * sc, 0.08, 0.34], [0.10, 1.4 * sc, 0.16, 0.2]], 0.75, Vector2(0.1, 1.0))
		_dim(root, PuffFx.ring(7, 0.5 * sc, 0.7 * sc, 1.6, 0.3), 0.7, 0.35)
		_stars(root, f, 8 + 6 * f, Vector3(0, 0.3, 0), 0.9 * sc, 1.4, 1.2))
	return true
