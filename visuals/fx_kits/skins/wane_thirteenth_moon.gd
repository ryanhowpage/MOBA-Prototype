extends "res://visuals/fx_kits/wane.gd"
## Thirteenth Moon: the moon's phases fill and empty round everything she
## casts, over silver dust. Every width, range and time is Wane's own.

const Midnight := preload("res://visuals/fx_kits/skins/midnight.gd")
const Night := preload("res://visuals/fx_kits/skins/night.gd")
## Halo, body and heart of moonlight; behind a tear, its glow, its lip.
const SILVERY := ["3E5AA8", "BCD0FF", "FBFCFF"]
const SEA := ["070C24", "6E8EE0", "EEF3FF"]
const TIDE := [Color("141C40"), Color("8FA6DC")]
const FINE := "DCE8FF"


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/wane_thirteenth_moon.gdshader")


static func _form(rec: Dictionary) -> int:
	return rec.get("skin_form", 1)


func _dust(root: Node3D, count: int, at: Vector3, r: float, up: float, life := 1.3) -> void:
	Night.motes(root, FINE, count, at, r, up, 0.075, life)


## The ring of phases, standing up behind `at`, turning a little as it opens.
func _phases(root: Node3D, at: Vector3, r: float, life: float, turn := 1.2) -> void:
	PropFx.play(root, Midnight.phase_ring(0.2), 1, life, at.length() + r * 1.4, func(_i: int, t: float) -> Transform3D:
		var k := smoothstep(0.0, 0.2, t) * smoothstep(life, life - 0.22, t)
		return Transform3D(Midnight.UP * Basis(Vector3.BACK, turn * t) * Basis.from_scale(Vector3.ONE * maxf(r * k, 0.001)), at), {"glow": 1.2}).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Moons lying round a circle on the deck, each one phase further on.
func _tide(root: Node3D, r: float, y: float, size: float, life: float, turn := 0.5, delay := 0.0) -> void:
	for i in Midnight.PHASES:
		PropFx.play(root, Midnight.phase(i), 1, life + delay, r + 1.0, func(_n: int, t: float) -> Transform3D:
			t -= delay
			var k := PropFx.pop(t - 0.03 * i, life - 0.03 * i, 0.16, 0.2)
			var a := TAU * i / Midnight.PHASES + turn * t
			return Transform3D(Midnight.UP * Basis.from_scale(Vector3.ONE * size * k), Vector3(sin(a) * r, y, cos(a) * r)) if k > 0.0 else PropFx.GONE, {"glow": 1.2}).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _stars(root: Node3D, count: int, at: Vector3, size: float, out: float, up: float, _deck := 0.05) -> void:
	Night.motes(root, FINE, count * 2, at, out * 0.28, up * 0.16, size * 0.42, 1.3)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	var f := _form(rec)
	match rec.ground:
		"shade_pool":
			Midnight.wax(root, Vector3(0, 2.5, -0.3) * sc, 0.26 * sc, 0.7, 4, 8)
			PuffFx.burst(root, TIDE[0], TIDE[1], PuffFx.ring(7, 0.4 * sc, 0.8 * sc, 1.8, 0.3), 0.8, 0.4)
			_dust(root, 8 + 4 * f, Vector3(0, 0.9, 0) * sc, 0.8 * sc, 0.6)
		"starfall":
			_gate(root, sc, f)
		"eleventh_hour":
			_dark_moon(root, sc, f)
		_:
			Midnight.wax(root, Vector3(0, 2.5, -0.3) * sc, 0.24 * sc, 0.5, 0, 4)
			_dust(root, 6 + 4 * f, Vector3(0, 1.1, 0) * sc, 0.6 * sc, 0.5)
	if f >= 2 and rec.ground != "eleventh_hour":
		_phases(root, Vector3(0, 1.3, -0.45) * sc, (0.95 if f == 2 else 1.15) * sc, 0.7)
	if f >= 3:
		StrandFx.up(root, StrandFx.hoop(), SILVERY, [[Transform3D(Basis.from_scale(Vector3(1.3, 1, 1.3) * sc), Vector3(0, 0.15, 0)), 0.0, 0.12]], 0.6, {"swell": Vector2(0.2, 1.0), "taper": 0.0, "wisp": 0.6})


## She steps through a full moon that empties behind her.
func _gate(root: Node3D, sc: float, f: int) -> void:
	Midnight.wax(root, Vector3(0, 1.25, -0.45) * sc, 0.85 * sc, 0.65, 4, 8)
	StrandFx.up(root, StrandFx.helix(1.5, 0.55), SILVERY, [[Transform3D(Basis.from_scale(Vector3(0.85, 2.3, 0.85) * sc), Vector3.ZERO), 0.0, 0.1]], 0.65, {"spin": 4.0, "draw_time": 0.3})
	_dust(root, 10 + 5 * f, Vector3(0, 1.1, 0) * sc, 0.9 * sc, 0.8)


## Nightfall: the thirteenth moon comes up behind her, runs through every phase
## and leaves only its rim. The dark rolls out from under it.
func _dark_moon(root: Node3D, sc: float, f: int) -> void:
	var at := Vector3(0, 3.0 * sc, -0.8)
	Midnight.wax(root, at, (0.55 + 0.07 * f) * sc, 1.1, 4, 8)
	StrandFx.up(root, StrandFx.hoop(), SILVERY, [[Transform3D(Midnight.UP * Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3.ONE * (0.62 + 0.08 * f) * sc), at), 0.3, 0.13]], 1.2, {"taper": 0.0})
	_phases(root, at, (1.0 + 0.12 * f) * sc, 1.4, 1.6)
	PuffFx.burst(root, TIDE[0], TIDE[1], PuffFx.ring(20, 0.9 * sc, 2.3 * sc, 8.0, 0.35, 0.05), 1.4, 0.4)
	RiftFx.open(root, SEA, RiftFx.ring(10, 1.25 * sc, 0.45 * sc, 1.7 * sc, 0.3, 0.08), 1.05, TONGUE)
	var hoops := []
	for i in f + 1:
		hoops.append([Transform3D(Basis.from_scale(Vector3(4.2, 1, 4.2) * sc * (1.0 - 0.12 * i)), Vector3(0, 0.3, 0)), 0.12 * i, 0.18])
	StrandFx.up(root, StrandFx.hoop(), SILVERY, hoops, 0.9, {"swell": Vector2(0.2, 1.0), "taper": 0.0, "wisp": 0.6})
	_dust(root, 18 + 10 * f, Vector3(0, 1.8, 0) * sc, 2.4 * sc, 0.8, 1.7)


func acted(ev: Dictionary, u, _root: Node3D, rec: Dictionary) -> void:
	if rec.ground != "starfall":
		return
	var to := AbilityFx.blink_dest(ev, u.global_position)
	if not Game.viewer_sees_landing(u.team, to):
		return
	var out := AbilityFx.spawn_root(to, 1.2)
	if out != null:
		_gate(out, AbilityFx._scale(u), _form(rec))


## Where she stood the moon fills up over the delay, and lets go of the sky
## when it is full.
func warn(area, tel: Node3D, rec: Dictionary) -> void:
	var wait := maxf(area.delay, 0.1)
	var r: float = area.radius
	var fall := Node3D.new()
	tel.add_child(fall)
	fall.position = Vector3(1.2, 6.0, -2.4)
	var big: float = clampf(r * 0.34, 0.5, 0.95)
	Midnight.wax(fall, Vector3.ZERO, big, wait + 0.4, 0, 4)
	RayFx.light(fall, SILVERY, [[Vector3.ZERO, fall.position.normalized() * 3.6, big * 1.2, 0.0]], 60.0, {"flow": -7.0, "tip": 0.85, "taper": 0.8, "foot": 0.03}).power = 0.6
	fall.create_tween().tween_property(fall, "position", Vector3(0, 0.5, 0), wait).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	if _form(rec) >= 2:
		_tide(tel, r * 0.74, 0.2, 0.17, wait + 0.1, 0.8)


func land(area, root: Node3D, rec: Dictionary, _mat: ShaderMaterial) -> void:
	var r: float = area.radius
	var f := _form(rec)
	RayFx.light(root, SILVERY, [RayFx.column(Vector3(0, 0, -0.1), r * 0.7, r * 2.8)], 0.5, {"flow": 6.0, "tip": 0.85, "taper": 0.4, "floor": r * 0.7}).power = 0.8
	Midnight.throw(root, shard(), 8 + 2 * f, Vector3(0, 0.5, 0), 3.2, 4.2, 0.42, 0.95, {"glow": 1.4})
	RiftFx.open(root, SEA, RiftFx.ring(9, r * 0.62, r * 0.2, r * 0.8, 0.55, 0.03), 0.75, TONGUE)
	StrandFx.up(root, StrandFx.hoop(), SILVERY, [[Transform3D(Basis.from_scale(Vector3(r, 1, r) * 0.9), Vector3(0, 0.3, 0)), 0.0, 0.2], [Transform3D(Basis.from_scale(Vector3(r, 1, r) * 0.65), Vector3(0, 0.7, 0)), 0.06, 0.13]], 0.5, {"swell": Vector2(0.25, 1.0), "taper": 0.0})
	PuffFx.burst(root, TIDE[0], TIDE[1], PuffFx.ring(9, r * 0.4, r * 0.55, 2.4, 0.8, 0.04), 0.9, 0.4)
	_dust(root, 14 + 8 * f, Vector3(0, 0.6, 0), r * 0.85, 1.0, 1.5)


## A piece of the moon, like broken porcelain.
static func shard() -> ArrayMesh:
	return PropFx.made("thirteenth_moon_shard", func(st: SurfaceTool) -> void:
		PropFx.sheet(st, PackedVector2Array([Vector2(-0.5, -0.2), Vector2(-0.1, -0.42), Vector2(0.45, -0.25), Vector2(0.38, 0.22), Vector2(-0.05, 0.45), Vector2(-0.38, 0.2)]), 0.2, PropFx.paint("E6EEFF", 0.6), Vector3.ZERO, PropFx.paint("8496C4", 0.2)))


## Shade Pool: night water with the moon in it (the ground pattern), and the
## phases drifting round its rim like lamps on a tide.
func fill(field, zone: Node3D, rec: Dictionary) -> void:
	var r: float = field.ability.radius
	var from: float = field.ability.delay
	var last := maxf(field.ability.duration, 0.3)
	var f := _form(rec)
	_tide(zone, r * 0.80, 0.28, 0.13 + 0.03 * f, last, 0.35, from)
	RiftFx.open(zone, SEA, RiftFx.ring(5 + 2 * f, r * 0.84, 0.24, 0.85, 0.25, from), last, TONGUE)
	var fog := []
	for i in maxi(int(last / 1.0), 1):
		for p: Array in PuffFx.disc(6, r * 0.78, r * 0.5, 0.5, from + i * 1.0):
			fog.append(p)
	PuffFx.burst(zone, TIDE[0], TIDE[1], fog, minf(last, 1.7), 0.28, {"rise": 0.12, "grow": 1.5})
	MomentKit.later(zone, from, func() -> void: _dust(zone, clampi(int(last * 5.0 * f), 10, 60), Vector3(0, 0.15, 0), r * 0.85, 1.0, last))


## A new moon with a bright rim. The light it drags thins out behind it.
func head(node: Node3D, rec: Dictionary, w: float) -> void:
	var f := _form(rec)
	RayFx.light(node, SILVERY, [[Vector3(0, 0, 0.1), Vector3(0, 0, -3.4), w * 1.3, 0.0]], 60.0, {"flow": 7.0, "tip": 0.8, "taper": 0.75, "foot": 0.05})
	PropFx.play(node, Midnight.phase(7), 1, 60.0, 2.0, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Midnight.UP * Basis(Vector3.BACK, t * 3.0) * Basis.from_scale(Vector3.ONE * w * 0.55), Vector3.ZERO), {"glow": 1.2}).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(AbilityFx.sprite(Color(SILVERY[1], 0.35), w * 2.2, "dot", Vector3.ZERO))
	if f >= 2:
		# Two small moons go round it.
		PropFx.play(node, Midnight.phase(4), f - 1, 60.0, 2.0, func(i: int, t: float) -> Transform3D:
			var a := t * 9.0 + TAU * i / 2.0
			return Transform3D(Midnight.UP * Basis.from_scale(Vector3.ONE * w * 0.16), Vector3(cos(a), sin(a), 0) * w * 0.85), {"glow": 1.2}).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	TrackFx.shot(node, 1.1, func(root: Node3D, _way: Vector3, _n: int) -> void: _dust(root, 3 + 2 * f, Vector3.ZERO, 0.4, -0.35, 1.0), 1.1)


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	if rec.ground == "shade_pool":
		return
	StrokeFx.sweep(root, SILVERY, 2.5, 0.34, [[StrokeFx.across(Vector3(0, 0, 0.15), 1.1 * sc, 0.7), 0.0]], 0.38, {"cover": 0.7})
	Midnight.throw(root, shard(), 3 + _form(rec), Vector3.ZERO, 2.4, 2.4, 0.22 * sc, 0.6, {"glow": 1.4})
	_dust(root, 8 + 4 * _form(rec), Vector3.ZERO, 0.9 * sc, 0.3)


## Dark Adaptation: the thirteenth moon turns its silver face to whoever did
## not see her.
func struck(_ev: Dictionary, _u, target, root: Node3D, rec: Dictionary) -> bool:
	var sc := AbilityFx._scale(target)
	var at := Vector3(0, 2.8 * sc, -0.5)
	Midnight.wax(root, at, 0.55 * sc, 1.0, 7, 4)
	Midnight.eyes(root, [[at + Vector3(-0.19, 0.12, 0.12) * sc, 0.24 * sc], [at + Vector3(0.19, 0.12, 0.12) * sc, 0.24 * sc]], 0.95, "3E5AA8")
	RayFx.light(root, SILVERY, [[Vector3(0, 0.1, -0.2), at - Vector3(0, 0.45, -0.2), 1.0 * sc, 0.12]], 0.75, {"flow": 3.0, "taper": 0.75, "tip": 0.2, "foot": 0.25, "boil": 0.3}).power = 0.45
	if _form(rec) >= 2:
		_phases(root, at, 0.95 * sc, 1.0)
	return true


func bolt(node: Node3D, rec: Dictionary, _u) -> void:
	RayFx.light(node, SILVERY, [[Vector3(0, 0, 0.05), Vector3(0, 0, -1.25), 0.34, 0.0]], HandShots.FLIGHT, {"flow": 8.0, "tip": 0.8, "taper": 0.8, "foot": 0.05})
	PropFx.play(node, Midnight.phase([6, 5, 4][_form(rec) - 1]), 1, HandShots.FLIGHT, 1.0, func(_i: int, _t: float) -> Transform3D:
		return Transform3D(Midnight.UP * Basis.from_scale(Vector3.ONE * 0.17), Vector3.ZERO), {"glow": 1.2}).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(AbilityFx.sprite(Color(SILVERY[1], 0.35), 0.6, "dot", Vector3.ZERO))
	AbilityFx.particles(node, {"tex": "dot", "col": Color(1.2, 1.35, 1.8), "sphere": 0.12, "amount": 7, "life": 0.5, "speed": 0.25, "spread": 180.0, "size": 0.07, "world": true})


func loose(f: Node3D, _rec: Dictionary, _u) -> void:
	HandShots.hoop(f, SILVERY, 0.32, 0.26)
	PuffFx.burst(f, TIDE[0], TIDE[1], HandShots.puffs(4, 0.24, 0.8, 1.2), 0.35, 0.4)


func landed(root: Node3D, rec: Dictionary, _u) -> void:
	Midnight.throw(root, shard(), 2 + _form(rec), Vector3.ZERO, 1.8, 1.8, 0.14, 0.45, {"glow": 1.4})
	_dust(root, 5 + 2 * _form(rec), Vector3.ZERO, 0.5, 0.2, 0.7)
	HandShots.burst(root, SILVERY, 6, 0.45, 0.11, 0.24, -0.6)


## The thin line she left goes out, and the dust settles.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	# From the last thin edge of the model's moon.
	StrandFx.up(root, StrandFx.arc(2.6), SILVERY, [[Transform3D(Midnight.UP * Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3.ONE * 0.55 * sc), Vector3(0, 2.2, -0.5) * sc), 0.0, 0.08]], 0.8, {"climb": 1.6, "taper": 1.0})
	_dust(root, 16 + 8 * _form(rec), Vector3(0, 2.2, -0.5) * sc, 0.6 * sc, -1.0, 1.6)
	return true


## No moon tonight: as hers goes out, one over her empties phase by phase, and
## only its dust comes down. In the last form her own moon stays and shuts its
## eyes, so there is no second one.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	if _form(rec) < 3:
		Midnight.wax(root, Vector3(0, 2.4, -0.4) * sc, (0.36 + 0.06 * _form(rec)) * sc, 1.1, 4, 8, 0.45)
	MomentKit.later(root, 1.55, func() -> void:
		PuffFx.burst(root, TIDE[0], TIDE[1], PuffFx.ring(9, 0.6 * sc, 0.8 * sc, 0.9, 0.2), 1.2, 0.4)
		_dust(root, 18 + 6 * _form(rec), Vector3(0, 2.0 * sc, 0), 0.9 * sc, -1.0, 1.5))
	return true
