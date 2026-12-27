extends FxKit
## Matriarch's effects: Vael's violet dust with small stars in it, torn deck
## under her feet, and the herd of thirteen that runs behind her.

const DUST := [Color("3A2470"), Color("A98CEB")]
const EARTH := [Color("4B4560"), Color("B9B0CC")]
const NIGHT := [Color("2A1660"), Color("7E57E0"), Color("EBC8FF")]
const SOUND := [Color("35187A"), Color("9A6BF2"), Color("F6DCFF")]
const DECK := Color("565064")
const GOLD := [Color("7A4A1E"), Color("E3A95A"), Color("FFF0CC")]
const LANE := preload("res://visuals/fx_kits/matriarch_lane.gdshader")
const HERD := preload("res://visuals/fx_kits/matriarch_herd.gdshader")
## The thirteen: [across the lane (-1 to 1), meters behind the first, size].
const RUNNERS := [[0.0, 0.0, 1.0], [-0.55, 0.7, 0.9], [0.5, 0.9, 0.95], [-0.95, 1.7, 0.8], [0.95, 1.9, 0.82],
	[-0.2, 1.9, 0.85], [0.28, 2.8, 0.9], [-0.7, 3.0, 0.95], [0.75, 3.3, 0.78], [-0.05, 4.0, 0.95],
	[-0.5, 4.7, 0.75], [0.5, 4.9, 0.85], [0.05, 5.8, 0.7]]
## How big they are next to elephant(), and how far apart those meters are.
const BIG := 0.82
const APART := 1.0

static var _elephant: ArrayMesh

## The light in her effects: [the glow, the body, the heart], for blows, for
## sound and round her rider. A skin with effects of its own sets these.
var night: Array = NIGHT
var sound: Array = SOUND
var gold: Array = GOLD


func _init() -> void:
	shader = preload("res://visuals/fx_kits/matriarch.gdshader")
	grounds = ["chase", "hind_kick", "trumpet", "ride", "stampede"]
	motes = false


## The dust she runs in.
func _dust(root: Node3D, puffs: Array, life := 0.8, thick := 0.55) -> void:
	PuffFx.burst(root, DUST[0], DUST[1], puffs, life, thick, {"dense": 0.25, "rise": 0.5, "glow": 0.3})


## What her feet kick loose.
func _earth(root: Node3D, puffs: Array, life := 0.7, thick := 0.5) -> void:
	PuffFx.burst(root, EARTH[0], EARTH[1], puffs, life, thick, {"dense": 0.3, "rise": 0.3})


## Stars shaken loose, hanging in the dust.
func _stars(root: Node3D, count: int, at: Vector3, ring: float, speed := 1.2, life := 0.9) -> void:
	AbilityFx.particles(root, {"tex": "star", "col": Color("F3D9FF"), "add": true, "amount": count, "life": life, "speed": speed,
		"size": 0.13, "pos": at, "ring": [0.0, ring], "gravity": Vector3(0, 0.5, 0), "damping": 1.4, "spin": true, "once": true})


## Torn deck standing up at `pieces` ([Transform3D, delay]), one unit tall.
func _slabs(root: Node3D, pieces: Array, life: float) -> void:
	RiseFx.up(root, RiseFx.slab(), DECK, night[1], pieces, life, 0.5, 0.8)


## A few of them thrown the way `way` points.
func _chips(root: Node3D, count: int, at: Vector3, way: Vector3) -> void:
	TossFx.fling(root, TossFx.shard(), DECK.lightened(0.1), night[1], count, at, {"aim": way + Vector3(0, 0.4, 0), "out": 6.0, "up": 3.0, "size": 0.28, "life": 0.7, "heat": 0.3, "delay": 0.1})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"chase":
			# The chase is on: ears back, dust off both.
			_dust(root, PuffFx.ring(7, 0.55 * sc, 0.5 * sc, 1.2, 1.2), 0.7, 0.5)
			_stars(root, 10, Vector3(0, 1.7, 0), 0.7)
		"hind_kick":
			# Her front feet dig in as the weight comes forward.
			_slabs(root, RiseFx.ring(5, 0.75 * sc, Vector3(0.4, 0.3, 0.35) * sc, 0.8), 0.45)
			_earth(root, PuffFx.ring(5, 0.6 * sc, 0.5 * sc, 1.0, 0.4), 0.5, 0.4)
		"ride":
			# The first shove tears the deck up behind her.
			_slabs(root, RiseFx.ring(6, 0.8 * sc, Vector3(0.5, 0.38, 0.42) * sc, 0.75), 0.5)
			_dust(root, PuffFx.ring(8, 0.6 * sc, 0.8 * sc, 1.8, 0.7), 0.7, 0.6)
		"trumpet":
			_earth(root, PuffFx.ring(6, 0.5 * sc, 0.6 * sc, 0.8, 0.4), 0.5, 0.4)
		"stampede":
			_slabs(root, RiseFx.ring(7, 0.95 * sc, Vector3(0.6, 0.42, 0.5) * sc, 0.7, 0.24), 0.5)
			_earth(root, PuffFx.ring(9, 0.7 * sc, 0.8 * sc, 2.2, 0.5, 0.24), 0.7)
			WaveFx.roll(root, sound, [[1.3, 0.8, 0.3], [1.9, 0.6, 0.38], [2.5, 0.45, 0.46]], 0.45, {"waves": 9.0, "veil": 0.5})


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	if rec.ground == "ride":
		dash(u, rec)
	if rec.ground == "trumpet":
		# The warning on the deck while she rears up.
		var r := float(ev.get("r", 3.0)) if float(ev.get("r", 0.0)) > 0.0 else 3.0
		if u is Champion and u.abilities.has("W"):
			r = u.abilities["W"].radius
		var m := AbilityFx.ground_decal(root, Vector3(0, 0.05, 0), rec, r, Game.team_color(u.team), rec.ground)
		m.set_shader_parameter("edge_color", AbilityFx.STUN_EDGE)
		m.set_shader_parameter("rim_style", 1)
		m.set_shader_parameter("team_color", Game.team_color(u.team))
		m.set_shader_parameter("hostile", 1.0 if AbilityFx.is_hostile(u.team) else 0.0)
		var tw := root.create_tween()
		tw.tween_method(func(v: float) -> void: m.set_shader_parameter("progress", v), 0.0, 1.0, 0.5)
		tw.tween_method(func(v: float) -> void: m.set_shader_parameter("fade", v), 1.0, 0.0, 0.3)


func moment(what: String, ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> void:
	match what:
		"kick":
			var here := root.global_position
			var way := Vector3(float(ev.get("px", here.x)) - here.x, 0, float(ev.get("pz", here.z + 1.0)) - here.z).normalized()
			_kick(root, way, float(ev.get("r", 3.0)), u.team if AbilityFx._ok(u) else 0)
		"call":
			_call(root, float(ev.get("r", 3.0)))
		"lift":
			_seat(target if target != null else null)
		"ram":
			var ram: Color = sound[1].lightened(0.35) if rec.has("skin") else Color("C79BFF")
			_dust(root, PuffFx.ring(5, 0.25, 0.5, 1.8, 1.2), 0.5, 0.5)
			StrandFx.up(root, StrandFx.sign_of("tusk", [Vector2(-0.5, 0.35), Vector2(-0.2, -0.25), Vector2(0.25, -0.3), Vector2(0.55, 0.3)], false), StrandFx.tint(ram),
				[[StrandFx.facing(Vector3(0, 1.1, 0.3), 1.0), 0.0, 0.34]], 0.3, {"draw_time": 0.08})
			AbilityFx.flash(root, Vector3(0, 1.0, 0), ram, 1.0, 0.2)


## Both back feet land at once: a crescent of night, torn deck and the
## cracks they leave, inside the real 80 degrees.
func _kick(root: Node3D, way: Vector3, reach: float, team: int) -> void:
	var turn := atan2(way.x, way.z)
	var wide := deg_to_rad(80.0)
	SlashFx.cut(root, night, wide, [[SlashFx.at(0.75, reach, turn), 0.1, 1], [SlashFx.at(1.15, reach * 0.8, turn, 0.12), 0.13, -1]], 0.42, {"swell": Vector2(0.35, 1.0), "sweep": 0.05, "body": 0.9})
	var puffs := []
	var cracks := []
	var slabs := []
	for i in 13:
		var a := turn + wide * (i / 12.0 - 0.5)
		var d := Vector3(sin(a), 0, cos(a))
		puffs.append([d * 0.9 + Vector3(0, 0.35, 0), d * (6.5 + 2.0 * RiseFx.odd(i)) + Vector3(0, 0.8, 0), 0.75, 0.1])
		if i % 3 == 0:
			cracks.append([Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(1, reach * (0.75 + 0.2 * RiseFx.odd(i + 4)), 1)), d * 0.5 + Vector3(0, 0.07, 0)), 0.1, 0.17])
		if i % 2 == 1:
			slabs.append([Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.7) * Basis.from_scale(Vector3(0.55, 0.5, 0.45) * (0.7 + 0.5 * RiseFx.odd(i))), d * reach * (0.45 + 0.35 * RiseFx.odd(i + 2))), 0.12 + 0.02 * i])
	_dust(root, puffs, 0.6, 0.6)
	StrandFx.up(root, StrandFx.line(), StrandFx.tint(night[1]), cracks, 0.7, {"wriggle": 0.14, "wriggle_size": 3.0, "draw_time": 0.08})
	_slabs(root, slabs, 0.55)
	_chips(root, 9, way * 0.9 + Vector3(0, 0.4, 0), way)
	_stars(root, 14, way * 1.4 + Vector3(0, 0.8, 0), 0.9, 2.4)
	# The sides of the cone, in the team's color, so its reach is plain.
	var c := Game.team_color(team)
	var edges := []
	for s in [-0.5, 0.5]:
		var a: float = turn + wide * s
		edges.append([Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(1, reach, 1)), Vector3(0, 0.06, 0)), 0.06, 0.12])
	StrandFx.up(root, StrandFx.line(), StrandFx.tint(c), edges, 0.5)
	StrandFx.up(root, StrandFx.arc(wide), StrandFx.tint(c), [[Transform3D(Basis(Vector3.UP, turn) * Basis.from_scale(Vector3(reach, 1, reach)), Vector3(0, 0.06, 0)), 0.06, 0.12]], 0.5)


## The stamp and the call: the deck jumps, a dark ring races out, and sound
## stands up behind it.
func _call(root: Node3D, r: float) -> void:
	WaveFx.roll(root, sound, [[r, 1.25, 0.0], [r * 0.97, 0.95, 0.09], [r * 0.94, 0.7, 0.18]], 0.55, {"swell": Vector2(0.12, 1.0), "waves": 13.0, "depth": 0.55, "veil": 0.9})
	_dust(root, PuffFx.ring(16, 0.7, 0.95, r * 2.7, 0.5), 0.75, 0.75)
	_earth(root, PuffFx.disc(8, 0.9, 0.8, 0.8), 0.7, 0.45)
	_slabs(root, RiseFx.ring(9, 1.05, Vector3(0.65, 0.5, 0.5), 0.75) + RiseFx.ring(11, r * 0.62, Vector3(0.42, 0.34, 0.36), 0.9, 0.07), 0.6)
	StrandFx.up(root, StrandFx.hoop(), StrandFx.tint(night[1]), [[Transform3D(Basis.from_scale(Vector3(r, 1, r)), Vector3(0, 0.1, 0)), 0.0, 0.5]], 0.45, {"swell": Vector2(0.1, 1.0)})
	AbilityFx.flash(root, Vector3(0, 1.9, 0), sound[1], 1.6, 0.25)
	_stars(root, 22, Vector3(0, 0.7, 0), r * 0.7, 2.0, 1.1)


## The rider's outline: hoops of light that ride along with them.
func _seat(ally) -> void:
	var on := AbilityFx.attach_root(ally, 0.75)
	if on == null:
		return
	GearFx.tie(on)
	StrandFx.up(on, StrandFx.helix(1.6, 0.9), StrandFx.tint(gold[1]), [[Transform3D(Basis.from_scale(Vector3(0.6, 1.7, 0.6)), Vector3(0, 1.1, 0)), 0.0, 0.2], [Transform3D(Basis(Vector3.UP, PI) * Basis.from_scale(Vector3(0.6, 1.7, 0.6)), Vector3(0, 1.1, 0)), 0.04, 0.2]], 0.7, {"climb": 0.4, "spin": 5.0, "draw_time": 0.16})
	StrandFx.up(on, StrandFx.hoop(), StrandFx.tint(gold[1]), [[Transform3D(Basis.from_scale(Vector3(0.75, 1, 0.75)), Vector3(0, 1.35, 0)), 0.0, 0.26]], 0.7, {"swell": Vector2(1.5, 1.0)})


func dash(u, _rec: Dictionary) -> bool:
	# A wall of dust thrown to both sides, and round prints in the deck.
	var paint := SkinKit.painting
	GearFx.wake(u, 0.55, func(root: Node3D, way: Vector3, n: int) -> void:
		SkinKit.painting = paint
		var side := Vector3.UP.cross(way)
		var out := 1.0 if n % 2 == 0 else -1.0
		_dust(root, [[side * 0.5 + Vector3(0, 0.3, 0), side * 2.4 - way * 0.6 + Vector3(0, 0.9, 0), 1.15, 0.0], [-side * 0.5 + Vector3(0, 0.3, 0), -side * 2.4 - way * 0.6 + Vector3(0, 0.9, 0), 1.15, 0.02],
			[Vector3(0, 0.7, 0), -way * 0.8 + Vector3(0, 1.1, 0), 1.0, 0.03], [side * 0.2 + Vector3(0, 1.3, 0), way * 0.8 + Vector3(0, 0.6, 0), 0.6, 0.05]], 0.75, 0.62)
		_earth(root, [[side * out * 0.35 + Vector3(0, 0.15, 0), side * out * 1.6 + Vector3(0, 0.5, 0), 0.7, 0.0]], 0.7, 0.5)
		# Deck plates tip up where each foot came down.
		_slabs(root, [[Transform3D(Basis(Vector3.UP, atan2(way.x, way.z) + out * 0.8) * Basis(Vector3.RIGHT, 0.6) * Basis.from_scale(Vector3(0.45, 0.42, 0.4) * (0.8 + 0.4 * RiseFx.odd(n))), side * out * 0.55), 0.02]], 0.55)
		StrandFx.up(root, StrandFx.hoop(), StrandFx.tint(night[1]), [[Transform3D(Basis.from_scale(Vector3(0.3, 1, 0.3)), side * out * 0.36 + Vector3(0, 0.07, 0)), 0.0, 0.14]], 0.8)
		if n % 2 == 0:
			_stars(root, 3, Vector3(0, 1.2, 0), 0.6, 0.8)
		SkinKit.painting = null)
	return true


## Dust streaming off her ears for as long as Run Them Down lasts.
func idle(root: Node3D, rec: Dictionary, champ) -> void:
	var wake := EarDust.new()
	wake.champ = champ
	wake.fx = self
	wake.rec = rec
	wake.paint = SkinKit.painting
	root.add_child(wake)


## One puff of that, every 0.13 s: `root` is at her feet, `ahead` and `side`
## are her front and her left.
func ear_dust(root: Node3D, ahead: Vector3, side: Vector3, _rec: Dictionary) -> void:
	var puffs := []
	for s in [-1.0, 1.0]:
		puffs.append([side * s * 0.75 + ahead * 0.55 + Vector3(0, 1.7, 0), -ahead * 1.8 + side * s * 0.4, 0.42, 0.0])
		puffs.append([side * s * 0.3 - ahead * 0.5 + Vector3(0, 0.15, 0), -ahead * 1.2 + Vector3(0, 0.6, 0), 0.4, 0.0])
	_dust(root, puffs, 0.75, 0.4)
	_stars(root, 3, ahead * 0.4 + Vector3(0, 1.7, 0), 0.8, 0.5, 0.8)


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	_dust(root, PuffFx.ring(5, 0.2, 0.45 * sc, 1.6, 0.8), 0.45, 0.5)
	if rec.ground in ["trumpet", "stampede"]:
		_stars(root, 8, Vector3(0, 0.3, 0), 0.4, 1.8, 0.6)


## Stampede (MatriarchKit.Herd): the lane, then the thirteen. The picture
## belongs to the zone and goes with it. A skin with effects of its own fills in
## the four functions below it.
func herd(zone, rec: Dictionary) -> Node3D:
	var h := Herd.new()
	h.zone = zone
	h.fx = self
	h.rec = rec
	h.paint = SkinKit.painting
	zone.add_child(h)
	return h


## Who runs: one mesh, or several that take turns, about as big as elephant().
func herd_bodies(_rec: Dictionary) -> Array:
	return [elephant()]


## What they are drawn with. It is told their `age` every frame.
func herd_paint(_rec: Dictionary) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = HERD
	if SkinKit.painting != null:
		for look: Array in [["deep", Color(0.1, 0.05, 0.27)], ["body", Color(0.33, 0.2, 0.7)], ["rim", Color(0.95, 0.72, 1.0)]]:
			mat.set_shader_parameter(look[0], SkinKit.toned(look[1]))
	return mat


## How runner `i` moves on the spot at `t` seconds, for bodies whose legs don't.
func herd_step(_i: int, _t: float, _rec: Dictionary) -> Transform3D:
	return Transform3D.IDENTITY


## What boils up under them every 0.6 m: the lane is `w` wide and this is the
## `n`th time.
func herd_dust(root: Node3D, ahead: Vector3, side: Vector3, w: float, n: int, _rec: Dictionary) -> void:
	var puffs := []
	for i in 5:
		var x := (i - 2 + RiseFx.odd(n * 5 + i) - 0.5) * w * 0.2
		puffs.append([side * x + Vector3(0, 0.25, 0), ahead * 2.2 + Vector3(0, 0.9, 0) + side * x * 0.5, 1.0, 0.06 * i])
	_dust(root, puffs, 0.7, 0.36)
	if n % 2 == 0:
		_stars(root, 5, Vector3(0, 0.9, 0), w * 0.4, 1.2, 1.0)


class EarDust extends Node3D:
	var champ
	var fx
	var rec: Dictionary
	var paint: SkinKit
	var _every := 0.0

	func _process(delta: float) -> void:
		if not is_instance_valid(champ) or champ.kit == null or not champ.alive or not champ.kit.get("chasing") or not AbilityFx.viewer_sees(champ):
			return
		_every -= delta
		if _every > 0.0:
			return
		_every = 0.13
		var ahead: Vector3 = champ.global_basis.z
		var side: Vector3 = champ.global_basis.x
		var root := AbilityFx.spawn_root(Vector3(champ.global_position.x, 0, champ.global_position.z), 1.2)
		if root == null:
			return
		SkinKit.painting = paint
		if rec.has("skin"):
			rec["skin_form"] = SkinKit.form_shown("matriarch", champ)
		fx.ear_dust(root, ahead, side, rec)
		SkinKit.painting = null


class Herd extends Node3D:
	var zone
	var fx
	var rec: Dictionary
	var paint: SkinKit
	var _lane: ShaderMaterial
	var _mat: ShaderMaterial
	var _many := []
	var _next := 0
	var _t := 0.0

	func _ready() -> void:
		rotation.y = atan2(zone.dir.x, zone.dir.z)
		var w := float(zone.info.get("w", 5.0))
		var l: float = zone.radius * 2.0
		_lane = ShaderMaterial.new()
		_lane.shader = LANE
		_lane.set_shader_parameter("color", rec.color if rec.has("skin") else NIGHT[1])
		_lane.set_shader_parameter("edge_color", AbilityFx.STUN_EDGE)
		_lane.set_shader_parameter("team_color", Game.team_color(zone.team))
		_lane.set_shader_parameter("hostile", 1.0 if AbilityFx.is_hostile(zone.team) else 0.0)
		_lane.set_shader_parameter("size", Vector2(w, l))
		var quad := PlaneMesh.new()
		quad.size = Vector2(w, l)
		AbilityFx._mesh(self, quad, _lane, Vector3(0, 0.05, 0), Vector3.ZERO)
		_mat = fx.herd_paint(rec)
		var bodies: Array = fx.herd_bodies(rec)
		for k in bodies.size():
			var many := MultiMesh.new()
			many.transform_format = MultiMesh.TRANSFORM_3D
			many.use_custom_data = true
			many.mesh = bodies[k]
			many.instance_count = ceili(float(RUNNERS.size() - k) / bodies.size())
			for j in many.instance_count:
				var i := j * bodies.size() + k
				many.set_instance_custom_data(j, Color(RiseFx.odd(i * 3 + 1), RiseFx.odd(i * 5 + 2), 0, 0))
			var all := MultiMeshInstance3D.new()
			all.multimesh = many
			all.material_override = _mat
			all.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			all.custom_aabb = AABB(Vector3(-w, -1, -l), Vector3(w * 2, 5, l * 2))
			add_child(all)
			_many.append(all.multimesh)
		_place()

	func _place() -> void:
		var w := float(zone.info.get("w", 5.0))
		var half: float = zone.radius
		var f: float = zone.front()
		for i in RUNNERS.size():
			var row: Array = RUNNERS[i]
			var z: float = f - row[1] * APART
			# They come up out of the deck's dust at the start and sink into it at the end.
			var up := clampf((z + 2.5) / 1.6, 0.0, 1.0) * clampf((2.0 * half + 0.6 - z) / 1.6, 0.0, 1.0)
			var s: float = row[2] * BIG * maxf(up, 0.001)
			var at := Transform3D(Basis.from_scale(Vector3(s, s, s)), Vector3(row[0] * (w * 0.5 - 0.55), -0.5 * (1.0 - up), z - half))
			_many[i % _many.size()].set_instance_transform(i / _many.size(), at * fx.herd_step(i, _t, rec))

	func _process(delta: float) -> void:
		_t += delta
		var f: float = zone.front()
		var l: float = zone.radius * 2.0
		_mat.set_shader_parameter("age", _t)
		_lane.set_shader_parameter("front", f / l)
		_lane.set_shader_parameter("shown", clampf(_t / 0.12, 0.0, 1.0) * clampf(zone.left / 0.25, 0.0, 1.0))
		_place()
		# Dust boils up under them every half meter.
		while f > -2.0 and _next * 0.6 - 1.5 < f and _next * 0.6 - 1.5 < l:
			_kick_up(_next * 0.6 - 1.5 - zone.radius, float(zone.info.get("w", 5.0)))
			_next += 1

	func _kick_up(z: float, w: float) -> void:
		var root := AbilityFx.spawn_root(to_global(Vector3(0, 0, z)), 1.6)
		if root == null:
			return
		SkinKit.painting = paint
		fx.herd_dust(root, global_basis.z, global_basis.x, w, _next, rec)
		SkinKit.painting = null


# ------------------------------------------------------------ the elephant

## An elephant running toward +Z, about 1.7 m at the shoulder. See
## matriarch_herd.gdshader for what its colors mean.
static func elephant() -> ArrayMesh:
	if _elephant != null:
		return _elephant
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_tube(st, [[Vector3(0, 1.05, -0.95), 0.1], [Vector3(0, 1.1, -0.8), 0.42], [Vector3(0, 1.15, -0.4), 0.56], [Vector3(0, 1.17, 0.05), 0.58], [Vector3(0, 1.25, 0.45), 0.48], [Vector3(0, 1.4, 0.75), 0.33]], 10, Color(0, 0, 0))
	_tube(st, [[Vector3(0, 1.45, 0.55), 0.12], [Vector3(0, 1.55, 0.72), 0.36], [Vector3(0, 1.55, 0.98), 0.38], [Vector3(0, 1.42, 1.2), 0.25], [Vector3(0, 1.22, 1.33), 0.17], [Vector3(0, 0.95, 1.42), 0.14], [Vector3(0, 0.7, 1.52), 0.11], [Vector3(0, 0.55, 1.7), 0.09], [Vector3(0, 0.58, 1.86), 0.02]], 9, Color(0, 0, 0))
	_tube(st, [[Vector3(0, 1.3, -0.92), 0.05], [Vector3(0, 1.25, -1.2), 0.04], [Vector3(0, 1.05, -1.4), 0.06], [Vector3(0, 0.95, -1.5), 0.0]], 5, Color(0, 0, 0))
	for s in [-1.0, 1.0]:
		var pace := [[0.5, 0.2 if s > 0 else 0.45], [-0.62, 0.7 if s > 0 else 0.95]]
		for leg in pace:
			_tube(st, [[Vector3(s * 0.3, 1.05, leg[0]), 0.23], [Vector3(s * 0.31, 0.6, leg[0]), 0.18], [Vector3(s * 0.31, 0.2, leg[0]), 0.16], [Vector3(s * 0.31, 0.0, leg[0] + 0.03), 0.19], [Vector3(s * 0.31, -0.01, leg[0] + 0.03), 0.0]], 8, Color(leg[1], 0, 0))
		_tube(st, [[Vector3(s * 0.2, 1.3, 1.2), 0.07], [Vector3(s * 0.3, 1.1, 1.45), 0.06], [Vector3(s * 0.28, 1.08, 1.72), 0.04], [Vector3(s * 0.2, 1.2, 1.92), 0.0]], 6, Color(0, 0, 0.55))
		_star(st, Vector3(s * 0.33, 1.6, 1.08), 0.13, s)
		_ear(st, s)
	st.index()
	_elephant = st.commit()
	return _elephant


## A round tube through `rows` of [center, radius].
static func _tube(st: SurfaceTool, rows: Array, sides: int, paint: Color) -> void:
	var rings := []
	for i in rows.size():
		var fore: Vector3 = (rows[mini(i + 1, rows.size() - 1)][0] - rows[maxi(i - 1, 0)][0]).normalized()
		var x := Vector3.RIGHT
		var y := fore.cross(x).normalized()
		var ring := []
		for k in sides:
			var a := TAU * k / sides
			var n := x * cos(a) + y * sin(a)
			ring.append([rows[i][0] + n * rows[i][1], n])
		rings.append(ring)
	for i in rings.size() - 1:
		for k in sides:
			var a: Array = rings[i][k]
			var b: Array = rings[i][(k + 1) % sides]
			var c: Array = rings[i + 1][(k + 1) % sides]
			var d: Array = rings[i + 1][k]
			for v in [a, c, b, a, d, c]:
				st.set_color(paint)
				st.set_normal(v[1])
				st.add_vertex(v[0])


## A four-pointed star for an eye, facing out to the side `s`.
static func _star(st: SurfaceTool, at: Vector3, r: float, s: float) -> void:
	for i in 8:
		var a := TAU * i / 8.0
		var b := TAU * (i + 1) / 8.0
		var ra := r if i % 2 == 0 else r * 0.35
		var rb := r if i % 2 == 1 else r * 0.35
		var out := Vector3(s * 0.02, 0, 0)
		var pts := [at + out, at + out + Vector3(0, sin(a) * ra, cos(a) * ra), at + out + Vector3(0, sin(b) * rb, cos(b) * rb)]
		if s > 0:
			pts.reverse()
		for p in pts:
			st.set_color(Color(0, 0, 1))
			st.set_normal(Vector3(s, 0, 0))
			st.add_vertex(p)


## One wide ear held out and streaming back, seen from both sides. The first
## half is the ear itself, the second its torn edge.
static func _ear(st: SurfaceTool, s: float) -> void:
	var root := Vector3(s * 0.26, 1.72, 0.8)
	var rows := [[], []]
	for i in 13:
		var a := lerpf(1.75, -1.45, i / 12.0)
		var reach := 0.62 + 0.12 * sin(i / 12.0 * PI) + (0.05 if i % 2 == 0 else -0.03)
		for k in 2:
			var r := reach * (0.62 if k == 0 else 1.0)
			rows[k].append(root + Vector3(s * (cos(a) * r * 0.62 + 0.04), sin(a) * r * 0.95 - 0.08, -0.16 - 0.55 * r * (0.5 + 0.5 * cos(a))))
	for i in 12:
		for tri in [[[root, 0.05], [rows[0][i], 0.6], [rows[0][i + 1], 0.6]], [[rows[0][i], 0.6], [rows[1][i], 1.0], [rows[1][i + 1], 1.0]], [[rows[0][i], 0.6], [rows[1][i + 1], 1.0], [rows[0][i + 1], 0.6]]]:
			for back in [false, true]:
				var pts: Array = tri.duplicate()
				if back:
					pts.reverse()
				for v in pts:
					st.set_color(Color(0, v[1], 0))
					st.set_normal(Vector3(s * 0.45, 0.25, 0.85).normalized() * (1.0 if back == (s > 0) else -1.0))
					st.add_vertex(v[0])
