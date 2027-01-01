extends FxKit
## Bulkhead's effects: blast doors slammed up out of the deck, a hatch wheeled
## shut round an ally, and air tearing out of a breached hull.

const STEEL := Color("66788C")
const LIP := Color("A9BCCD")
const HAZARD := Color("FFDC2E")
const STEAM := [Color("8E9BA6"), Color("F4F8FA")]
const DECK := Color("59616F")


func _init() -> void:
	shader = preload("res://visuals/fx_kits/bulkhead.gdshader")
	grounds = ["brace", "blast_door", "hatch_door", "leak", "decompress"]
	motes = false


## A blast door one unit wide and tall, its top corners cut off.
func _door() -> ArrayMesh:
	return RiseFx.cut("door", PackedVector2Array([Vector2(-0.5, 0), Vector2(-0.5, 0.86), Vector2(-0.38, 1.0), Vector2(0.38, 1.0), Vector2(0.5, 0.86), Vector2(0.5, 0)]), 0.2)


## Three hazard stripes that sit proud of a door, front and back.
func _stripes() -> ArrayMesh:
	return RiseFx._made("door_stripes", func(st: SurfaceTool) -> void:
		for i in 3:
			var x := -0.42 + 0.29 * i
			var bar := [Vector3(x, 0.44, 0.13), Vector3(x + 0.14, 0.72, 0.13), Vector3(x + 0.28, 0.72, 0.13), Vector3(x + 0.14, 0.44, 0.13)]
			RiseFx._face(st, bar)
			var back := bar.map(func(v: Vector3) -> Vector3: return Vector3(v.x, v.y, -v.z))
			back.reverse()
			RiseFx._face(st, back))


func _doors(root: Node3D, pieces: Array, life: float) -> void:
	RiseFx.up(root, _door(), STEEL, LIP, pieces, life, 0.35, 0.93)
	RiseFx.up(root, _stripes(), HAZARD.darkened(0.12), HAZARD, pieces, life, 0.25)


func _steam(root: Node3D, puffs: Array, life := 0.8, thick := 0.5) -> void:
	PuffFx.burst(root, STEAM[0], STEAM[1], puffs, life, thick, {"rise": 0.7})


func _grind(root: Node3D, r: float, count: int) -> void:
	AbilityFx.particles(root, {"tex": "spark", "col": Color(1.8, 1.35, 0.5), "size": 0.08, "amount": count, "life": 0.45, "ring": [r * 0.85, r],
		"dir": Vector3.UP, "spread": 50.0, "speed": 4.0, "gravity": Vector3(0, -12, 0), "pos": Vector3(0, 0.1, 0), "once": true})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"blast_door":
			_steam(root, PuffFx.ring(6, 0.6 * sc, 0.8, 1.8, 0.8), 0.6)
		"hatch_door":
			_doors(root, RiseFx.ring(4, 0.85 * sc, Vector3(0.75, 0.9, 0.8) * sc, 0.05, 0.0, 0.0), 0.55)
			_steam(root, PuffFx.ring(7, 0.7 * sc, 0.7, 1.4, 1.2), 0.7)
		"leak":
			_steam(root, PuffFx.ring(8, 0.6 * sc, 0.9, 1.8, 1.6), 0.8)
			_valve(root, Vector3(0, 1.0 * sc, 1.0 * sc), 0.42 * sc, 0.6)
		"decompress":
			# The door itself is the zone's (wide_door(), below).
			_steam(root, PuffFx.ring(14, 0.9 * sc, 1.2, 4.2, 1.6), 0.9)
		_:
			_doors(root, RiseFx.ring(5, 0.9 * sc, Vector3(0.8, 0.8, 0.8) * sc, 0.05, 0.0, 0.0), 0.7)
			_grind(root, 0.9 * sc, 10)


## Blast Door: a ring of doors slams up at the feet and shoves everyone out.
func land(area, root: Node3D, rec: Dictionary, _mat: ShaderMaterial) -> void:
	if rec.ground != "blast_door":
		return
	var r: float = area.radius
	var ring := Node3D.new()
	root.add_child(ring)
	_doors(ring, RiseFx.ring(8, r * 0.84, Vector3(r * 0.56, r * 0.5, r * 0.5), 0.12, 0.0, 0.0), 0.75)
	ring.scale = Vector3(0.45, 0.8, 0.45)
	var tw := ring.create_tween()
	tw.tween_property(ring, "scale", Vector3.ONE, 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	_steam(root, PuffFx.ring(18, r * 0.5, r * 0.5, r * 1.9, 0.9), 0.85, 0.55)
	_grind(root, r * 0.85, 26)
	TossFx.fling(root, TossFx.shard(), STEEL, HAZARD, 9, Vector3(0, 0.2, 0), {"out": r * 1.8, "up": 3.6, "size": 0.18, "heat": 0.3, "ring": r * 0.4})


## A valve wheel spun shut, facing the camera.
func _valve(root: Node3D, at: Vector3, r: float, life: float) -> void:
	var wheel := Node3D.new()
	root.add_child(wheel)
	wheel.position = at
	wheel.rotation.x = -0.7
	var spin := Node3D.new()
	wheel.add_child(spin)
	var paint := DarkRelay.hull_mat(HAZARD)
	var steel := DarkRelay.hull_mat(STEEL)
	var rim := TorusMesh.new()
	rim.inner_radius = r * 0.76
	rim.outer_radius = r
	rim.rings = 24
	rim.ring_segments = 8
	AbilityFx._mesh(spin, rim, paint, Vector3.ZERO, Vector3(90, 0, 0))
	for i in 3:
		AbilityFx._mesh(spin, AbilityFx._box(Vector3(r * 1.7, r * 0.16, r * 0.14)), paint, Vector3.ZERO, Vector3(0, 0, 60 * i))
	AbilityFx._mesh(spin, AbilityFx._cyl(r * 0.24, r * 0.36), steel, Vector3.ZERO, Vector3(90, 0, 0))
	var tw := wheel.create_tween()
	tw.tween_property(wheel, "scale", Vector3.ONE, 0.1).from(Vector3.ONE * 0.05)
	tw.parallel().tween_property(spin, "rotation:z", -TAU * 1.25, life * 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_interval(maxf(life * 0.3 - 0.12, 0.0))
	tw.tween_property(wheel, "scale", Vector3.ONE * 0.02, 0.12)


## Seal Off's hatch closes on the ally; Reinforced is a quick brace of doors.
func help(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> bool:
	if rec.ground != "hatch_door":
		_doors(root, RiseFx.ring(3, 0.85 * sc, Vector3(0.75, 0.65, 0.8) * sc, 0.05, 0.0, 0.0, PI), 0.75)
		_steam(root, PuffFx.ring(5, 0.7 * sc, 0.6, 1.0, 0.8), 0.6, 0.4)
		return true
	for s: float in [-1.0, 1.0]:
		# Two halves of a round hatch run in from the sides and meet.
		var half := Node3D.new()
		root.add_child(half)
		var walls := []
		for i in 4:
			var a := s * (PI * (i + 0.5) / 4.0)
			var near := maxf(cos(a), 0.0)
			walls.append([Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3(0.78, 1.35 * (1.0 - 0.45 * near), 0.8) * sc), Vector3(sin(a), 0, cos(a)) * 0.98 * sc), 0.0])
		_doors(half, walls, 1.05)
		half.position.x = s * 1.1 * sc
		var tw := half.create_tween()
		tw.tween_property(half, "position:x", 0.0, 0.2).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	_valve(root, Vector3(0, 0.75, 1.25) * sc, 0.4 * sc, 0.95)
	# Air hisses out of the two seams as they meet.
	VentFx.open(root, STEAM[0], STEAM[1], [[Vector3(0, 1.0, -0.95) * sc, Vector3(0.7, 1.3, -0.3) * sc, 0.6 * sc, 0.18], [Vector3(0, 1.0, -0.95) * sc, Vector3(-0.7, 1.3, -0.3) * sc, 0.6 * sc, 0.18],
		[Vector3(0, 0.3, 1.0) * sc, Vector3(1.0, 0.2, 0.5) * sc, 0.45 * sc, 0.18], [Vector3(0, 0.3, 1.0) * sc, Vector3(-1.0, 0.2, 0.5) * sc, 0.45 * sc, 0.18]], 0.75, 0.5, 5)
	_grind(root, 1.0 * sc, 12)
	return true


## Pressure Leak: the gas blows for as long as the field does.
func fill(field, zone: Node3D, _rec: Dictionary) -> void:
	var r: float = field.ability.radius
	var wait: float = field.ability.delay
	var last := maxf(field.ability.duration, 0.4)
	var vents := []
	var hiss := []
	var grates := []
	for i in 8:
		var a := TAU * i / 7.0 + 0.3
		var here := Vector3(sin(a), 0, cos(a)) * r * (0.62 if i < 7 else 0.0)
		var near := maxf(here.z / r, 0.0)
		var tall := (1.75 + 0.6 * RiseFx.odd(i * 3)) * (1.0 - 0.75 * near)
		vents.append([here, Vector3(sin(a) * 0.35, 1.0, cos(a) * 0.35).normalized() * tall, 0.62, wait + 0.05 * RiseFx.odd(i)])
		hiss.append([here, Vector3(0, 0.45, 0), 0.32, 0.0])
		# The plating each jet has burst through.
		for k in 3:
			var b := a + TAU * k / 3.0
			var tip := Basis(Vector3.UP, b) * Basis(Vector3.RIGHT, 0.75)
			grates.append([Transform3D(tip * Basis.from_scale(Vector3(0.34, 0.3, 0.34)), here + Vector3(sin(b), 0, cos(b)) * 0.2), wait])
	if wait > 0.15:
		VentFx.open(zone, STEAM[0], STEAM[1], hiss, wait, 0.5, 3)
	VentFx.open(zone, STEAM[0], STEAM[1], vents, last, 0.6, 12, {"drag": 2.4})
	_cores(zone, vents, wait, last)
	RiseFx.up(zone, RiseFx.slab(), DECK, HAZARD, grates, last, 0.3, 0.8)


## The white-hot middle of each jet, where the gas is still too fast to billow.
func _cores(zone: Node3D, vents: Array, wait: float, last: float) -> void:
	var tongues := []
	for v in vents:
		tongues.append([v[0], 0.5, v[1].length() * 0.95, 0.0, v[1].normalized()])
	var jets := FlameFx.light(zone, ["8FA6B4", "D9E6EC", "FFFFFF"], tongues, 60.0, Vector2.ZERO, false)
	jets.mat.set_shader_parameter("speed", 1.8)
	jets.power = 0.001
	var tw := jets.create_tween()
	tw.tween_interval(maxf(wait, 0.001))
	tw.tween_property(jets, "power", 1.0, 0.12)
	tw.tween_interval(maxf(last - 0.5, 0.01))
	tw.tween_property(jets, "power", 0.001, 0.35)


# ----------------------------------------- his kit (abilities/kits/bulkhead_kit.gd)

func moment(what: String, ev: Dictionary, _u, target, root: Node3D, _rec: Dictionary) -> void:
	match what:
		"sealed":
			# The seal takes it: the hatch slams on whatever came at them.
			var sc := AbilityFx._scale(target) if AbilityFx._ok(target) else 1.0
			_doors(root, RiseFx.ring(6, 1.15 * sc, Vector3(0.8, 1.0, 0.8) * sc, 0.15, 0.0, 0.0), 0.45)
			_grind(root, 1.2 * sc, 18)
			_steam(root, PuffFx.ring(8, 1.0 * sc, 0.6, 2.2, 0.7), 0.6, 0.45)
		"open":
			var way := Vector3(float(ev.get("px", 0.0)), 0.0, float(ev.get("pz", 1.0)))
			var half := float(ev.get("r", 3.5))
			var reach := float(ev.get("n", 3.0))
			var face := Node3D.new()
			root.add_child(face)
			face.rotation.y = atan2(way.x, way.z)
			# The panels are thrown down flat and the air goes out over them.
			_doors(face, _panels(half, 0.55, 0.9), 0.4)
			var puffs := []
			var wind := []
			var n := ceili(half * 2.0)
			for i in n:
				var x := lerpf(-half, half, (i + 0.5) / n)
				puffs.append([Vector3(x, 0.35, 0.3), Vector3(0.3 * RiseFx.odd(i), 0.5, reach * 2.2), 1.0, 0.03 * RiseFx.odd(i * 3)])
				wind.append([Vector3(x, 0.15, 0.2), Vector3(0, 0.4, reach * 1.6), 0.7, 0.05 * RiseFx.odd(i)])
			_steam(face, puffs, 0.7, 0.6)
			VentFx.open(face, STEAM[0], STEAM[1], wind, 0.45, 0.5, 5)
			TossFx.fling(face, TossFx.shard(), STEEL, HAZARD, 10, Vector3(0, 0.4, reach * 0.5), {"out": 5.0, "up": 3.4, "size": 0.18, "heat": 0.3, "ring": 0.8})


func moment_life(_what: String) -> float:
	return 1.4


## A row of doors `half` to each side of him, facing +Z. He is the middle one.
func _panels(half: float, tall: float, lean := 0.0) -> Array:
	var out := []
	var each := maxi(1, roundi(half - 0.55))
	var wide := (half - 0.55) / each
	for side: float in [-1.0, 1.0]:
		for i in each:
			out.append([Transform3D(Basis(Vector3.RIGHT, lean) * Basis.from_scale(Vector3(wide * 1.02, tall, 1.0)), Vector3(side * (0.55 + wide * (i + 0.5)), 0, 0)), 0.03 * i])
	return out


## Seal Off's ring of low hatches round whoever is sealed.
func seal(z) -> SealLook:
	var out := SealLook.new()
	z.add_child(out)
	var r: float = z.radius - 0.35
	_doors(out, RiseFx.ring(5, r, Vector3(0.62, 0.4, 0.7), 0.1, 0.0, 0.0), maxf(z.left, 0.3))
	return out


class SealLook extends Node3D:
	func follow(z, delta: float) -> void:
		visible = z.host != null and is_instance_valid(z.host) and AbilityFx.viewer_sees(z.host)
		# Two seals turn faster than one.
		rotation.y += delta * (0.5 + 0.5 * float(z.info.get("n", 1)))


## Decompression's door, built the first time it is drawn.
func wide_door(z) -> DoorLook:
	var out := DoorLook.new()
	z.add_child(out)
	_doors(out, _panels(z.radius, 1.5), maxf(z.left, 0.3))
	_steam(out, PuffFx.ring(12, 1.6, 0.8, 1.6, 0.5), 0.6, 0.4)
	# A sill the width of the door, in its team's color: who gets through.
	var team := DarkRelay.glow_mat(Game.team_color(z.team), 1.6)
	out.sills.append(team)
	for front: float in [-0.42, 0.42]:
		AbilityFx._mesh(out, GearFx._box(z.radius * 2.0, 0.05, 0.09), team, Vector3(0, 0.04, front), Vector3.ZERO)
	return out


class DoorLook extends Node3D:
	var sills: Array = []

	func follow(z, _delta: float) -> void:
		visible = z.host == null or not is_instance_valid(z.host) or AbilityFx.viewer_sees(z.host)
		rotation.y = atan2(z.dir.x, z.dir.z)
		# It blinks in the last three quarters of a second.
		for m in sills:
			m.emission_energy_multiplier = 0.3 if z.left < 0.75 and fmod(z.left * 6.0, 1.0) < 0.5 else 1.6
