extends FxKit
## Umbra's effects: solid shadow with the covered sun burning around its edge.

## The corona: outer light, body, heart.
const GOLD := ["B9860A", "FFDA3C", "FFF6CC"]
const NIGHT := [Color("08050E"), Color("3B2D52")]
const STONE := Color("0D0915")


func _init() -> void:
	shader = preload("res://visuals/fx_kits/umbra.gdshader")
	grounds = ["penumbra", "crescents", "totality", "shadow_cones", "full_eclipse"]


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.key:
		"umbra:Q":
			_shadow(root, PuffFx.ring(5, 0.45 * sc, 0.75 * sc, 1.4, 0.4), 0.5)
		"umbra:W":
			# Totality: the disc closes over the sun above him, and its light
			# runs out to everyone it covers.
			_disc(root, Vector3(0, 3.0, -0.55) * sc, 0.55 * sc, 0.95)
			_shadow(root, PuffFx.ring(18, 0.9 * sc, 1.7, 6.0, 0.4), 0.8, 0.5)
			var hoops := []
			for i in 2:
				hoops.append([Transform3D(Basis.from_scale(Vector3.ONE * 3.8), Vector3(0, 0.35 + 0.5 * i, 0)), 0.1 * i, 0.42 - 0.12 * i])
			StrandFx.up(root, StrandFx.hoop(), GOLD, hoops, 0.55, {"swell": Vector2(0.15, 1.0), "taper": 0.0, "wriggle": 0.03})
		"umbra:E":
			_shadow(root, PuffFx.ring(8, 0.55 * sc, 0.95 * sc, 1.2, 0.9), 0.75)
		"umbra:R":
			_shadow(root, PuffFx.ring(10, 0.7 * sc, 1.1 * sc, 3.2, 0.6), 0.8)
			_crown(root, 9, 0.75 * sc, 2.3 * sc, 0.6)
		_:
			# Penumbra: his shadow gathers into a shield around him.
			_shadow(root, PuffFx.ring(8, 0.75 * sc, 0.8 * sc, 0.5, 0.5), 0.8)
			_disc(root, Vector3(0, 1.75, -0.6) * sc, 0.62 * sc, 0.8)


## Crescent Snap: a crescent of shadow flies out to the end of its reach, its
## edge alight.
func cone(strike, root: Node3D, _rec: Dictionary) -> bool:
	var reach: float = strike.length
	var wide := deg_to_rad(float(strike.angle)) * 1.05
	SlashFx.cut(root, GOLD, wide, [[SlashFx.at(0.7, reach * 0.98, 0.0, 0.05), 0.0, 1.0]], 0.75, {"swell": Vector2(0.35, 1.0), "sweep": 0.12, "dark": 1.0, "body": 0.75})
	SlashFx.cut(root, GOLD, wide * 0.8, [[SlashFx.at(1.15, reach * 0.66, 0.0, -0.18), 0.05, -1.0]], 0.55, {"swell": Vector2(0.3, 1.0), "sweep": 0.12, "dark": 1.0, "body": 0.45})
	var puffs := []
	for i in 9:
		var a := wide * (i / 8.0 - 0.5)
		var way := Vector3(sin(a), 0, cos(a))
		puffs.append([way * reach * 0.22 + Vector3(0, 0.45, 0), way * reach * 2.2, 0.9 + 0.4 * RiseFx.odd(i), 0.03])
	_shadow(root, puffs, 0.6)
	AbilityFx.particles(root, {"tex": "dot", "col": Color(1.8, 1.35, 0.4, 1.0), "pos": Vector3(0, 0.8, reach * 0.35), "box": Vector3(reach * 0.25, 0.2, 0.3),
		"amount": 22, "life": 0.45, "speed": reach * 1.7, "dir": Vector3(0, 0.12, 1), "spread": rad_to_deg(wide) * 0.4, "size": 0.1, "once": true})
	return true


## Eclipse Step: he goes as a rolling shadow with a sliver of light in front.
func dash(u, _rec: Dictionary) -> bool:
	var f := AbilityFx.Follow.new()
	f.target = u
	f.offset = Vector3(0, 0.8, 0)
	f.until_not_dashing = true
	f.face_motion = true
	f.max_time = 1.5
	f.linger = 0.8
	if not AbilityFx.spawn_into_world(f, u.global_position + f.offset):
		return true
	var seen := Seen.new()
	seen.unit = u
	f.add_child(seen)
	AbilityFx.particles(f, {"tex": "smoke", "col": Color(0.05, 0.03, 0.09, 0.85), "add": false, "sphere": 0.5, "amount": 48, "life": 0.6,
		"speed": 0.5, "spread": 180.0, "size": 0.75, "grow": 1.5, "world": true})
	AbilityFx.particles(f, {"tex": "dot", "col": Color(1.8, 1.35, 0.4, 1.0), "sphere": 0.55, "amount": 26, "life": 0.5,
		"speed": 0.5, "spread": 180.0, "size": 0.1, "world": true})
	var edge := Node3D.new()
	f.add_child(edge)
	SlashFx.cut(edge, GOLD, 2.6, [[SlashFx.at(0.0, 0.95, 0.0, 0.5), 0.0, 1.0], [SlashFx.at(0.05, 0.9, 0.0, -0.5), 0.0, -1.0]], 60.0,
		{"swell": Vector2.ONE, "sweep": 0.001, "dark": 1.0, "body": 0.7})
	return true


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	if rec.key != "umbra:E":
		return
	# He comes up under them: spikes of shadow throw them off the deck.
	var here := AbilityFx.spawn_root(Vector3(root.global_position.x, 0.0, root.global_position.z), 1.3)
	if here == null:
		return
	RiseFx.up(here, RiseFx.crystal(), STONE, Color(GOLD[1]), RiseFx.ring(7, 0.75 * sc, Vector3(0.42, 1.35, 0.42) * sc, 0.45), 0.75, 1.0, 0.86)
	_shadow(here, PuffFx.ring(9, 0.6 * sc, 1.0 * sc, 2.4, 1.2), 0.8)
	_crown(here, 6, 0.55 * sc, 1.9 * sc, 0.5)


## Totality on each ally: a small eclipse over them, his cord to it, and a
## cloak of shadow that lifts off.
func help(root: Node3D, rec: Dictionary, sc: float, u, src) -> bool:
	if rec.key != "umbra:W":
		return false
	if rec.cue != "shielded":
		return true
	if AbilityFx._ok(src) and u != src:
		StrandFx.cord(src, u, 0.5, GOLD, [], 0.24)
		_disc(root, Vector3(0, 2.7, -0.4) * sc, 0.3 * sc, 0.9)
	_shadow(root, PuffFx.ring(7, 0.6 * sc, 0.8 * sc, 0.5, 1.5), 0.8)
	return true


## Full Eclipse: night stands around the edge and the covered sun hangs over it.
func fill(field, zone: Node3D, _rec: Dictionary) -> void:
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
	veil.shader = preload("res://visuals/fx_kits/umbra_veil.gdshader")
	wall.material_override = veil
	zone.add_child(wall)
	var tw := wall.create_tween()
	tw.tween_method(func(v: float) -> void: veil.set_shader_parameter("shown", v), 0.0, 1.0, 0.35).set_ease(Tween.EASE_OUT)
	tw.tween_interval(maxf(last - 0.8, 0.0))
	tw.tween_method(func(v: float) -> void: veil.set_shader_parameter("shown", v), 1.0, 0.0, 0.45)
	var sun := OrbFx.hang(zone, OrbFx.ECLIPSE, GOLD, [[Vector3.ZERO, 0.85, 0.0]], last, {"dawn": 0.3, "dusk": 0.5, "reach": 3.0})
	sun.position = Vector3(0, 2.0, -r * 0.36)
	sun.create_tween().tween_property(sun, "position:y", 3.4, 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_shadow(zone, PuffFx.disc(16, r * 0.8, 1.7, 0.5), minf(last, 1.6), 0.5)
	AbilityFx.particles(zone, {"tex": "dot", "col": Color(1.6, 1.2, 0.4, 1.0), "ring": [r * 0.75, r * 0.92], "amount": 30, "life": 1.1,
		"speed": 0.8, "dir": Vector3.UP, "spread": 12.0, "size": 0.1})


## Wisps of shadow always trail around his feet.
func idle(root: Node3D, _rec: Dictionary, champ) -> void:
	var sc: float = AbilityFx._scale(champ)
	AbilityFx.particles(root, {"tex": "smoke", "col": Color(0.05, 0.03, 0.09, 0.5), "add": false, "ring": [0.35 * sc, 0.6 * sc], "pos": Vector3(0, 0.12, 0),
		"amount": 9, "life": 1.3, "speed": 0.25, "dir": Vector3.UP, "spread": 40.0, "size": 0.55 * sc, "grow": 1.4, "world": true})


## Hides a dash's light while the viewer can't see who is dashing.
class Seen extends Node:
	var unit

	func _process(_delta: float) -> void:
		var dash := get_parent() as AbilityFx.Follow
		if dash._done:
			return
		dash.visible = AbilityFx.viewer_sees(unit)
		for n in dash.get_children():
			if n is CPUParticles3D:
				n.emitting = dash.visible


# ----------------------------------------------------------------- pieces

func _shadow(root: Node3D, puffs: Array, life: float, thick := 0.72) -> void:
	PuffFx.burst(root, NIGHT[0], NIGHT[1], puffs, life, thick, {"rise": 0.3, "dense": 0.35})


## The covered sun, coming out of nothing at `at`.
func _disc(root: Node3D, at: Vector3, size: float, life: float) -> void:
	OrbFx.hang(root, OrbFx.ECLIPSE, GOLD, [[at, size, 0.0, 0.8]], life, {"dawn": 0.15, "dusk": 0.35, "swell": Vector2(0.7, 1.05)})


## Thin rays of the corona standing in a ring.
func _crown(root: Node3D, count: int, r: float, tall: float, life: float) -> void:
	var rays := []
	for i in count:
		var a := TAU * (i + 0.4 * RiseFx.odd(i)) / count
		var way := Vector3(cos(a), 0, sin(a))
		rays.append([way * r, (Vector3.UP + way * 0.35) * tall * (0.55 + 0.6 * RiseFx.odd(i * 3)) * (1.0 - 0.45 * maxf(sin(a), 0.0)), 0.26, 0.05 * RiseFx.odd(i * 5)])
	RayFx.light(root, GOLD, rays, life, {"flow": 4.0, "foot": 0.3, "tip": 0.1, "taper": 0.8})
