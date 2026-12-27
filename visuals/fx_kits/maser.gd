extends FxKit
## Maser's effects: green microwaves you can see. Every beam is a wave, and
## every wave is in step with the fork: hoops of light that slide off the
## prongs, a ripple on the deck, and one wave that stands still between two
## people for as long as it holds.

const GREEN := ["087A58", "2CF0A8", "E8FFF5"]
const WAVE := preload("res://visuals/fx_kits/maser_wave.gdshader")
## Where the fork sits, in the Voyager's own space.
const FORK := Vector3(-0.2, 1.3, 0.9)


func _init() -> void:
	shader = preload("res://visuals/fx_kits/maser.gdshader")
	grounds = ["in_phase", "long_pulse", "held_note", "kick_pulse", "standing"]


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"long_pulse":
			# The recoil: two hoops thrown off round the body.
			_hoops(root, [[0.5 * sc, 0.9 * sc, 0.0], [1.2 * sc, 1.05 * sc, 0.05]], 0.4, Vector2(0.4, 1.4))
			PaneFx.pool(root, Color(GREEN[1]), 1.7 * sc, 0.45, 0.5)
		"held_note":
			# The note opens: four hoops climb the body, a third apart like a chord.
			_hoops(root, [[0.1 * sc, 0.95 * sc, 0.0], [0.5 * sc, 0.85 * sc, 0.07], [0.95 * sc, 0.75 * sc, 0.14], [1.5 * sc, 0.62 * sc, 0.21]],
					0.75, Vector2(0.7, 1.15), {"climb": 0.7})
			PaneFx.pool(root, Color(GREEN[1]), 1.4 * sc, 0.8, 0.45)
		"kick_pulse":
			# The blast into the floor, a ripple out to its reach, and deck light.
			RayFx.light(root, GREEN, [[Vector3(0, 1.0 * sc, 0.25 * sc), Vector3(0, -0.95 * sc, 0.1 * sc), 0.8 * sc, 0.0]], 0.24, {"tip": 0.02, "boil": 0.9, "flow": 14.0})
			var out := []
			for i in 3:
				out.append([Transform3D(Basis.from_scale(Vector3(1, 1, 1) * (3.0 - 0.75 * i)), Vector3(0, 0.12 + 0.05 * i, 0)), 0.05 * i, 0.24 - 0.05 * i])
			StrandFx.up(root, StrandFx.hoop(), GREEN, out, 0.5, {"swell": Vector2(0.12, 1.0), "taper": 0.0})
			_sparks(root, Vector3(0, 0.15, 0), 9, 0.5 * sc)
			PaneFx.pool(root, Color(GREEN[1]), 3.0, 0.5, 0.6)
		"standing":
			_hoops(root, [[0.2 * sc, 0.6 * sc, 0.0], [1.1 * sc, 0.6 * sc, 0.06]], 0.6, Vector2(0.4, 1.7))
			PaneFx.pool(root, Color(GREEN[1]), 1.8 * sc, 0.7, 0.55)
		_:
			_hoops(root, [[1.15 * sc, 0.45 * sc, 0.0]], 0.35, Vector2(0.5, 1.2))


## Hold The Note: two hoops keep riding up the body while it lasts.
func aura(root: Node3D, rec: Dictionary, life: float, sc: float) -> void:
	if rec.ground != "held_note":
		return
	var out := []
	var n := int(life / 0.45)
	for i in n:
		out.append([Transform3D(Basis.from_scale(Vector3(0.62, 1, 0.62) * sc), Vector3(0, 0.15 * sc, 0)), 0.45 * i, 0.09])
	StrandFx.up(root, StrandFx.hoop(), GREEN, out, 0.9, {"climb": 1.5, "swell": Vector2(1.15, 0.85), "taper": 0.0, "strength": 1.1})


## Long Pulse held: hoops close on the prongs one after another, faster as
## it fills.
func charging(charge: ChargeFx, root: Node3D, _rec: Dictionary) -> void:
	var g := _gather()
	g.charge = charge
	g.skin = SkinKit.painting
	g.position = Vector3.ZERO
	root.add_child(g)


func _gather() -> Gather:
	return Gather.new()


## Long Pulse let go, drawn from `a` to `b` as a LightBeam.
func lit(beam, a: Vector3, b: Vector3, w: float, _rec: Dictionary) -> bool:
	return pulse(a, b, maxf(beam.width, w), w if beam.from_gun else 0.0)


## The wide beam of Long Pulse from `a` to `b`, `wide` across. `full` (0..1)
## is how charged it was and `throat` how thin it leaves the fork.
static func pulse(a: Vector3, b: Vector3, wide: float, throat := 0.0, full := 1.0) -> bool:
	var way := b - a
	var root := AbilityFx.spawn_root(a, 0.9)
	if root == null or way.length() < 0.05:
		return root != null
	var dir := way.normalized()
	var far := way.length()
	var thin := clampf(throat / wide, 0.05, 1.0) if throat > 0.0 else 0.25
	var life := lerpf(0.34, 0.5, full)
	RayFx.light(root, GREEN, [[Vector3.ZERO, way, wide * 1.3, 0.0], [Vector3.ZERO, way, wide * 0.5, 0.0]], life,
			{"tip": 0.03, "foot": 0.0, "boil": 0.35, "flow": 16.0, "throat": thin, "open_by": clampf(1.4 / far, 0.02, 0.6)})
	# The wave itself, wound round the light.
	Wave.along(root, way, wide * 0.55, far / 1.6, life * 1.1, 26.0)
	var turned := Basis(Quaternion(Vector3.UP, dir)) if dir.dot(Vector3.UP) > -0.99 else Basis.IDENTITY
	var hoops := []
	for i in int(lerpf(3.0, 6.0, full)):
		var at := 0.35 + 1.15 * i
		if at < far:
			hoops.append([Transform3D(turned * Basis.from_scale(Vector3.ONE * wide * (0.95 - 0.07 * i)), dir * at), 0.025 * i, 0.12])
	StrandFx.up(root, StrandFx.hoop(), GREEN, hoops, 0.42, {"swell": Vector2(0.35, 1.0), "taper": 0.0})
	# It lights the deck it passes over.
	var strip := Node3D.new()
	strip.position.y = -a.y
	strip.rotation.y = atan2(dir.x, dir.z)
	root.add_child(strip)
	var pool := PaneFx.pool(strip, Color(GREEN[1]), 1.0, 0.5, 0.5)
	pool.scale = Vector3(wide * 0.8, far * 0.62, 1)
	pool.position.z = far * 0.5
	return true


func hit(root: Node3D, rec: Dictionary, sc: float, _u, src) -> void:
	var way := Vector3.UP
	if AbilityFx._ok(src):
		way = (root.global_position - src.global_position) * Vector3(1, 0, 1)
	if rec.ground == "long_pulse":
		_across(root, way, [[0.95 * sc, 0.0], [0.6 * sc, 0.06]], 0.36)
		_sparks(root, Vector3.ZERO, 8, 0.4 * sc)
	elif rec.ground == "kick_pulse":
		_across(root, Vector3.UP, [[0.7 * sc, 0.0]], 0.3)


## The kit's own moments: a step of In Phase on `target`, Hold The Note
## running, and Standing Wave snapping.
func moment(what: String, ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> void:
	if what == "in_phase" or what.begins_with("passive_phase_"):
		var n := clampi(int(ev.get("n", 1)), 1, 5)
		_shot(u, target, n)
		_step(root, n, u, target)
	elif what == "note" and AbilityFx._ok(u) and AbilityFx.viewer_sees(u):
		var life := float(ev.get("dur", 4.0))
		var body := AbilityFx.attach_root(u, life + 1.0)
		if body != null:
			aura(body, rec, life, AbilityFx._scale(u))
	elif what == "r_break":
		var at := _chest(root)
		_across(at, Vector3.UP, [[0.75, 0.0], [0.45, 0.05]], 0.32)
		_sparks(at, Vector3.ZERO, 11, 0.55)


## The beam of an attack that just landed, from the fork to `target`: thicker
## and with a taller wave for each attack in a row.
func _shot(u, target, n: int) -> void:
	if not AbilityFx._ok(u) or not AbilityFx._ok(target) or not AbilityFx.viewer_sees(u):
		return
	var tip: Variant = GunShots.muzzle(u)
	var a: Vector3 = tip if tip != null else u.global_position + FORK.rotated(Vector3.UP, u.rotation.y)
	var way: Vector3 = target.global_position + Vector3(0, 1.05, 0) - a
	var root := AbilityFx.spawn_root(a, 0.5)
	if root == null or way.length() < 0.3:
		return
	RayFx.light(root, GREEN, [[Vector3.ZERO, way, 0.13 + 0.05 * n, 0.0]], 0.2 + 0.02 * n,
			{"tip": 0.02, "foot": 0.0, "boil": 0.2, "flow": 12.0})
	Wave.along(root, way, 0.07 + 0.035 * n, maxf(2.0, roundf(way.length() / 0.8)), 0.24 + 0.03 * n, 18.0)


## One hoop per attack in a row, and a bright one at the top.
func _step(root: Node3D, n: int, u, target) -> void:
	var way := Vector3.UP
	if AbilityFx._ok(u) and AbilityFx._ok(target):
		way = (target.global_position - u.global_position) * Vector3(1, 0, 1)
	var at := _chest(root)
	var rings := []
	for i in n:
		rings.append([0.34 + 0.1 * i, 0.03 * i])
	_across(at, way, rings, 0.3 + 0.03 * n)
	if n == 5:
		_sparks(at, Vector3.ZERO, 6, 0.3)


static func _chest(root: Node3D) -> Node3D:
	var at := Node3D.new()
	at.position.y = 1.05
	root.add_child(at)
	return at


# ---------------------------------------------------------------- pieces

## Hoops lying round a body: [height, radius, delay].
static func _hoops(root: Node3D, rings: Array, life: float, swell: Vector2, look := {}) -> void:
	var out := []
	for h: Array in rings:
		out.append([Transform3D(Basis.from_scale(Vector3(h[1], 1, h[1])), Vector3(0, h[0], 0)), h[2], 0.15])
	StrandFx.up(root, StrandFx.hoop(), GREEN, out, life, {"swell": swell, "taper": 0.0}.merged(look, true))


## Hoops standing across `way` that open: [radius, delay].
static func _across(root: Node3D, way: Vector3, rings: Array, life: float) -> void:
	var dir := way.normalized() if way.length() > 0.05 else Vector3.UP
	var turned := Basis(Quaternion(Vector3.UP, dir)) if dir.dot(Vector3.UP) > -0.99 else Basis.IDENTITY
	var out := []
	for h: Array in rings:
		out.append([Transform3D(turned * Basis.from_scale(Vector3.ONE * h[0]), Vector3.ZERO), h[1], 0.1])
	StrandFx.up(root, StrandFx.hoop(), GREEN, out, life, {"swell": Vector2(0.2, 1.0), "taper": 0.0})


## Short dashes of light flying off a hit.
static func _sparks(root: Node3D, at: Vector3, count: int, size: float) -> void:
	var rays := []
	for i in count:
		var a := i * 2.39996
		var way := Vector3(sin(a), 0.35 + 0.5 * RiseFx.odd(i), cos(a)).normalized()
		rays.append([at + way * 0.25 * size, way * size * (1.2 + RiseFx.odd(i * 5)), 0.09, 0.02 * RiseFx.odd(i * 3)])
	RayFx.light(root, GREEN, rays, 0.26, {"tip": 0.7, "taper": 0.6, "boil": 0.2})


## The green wave itself, as a ribbon bent by maser_wave.gdshader.
class Wave:
	## A flat band of wave along `way` under `root`: `high` meters to each side
	## and `turns` half waves long. `run` slides it along; 0 makes it stand still
	## and swing in place between fixed points.
	static func along(root: Node3D, way: Vector3, high: float, turns: float, life: float, run := 0.0) -> MeshInstance3D:
		var mi := MeshInstance3D.new()
		mi.name = "Wave"
		mi.mesh = _band()
		var mat := ShaderMaterial.new()
		mat.shader = WAVE
		mat.set_shader_parameter("body", SkinKit.toned(Color(GREEN[1])))
		mat.set_shader_parameter("heart", SkinKit.toned(Color(GREEN[2])))
		mat.set_shader_parameter("high", high)
		mat.set_shader_parameter("turns", turns)
		mat.set_shader_parameter("run", run)
		mat.set_shader_parameter("power", 1.0)
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = high + 1.0
		root.add_child(mi)
		lay(mi, way)
		if life > 0.0:
			var tw := mi.create_tween()
			tw.tween_property(mat, "shader_parameter/power", 0.0, life).from(1.0)
			tw.tween_callback(mi.queue_free)
		return mi

	## Lays a wave along `way` from its own place.
	static func lay(mi: MeshInstance3D, way: Vector3) -> void:
		var far := maxf(way.length(), 0.05)
		var dir := way / far if way.length() > 0.05 else Vector3.BACK
		var side := Vector3.UP.cross(dir)
		side = side.normalized() if side.length() > 0.01 else Vector3.RIGHT
		mi.basis = Basis(side, dir.cross(side), dir * far)

	static var _strip: ArrayMesh

	## Two crossed ribbons one unit long down +Z; the shader bends and widens them.
	static func _band() -> ArrayMesh:
		if _strip != null:
			return _strip
		const STEPS := 96
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for ribbon in 2:
			for i in STEPS + 1:
				for s in 2:
					st.set_uv(Vector2(float(i) / STEPS, s))
					st.set_uv2(Vector2(ribbon, 0))
					st.add_vertex(Vector3(0, 0, float(i) / STEPS))
			var b := ribbon * (STEPS + 1) * 2
			for i in STEPS:
				for k: int in [0, 1, 2, 2, 1, 3]:
					st.add_index(b + i * 2 + k)
		_strip = st.commit()
		return _strip


## Standing Wave's beam between `from` and `to` for up to `life` seconds.
## `held` (optional) returning false lets go early. `power` 0.6 is Harmonic
## Pair's second, weaker beam.
func hold(from, to, life: float, held := Callable(), power := 1.0) -> Lock:
	if not StrandFx.Cord._tied(from) or not StrandFx.Cord._tied(to):
		return null
	var l := _lock()
	l.from = from
	l.to = to
	l.life = life
	l.held = held
	l.power = power
	if not AbilityFx.spawn_into_world(l, from.global_position):
		return null
	return l


## A skin's kit can hang its own beam between them.
func _lock() -> Lock:
	return Lock.new()


## The wave that stands still: two ribbons swing against each other between
## knots that never move, and it thickens the longer it holds. Whole only
## while the viewer can see both ends.
class Lock extends Node3D:
	## Meters between two knots.
	const NODE := 1.15
	var from: Node3D
	var to: Node3D
	var life := 4.0
	var held := Callable()
	var power := 1.0
	var _t := 0.0
	var _gone := 0.0
	var _wave: MeshInstance3D
	var _core: RayFx.Rays
	var _knots: Array[MeshInstance3D] = []
	var _hum: AudioStreamPlayer3D

	func _ready() -> void:
		if power >= 1.0:
			_hum = Audio.play_at(Audio.champion_sound(from, "r_hum", "maser"), from.global_position)
		_wave = Wave.along(self, Vector3.BACK, 0.2, 4.0, 0.0)
		_core = RayFx.light(self, GREEN, [[Vector3.ZERO, Vector3(0, 1, 0), 0.22, 0.0]], 600.0, {"tip": 0.01, "foot": 0.0, "boil": 0.25, "flow": 3.0})
		for i in 9:
			var k := AbilityFx.sprite(Color(GREEN[2]), 0.34, "dot", Vector3.ZERO)
			_knots.append(k)
			add_child(k)
		_follow(0.0)

	func _process(delta: float) -> void:
		_t += delta
		if _gone <= 0.0 and (_t > life or not StrandFx.Cord._tied(from) or not StrandFx.Cord._tied(to) or (not held.is_null() and (not held.is_valid() or not held.call()))):
			_gone = 0.001
			if is_instance_valid(_hum):
				_hum.stop()
				_hum.queue_free()
		if _gone > 0.0:
			_gone += delta
			if _gone > 0.2 or not AbilityFx._ok(from) or not AbilityFx._ok(to):
				queue_free()
				return
		_follow(delta)
		if is_instance_valid(_hum):
			_hum.global_position = global_position
			_hum.stream_paused = not visible

	func _follow(_delta: float) -> void:
		visible = AbilityFx._ok(from) and AbilityFx._ok(to) and AbilityFx.viewer_sees(from) and AbilityFx.viewer_sees(to)
		if not visible:
			return
		var tip: Variant = GunShots.muzzle(from)
		var a: Vector3 = tip if tip != null else from.global_position + Vector3(0, 1.3, 0)
		var b := to.global_position + Vector3(0, 1.05, 0)
		var way := b - a
		var far := way.length()
		global_position = a
		# It reaches out in a tenth of a second and swells over the four.
		way *= clampf(_t / 0.1, 0.05, 1.0)
		var full := clampf(_t / maxf(life, 0.1), 0.0, 1.0)
		var show := (1.0 - _gone / 0.2 if _gone > 0.0 else 1.0) * lerpf(0.75, 1.2, full) * power
		var turns := maxf(1.0, roundf(far / NODE))
		Wave.lay(_wave, way)
		var m: ShaderMaterial = _wave.material_override
		m.set_shader_parameter("turns", turns)
		m.set_shader_parameter("high", lerpf(0.2, 0.42, full) * power)
		m.set_shader_parameter("power", show)
		var up := Basis(Quaternion(Vector3.UP, way.normalized())) if way.normalized().dot(Vector3.UP) > -0.99 else Basis.IDENTITY
		var wide := lerpf(1.0, 1.9, full) * power
		_core.basis = up * Basis.from_scale(Vector3(wide, maxf(way.length(), 0.05), wide))
		_core.power = show * 0.85
		for i in _knots.size():
			var k := _knots[i]
			k.visible = i > 0 and i < turns
			k.position = way * (float(i) / turns)
			k.scale = Vector3.ONE * (lerpf(0.7, 1.25, full) * power * (1.0 + 0.12 * sin(_t * 21.0 + i)))


## Hoops that close on the fork while Long Pulse is held.
class Gather extends Node3D:
	var charge: ChargeFx
	## Whose tones it draws in, frames after it was made.
	var skin: SkinKit
	var _next := 0.0

	func _process(delta: float) -> void:
		if not is_instance_valid(charge) or not charge.visible or charge.champ == null or not is_instance_valid(charge.champ):
			return
		_next -= delta
		if _next > 0.0:
			return
		var full: float = charge.fraction()
		_next = lerpf(0.2, 0.09, full)
		var u = charge.champ
		var tip: Variant = GunShots.muzzle(u)
		if tip == null:
			return
		var way: Vector3 = u.model.global_transform.basis.z if is_instance_valid(u.model) else Vector3.BACK
		var at := Node3D.new()
		add_child(at)
		at.global_position = tip
		var dir := way.normalized()
		var turned := Basis(Quaternion(Vector3.UP, dir)) if dir.dot(Vector3.UP) > -0.99 else Basis.IDENTITY
		SkinKit.painting = skin
		_close(at, turned, full)
		SkinKit.painting = null
		get_tree().create_timer(0.35, false).timeout.connect(at.queue_free)

	## One hoop that shuts round the prongs; `turned` lays it across them.
	func _close(at: Node3D, turned: Basis, full: float) -> void:
		StrandFx.up(at, StrandFx.hoop(), GREEN, [[Transform3D(turned * Basis.from_scale(Vector3.ONE * lerpf(0.5, 0.85, full)), Vector3.ZERO), 0.0, 0.1]],
				0.3, {"swell": Vector2(1.0, 0.12), "taper": 0.0, "strength": lerpf(0.6, 1.2, full)})
