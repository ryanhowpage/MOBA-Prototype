class_name MarkFx
extends Node3D
## Marks and stacks standing on a unit: real 3D things, one per stack, that
## say whose mark it is, how many there are, when the set is complete and when
## it is about to run out. Presentation only.
##
## To add one: a line in KINDS, a branch in rows() that reads it from the
## simulation, and pieces in _parts(). Nothing else, online included: the
## server sends each team the rows of the units it can see
## (DedicatedServer._mark_state) and a puppet keeps them as meta META, so a
## mark never gives away a unit in fog.
##
## StatusFx looks at every unit and gives one of these to a unit the first
## time it carries a mark. Marks stand in rings around the feet, outside the
## team ring and well below the health bar, each kind in its own ring, so two
## never cover each other. The near side is lower, so the body stays clear.

## kind -> {src: the Voyager it belongs to ("" for a shared one), ring: true
## if it stands in the rings around the feet, low, high, hot: paint and glow}.
const KINDS := {
	"bite": {"src": "sharkbite", "ring": true, "low": Color("8C9A98"), "high": Color("FFF8E6"), "hot": Color("FF2E96")},
	"night": {"src": "sable", "ring": true, "low": Color("2A2150"), "high": Color("6B55C8"), "hot": Color("B79CFF")},
	"flock": {"src": "corvid", "ring": false, "low": Color("0E1016"), "high": Color("3A3F52"), "hot": Color("FF4AA8")},
	"shred": {"src": "", "ring": true, "low": Color("3E434F"), "high": Color("9AA3B5"), "hot": Color("FFD02E")},
}
## Puppets: [rows, the match time they came in].
const META := "mark_rows"
## A mark with less than this left starts to stutter.
const WARN := 1.5
## The first ring's distance outside the unit's body, and between two rings.
const RING_IN := 0.42
const RING_STEP := 0.38
## Marks of someone else than the viewer are drawn this much smaller.
const OTHERS := 0.82

var unit: Node3D
var _sets := {}


## Solid pieces of a lasting status (StatusFx): `mesh` from MarkMesh at each of
## `at`, painted `low` to `high` and glowing `hot`, with fx_mark.gdshader's
## other settings in `set_to`.
static func pieces(mesh: String, at: Array, low: Color, high: Color, hot: Color, set_to := {}) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = MarkMesh.of(mesh)
	mm.instance_count = at.size()
	for i in at.size():
		mm.set_instance_transform(i, at[i])
		mm.set_instance_custom_data(i, Color(1.0, RiseFx.odd(i), 0, 0))
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("low", low)
	mat.set_shader_parameter("high", high)
	mat.set_shader_parameter("hot", hot)
	for p in set_to:
		mat.set_shader_parameter(p, set_to[p])
	var mi := MultiMeshInstance3D.new()
	mi.name = mesh
	mi.multimesh = mm
	mi.material_override = mat
	return mi


## The marks on `u` in the simulation: one [kind, count, full count, seconds
## left, who put it there] per mark.
static func rows(u) -> Array:
	var out := []
	if u.marks_time > 0.0 and u.has_meta(StackMarks.META):
		var all: Dictionary = u.get_meta(StackMarks.META)
		for id in all:
			var e: Dictionary = all[id]
			var left: float = e.until - Game.match_time
			if left <= 0.0 or int(e.n) <= 0 or not is_instance_valid(e.src):
				continue
			var kind := "bite" if FxCatalog.champion_id(e.src) == "sharkbite" else "night"
			out.append([kind, int(e.n), _full(e.src, 3), left, e.src])
	if u.flock_stacks > 0:
		out.append(["flock", u.flock_stacks, _full(u.flock_by, 3), u.flock_time, u.flock_by])
	if u.shred_time > 0.0 and u.shred_stacks > 0:
		out.append(["shred", u.shred_stacks, u.shred_max, u.shred_time, null])
	return out


## The marks to draw on `u`: the simulation's, or on a puppet the server's
## last word with the time since taken off.
static func shown(u) -> Array:
	if u == null or not is_instance_valid(u) or not u.alive:
		return []
	if not u.puppet:
		return rows(u)
	if not u.has_meta(META):
		return []
	var got: Array = u.get_meta(META)
	var gone: float = Game.match_time - got[1]
	return got[0].map(func(r: Array) -> Array: return [r[0], r[1], r[2], r[3] - gone, r[4]]) \
		.filter(func(r: Array) -> bool: return r[3] > 0.0)


## The full count of `src`'s stacking passive.
static func _full(src, fallback: int) -> int:
	if src != null and is_instance_valid(src) and src.get("data") != null and src.data.passive != null:
		return maxi(src.data.passive.count, 1)
	return fallback


static func for_unit(u: Node3D) -> MarkFx:
	var m := MarkFx.new()
	m.name = "MarkFx"
	m.unit = u
	return m


## Shows `list` (from shown()). StatusFx calls this whenever it samples the unit.
func show_marks(list: Array) -> void:
	var want := {}
	var slot := 0
	for r in list:
		# Two of the same Voyager's marks on one unit: the viewer's own wins,
		# then the fuller one.
		var kind: String = r[0]
		if want.has(kind) and not _beats(r, want[kind]):
			continue
		want[kind] = r
	for kind in KINDS:
		if not want.has(kind):
			if _sets.has(kind):
				_sets[kind].aim(0, 1, 0.0)
			continue
		var r: Array = want[kind]
		if not _sets.has(kind) or _sets[kind].full != int(r[2]):
			if _sets.has(kind):
				_sets[kind].queue_free()
			_sets[kind] = MarkSet.new()
			_sets[kind].name = kind
			_sets[kind].build(kind, int(r[2]), unit.radius)
			add_child(_sets[kind])
		var s: MarkSet = _sets[kind]
		if KINDS[kind].ring:
			s.ring_to(unit.radius + RING_IN + RING_STEP * slot)
			slot += 1
		s.mine = KINDS[kind].src == "" or r[4] == Game.player or not is_instance_valid(Game.player)
		s.aim(int(r[1]), int(r[2]), r[3])


static func _beats(a: Array, b: Array) -> bool:
	if (a[4] == Game.player) != (b[4] == Game.player):
		return a[4] == Game.player
	return a[1] > b[1]


## One kind of mark on one unit: its pieces, as many out as there are stacks.
class MarkSet extends Node3D:
	var kind := ""
	var full := 3
	var count := 0
	var left := 0.0
	var mine := true
	## Layers of pieces, each [MultiMesh, material, the stack each piece shows].
	var _layers := []
	var _out := PackedFloat32Array()
	var _speed := PackedFloat32Array()
	var _radius := 1.0
	var _ready_now := 0.0
	var _glow: CPUParticles3D
	var _settled := false
	var _spin := 0.0
	var _size := 1.0

	func build(k: String, max_count: int, body: float) -> void:
		kind = k
		full = max_count
		_out.resize(full)
		_speed.resize(full)
		_size = clampf(body / 0.55, 0.7, 2.2)
		match kind:
			"bite":
				# A shark's jaws around the feet: a third of the ring per mark.
				var teeth := []
				var gums := []
				for i in full:
					var mid := TAU * i / full
					gums.append([Transform3D(Basis(Vector3.UP, mid), Vector3.ZERO), i])
					for j in 5:
						var a := mid + TAU / full * (j - 2) * 0.185
						var big: float = [0.62, 0.86, 1.05, 0.86, 0.62][j]
						teeth.append([_stand(a, 1.0, Vector3(0.30 * sqrt(big), 0.74 * big, 0.5), -0.22), i])
				_layer("gum", gums, {"glow": 0.9, "low": Color("3A0A24"), "high": Color("E0287F")})
				_layer("tooth", teeth, {"bite": 0.55, "glow": 0.7, "rim": 0.04})
				_motes("dot", 10)
			"night":
				# Black-violet crescents circling, points in.
				var blades := []
				for i in full:
					var a := TAU * i / full
					var b := Basis(Vector3.UP, a + PI * 0.5) * Basis.from_scale(Vector3(0.75, 0.95, 0.9) * _size)
					blades.append([Transform3D(b, Vector3(sin(a), 0.12, cos(a))), i])
				_layer("crescent", blades, {"glow": 1.7, "bob": 0.06})
				_motes("star", 8)
			"flock":
				# Her drones, circling the shoulders with their eyes on you.
				var birds := []
				for i in full:
					var a := TAU * i / full
					birds.append([Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.35) * Basis.from_scale(Vector3.ONE * 0.60 * _size),
						Vector3(sin(a), 0, cos(a))), i])
				_layer("drone", birds, {"glow": 1.3, "flap": 0.30, "bob": 0.06, "rim": 0.05})
			"shred":
				# Armor plates knocked loose, light showing through the cracks.
				var plates := []
				for i in full:
					# They keep their split face to the camera, wherever they hang.
					var a := TAU * (i + 0.5) / full
					var size := (Vector3(0.60, 0.70, 0.9) if full < 6 else Vector3(0.44, 0.58, 0.8)) * _size
					plates.append([Transform3D(Basis(Vector3.UP, 0.45 * sin(a)) * Basis(Vector3.RIGHT, -0.35) * Basis.from_scale(size),
						Vector3(sin(a), 0.08, cos(a))), i])
				_layer("cracked", plates, {"glow": 2.2, "bob": 0.03, "rim": 0.05})

	## A piece standing `turn` round the ring, tipped `lean` outward. The ones
	## nearest the camera are lower and straighter.
	func _stand(turn: float, r: float, size: Vector3, lean: float) -> Transform3D:
		var near := clampf(cos(turn) * 1.4, 0.0, 1.0)
		var s := size * _size
		s.y *= 1.0 - 0.28 * near
		return Transform3D(Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, lean * (1.0 - 0.6 * near)) * Basis.from_scale(s), Vector3(sin(turn), 0, cos(turn)) * r)

	func _layer(mesh: String, pieces: Array, set_to: Dictionary) -> void:
		var at := pieces.map(func(p: Array) -> Transform3D: return p[0])
		var paint: Dictionary = KINDS[kind].duplicate()
		paint.merge(set_to, true)
		var mi := MarkFx.pieces(mesh, at, paint.low, paint.high, paint.hot, set_to)
		mi.custom_aabb = AABB(Vector3(-3, -1, -3), Vector3(6, 4, 6))
		add_child(mi)
		_layers.append([mi.multimesh, mi.material_override, pieces])
		_place(_layers.back())

	func _place(layer: Array) -> void:
		var mm: MultiMesh = layer[0]
		for i in layer[2].size():
			var t: Transform3D = layer[2][i][0]
			if mm.mesh == MarkMesh.of("gum"):
				t.basis = t.basis.scaled(Vector3(_radius, 1.4 * _size, _radius))
			else:
				t.origin = Vector3(t.origin.x * _radius, t.origin.y, t.origin.z * _radius)
			mm.set_instance_transform(i, t)
			mm.set_instance_custom_data(i, Color(_out[layer[2][i][1]], RiseFx.odd(i), 0, 0))

	func _motes(tex: String, amount: int) -> void:
		_glow = AbilityFx.particles(self, {"tex": tex, "col": KINDS[kind].hot, "ring": [0.9, 1.0], "pos": Vector3(0, 0.15, 0),
			"amount": amount, "life": 0.7, "speed": 0.9, "dir": Vector3.UP, "spread": 12.0, "size": 0.16})
		_glow.emitting = false

	func ring_to(r: float) -> void:
		if is_equal_approx(r, _radius):
			return
		_radius = r
		for l in _layers:
			_place(l)
		if _glow != null:
			_glow.emission_ring_radius = r
			_glow.emission_ring_inner_radius = r * 0.9

	func aim(n: int, _max: int, seconds: float) -> void:
		if n != count:
			_settled = false
		count = n
		left = seconds

	func _process(delta: float) -> void:
		var was := _ready_now
		_ready_now = move_toward(_ready_now, 1.0 if count >= full and full > 1 else 0.0, delta * 5.0)
		if not _settled:
			_step(delta)
		visible = _settled == false or count > 0
		if not visible:
			return
		var warn := clampf((WARN - left) * 6.0, 0.0, 1.0) if count > 0 else 0.0
		for l in _layers:
			l[1].set_shader_parameter("ready", _ready_now)
			l[1].set_shader_parameter("warn", warn)
		if _glow != null and (was > 0.5) != (_ready_now > 0.5):
			_glow.emitting = _ready_now > 0.5
		var size := 1.0 if mine else OTHERS
		scale = Vector3(1, size, 1)
		match kind:
			"night":
				_spin += delta * lerpf(1.1, 5.0, _ready_now)
				rotation.y = _spin
			"flock":
				_spin += delta * lerpf(1.8, 3.6, _ready_now)
				rotation.y = _spin
				position.y = 0.62 * _size

	## Snaps new pieces out with a little overshoot and pulls spent ones in.
	func _step(delta: float) -> void:
		_settled = true
		var steps := clampi(ceili(delta * 90.0), 1, 12)
		var dt := minf(delta / steps, 0.02)
		for i in full:
			var want := 1.0 if i < count else 0.0
			for k in steps:
				_speed[i] += ((want - _out[i]) * 420.0 - _speed[i] * 24.0) * dt
				_out[i] = maxf(_out[i] + _speed[i] * dt, 0.0)
			if absf(want - _out[i]) > 0.004 or absf(_speed[i]) > 0.05:
				_settled = false
			else:
				_out[i] = want
				_speed[i] = 0.0
		for l in _layers:
			for i in l[2].size():
				l[0].set_instance_custom_data(i, Color(_out[l[2][i][1]], RiseFx.odd(i), 0, 0))


const SHADER := preload("res://visuals/shaders/fx_mark.gdshader")
