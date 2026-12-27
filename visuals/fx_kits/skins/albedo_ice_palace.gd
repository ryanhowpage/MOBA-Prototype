extends "res://visuals/fx_kits/albedo.gd"
## Ice Palace (Albedo): his mirrors are snowflakes and walls of clean ice. A
## flurry blinds, three great flakes guard him, towers rise where he runs and
## the dome is the palace itself. Presentation only.

const Ice := preload("res://visuals/fx_kits/skins/ice.gd")


## Palace towers standing up out of the deck: `rows` are [Transform3D, delay].
static func _towers(root: Node3D, rows: Array, life: float, reach: float) -> void:
	PropFx.play(root, Ice.tower(), rows.size(), life + 0.4, reach, func(i: int, t: float) -> Transform3D:
		var at: Transform3D = rows[i][0]
		var on := PropFx.pop(t - float(rows[i][1]), life, 0.16, 0.25)
		return Transform3D(at.basis * Basis.from_scale(Vector3(minf(on, 1.0), on, minf(on, 1.0))), at.origin) if on > 0.0 else PropFx.GONE, {"glow": 0.8, "rough": 0.15})


static func _ring(count: int, r: float, tall: float, lean := 0.0, delay := 0.0, step := 0.0) -> Array:
	var out := []
	for i in count:
		var a := TAU * (i + 0.5) / count
		var way := Vector3(sin(a), 0, cos(a))
		var high := tall * (1.0 if i % 2 == 0 else 0.8) * (0.55 if way.z > 0.5 else 1.0)
		out.append([Transform3D(Basis(way.cross(Vector3.UP), lean) * Basis.from_scale(Vector3(tall * 0.9, high, tall * 0.9)), way * r), delay + step * i])
	return out


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	SkinKit.painting = null
	match rec.ground:
		"flash_bulb":
			Ice.shields(root, 1, 0.55 * sc, 1.65 * sc, 1.3 * sc, 0.4, 0.0)
			Ice.puffs(root, PuffFx.ring(6, 0.4 * sc, 0.6 * sc, 1.5, 0.8), 0.5, 0.4)
		"mirror_plate":
			Ice.mark(root, 1.3 * sc, 0.8)
			Ice.puffs(root, PuffFx.ring(7, 0.6 * sc, 0.6 * sc, 1.4, 0.4), 0.6, 0.4)
		"step_in":
			# The place he left still stands for a moment.
			_towers(root, _ring(3, 0.42 * sc, 1.5 * sc, -0.12, 0.0, 0.02), 0.55, 3.0)
			Ice.shatter(root, Vector3(0, 0.9 * sc, 0), 8, 2.2, 2.4, 0.26 * sc, 0.6)
		"white_out":
			_towers(root, _ring(8, 1.0 * sc, 1.9 * sc, 0.1, 0.0, 0.02), 0.8, 3.5)
			RayFx.light(root, Ice.LINE, [RayFx.column(Vector3.ZERO, 1.3 * sc, 7.0)], 0.6, {"boil": 0.3})
			Ice.burst(root, Vector3(0, 1.2, 0) * sc, 18, 3.5, 3.0, 0.3 * sc, 1.0)
		_:
			Ice.shields(root, 3, 0.62 * sc, 1.15 * sc, 0.62 * sc, 0.45, 5.0)


## Three great snowflakes turn round him until they catch a shot or run out.
func acted(ev: Dictionary, u, _root: Node3D, rec: Dictionary) -> void:
	SkinKit.painting = null
	if rec.ground != "mirror_plate" or not AbilityFx._ok(u):
		return
	var a = AbilityFx._ability_of(u, "W")
	var life: float = maxf(float(ev.get("dur", 0.0)), a.duration if a != null else 2.0)
	var on := AbilityFx.attach_root(u, life + 1.0)
	if on == null:
		return
	for old in u.get_children():
		if old.has_meta("mirror_plates"):
			old.queue_free()
	on.set_meta("mirror_plates", true)
	var guard := Guard.new()
	guard.who = u
	guard.life = life
	guard.big = AbilityFx._scale(u)
	on.add_child(guard)


func struck(_ev: Dictionary, u, target, root: Node3D, _rec: Dictionary) -> bool:
	SkinKit.painting = null
	if not AbilityFx.viewer_sees(u):
		return false
	var to := Vector3(0, 1.0 * AbilityFx._scale(target), 0)
	var from: Vector3 = u.global_position - root.global_position + Vector3(0, 1.1, 0)
	RayFx.light(root, Ice.LINE, [[from, to - from, 0.2, 0.0]], 0.28, {"boil": 0.2, "tip": 0.05})
	Ice.burst(root, to, 7, 2.6, 1.6, 0.26, 0.6, from.direction_to(to) * 3.0)
	return true


## Flash: a white squall full of snowflakes fills the cone, and frost stands
## along the floor under it.
func cone(cone, root: Node3D, _rec: Dictionary) -> bool:
	SkinKit.painting = null
	var far: float = cone.length
	var half := deg_to_rad(float(cone.angle) * 0.5)
	var from := Vector3(0, 1.5, 0.2)
	var rays := []
	for i in 7:
		var a := lerpf(-half, half, (i + 0.5) / 7.0)
		var end := Vector3(sin(a), 0, cos(a)) * far * (0.92 if i % 2 == 0 else 0.78) + Vector3(0, 0.3, 0)
		rays.append([from, end - from, 0.4 + 0.2 * RiseFx.odd(i + 4), 0.012 * absf(i - 3)])
	RayFx.light(root, Ice.LINE, rays, 0.36, {"boil": 0.5, "tip": 0.6, "taper": -0.6})
	var haze := []
	var frost := []
	for i in 16:
		var a := lerpf(-half, half, fmod(i * 0.618, 1.0)) * 0.9
		var r := far * sqrt((i + 1.5) / 18.0) * 0.9
		var way := Vector3(sin(a), 0.2, cos(a))
		haze.append([Vector3(way.x * r, 0.4, way.z * r), way * 2.0, 0.7 + r * 0.12, 0.02 + 0.02 * r])
		if i > 3:
			frost.append([Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.7) * Basis.from_scale(Vector3(0.24, 0.4 + 0.25 * RiseFx.odd(i), 0.24)), Vector3(way.x, 0, way.z) * r), 0.03 + 0.025 * r])
	Ice.puffs(root, haze, 0.6, 0.32, {"glow": 0.5})
	Ice.grow(root, frost, 0.7)
	# The flakes ride the wind to the cone's edge.
	var n := 26
	PropFx.play(root, Ice.flake(1), n, 0.75, far + 1.0, func(i: int, t: float) -> Transform3D:
		var a := lerpf(-half, half, fmod(i * 0.382 + 0.1, 1.0)) * 0.92
		var u := 1.0 - pow(1.0 - clampf(t / 0.55, 0.0, 1.0), 2.0)
		var r := lerpf(0.4, far * (0.45 + 0.5 * RiseFx.odd(i * 3)), u)
		var turn := Basis(Vector3(0.3, 1, 0.2).normalized(), i + t * 9.0)
		return Transform3D(turn * Basis.from_scale(Vector3.ONE * (0.2 + 0.22 * RiseFx.odd(i * 7)) * PropFx.pop(t, 0.75, 0.08, 0.25)), Vector3(sin(a) * r, lerpf(1.5, 0.35 + 1.1 * RiseFx.odd(i), u), cos(a) * r)), {"glow": 1.0})
	return true


## Step In reaching the ally: the palace folds up round them.
func help(root: Node3D, _rec: Dictionary, sc: float, _u, _src) -> bool:
	SkinKit.painting = null
	_towers(root, _ring(7, 0.98 * sc, 1.75 * sc, 0.1, 0.03, 0.03), 0.95, 3.5)
	Ice.mark(root, 1.35 * sc, 1.0)
	Ice.burst(root, Vector3(0, 0.4, 0), 10, 2.0, 2.4, 0.22 * sc, 0.8, Vector3.ZERO, 0.15)
	return true


## A colonnade springs up along the way he ran.
func dash(u, _rec: Dictionary) -> bool:
	PathFx.dash(u, 0.95, func(root: Node3D, way: Vector3, n: int) -> void:
		SkinKit.painting = null
		var side := way.normalized().cross(Vector3.UP) * (0.5 if n % 2 == 0 else -0.5)
		_towers(root, [[Transform3D(Basis.from_scale(Vector3(1.0, 1.25, 1.0)), side), 0.0]], 0.5, 2.5)
		Ice.grow(root, [[Transform3D(Basis(Vector3.UP, n) * Basis.from_scale(Vector3(0.24, 0.4, 0.24)), -side), 0.02]], 0.5)
		Ice.puffs(root, [[Vector3(0, 0.2, 0), -way * 0.6, 0.6, 0.0]], 0.5, 0.35), 0.9)
	return true


## White Out: the palace. Towers on its wall, clear tiles between them, and
## snow falling inside like in a globe.
func dress(thing, root: Node3D, rec: Dictionary) -> bool:
	if rec.ground != "white_out" or not thing is VisionDome:
		return false
	SkinKit.painting = null
	super(thing, root, rec)
	SkinKit.painting = null
	var r: float = thing.radius
	var life: float = thing.duration
	var rows := []
	for i in 12:
		var a := TAU * (i + 0.5) / 12.0
		var way := Vector3(sin(a), 0, cos(a))
		var high := (1.9 if i % 2 == 0 else 1.45) * (0.5 if way.z > 0.4 else 1.0)
		rows.append([Transform3D(Basis.from_scale(Vector3(1.5, high, 1.5)), way * r * 0.97), 0.02 * i])
	_towers(root, rows, life, r + 3.0)
	Ice.mark(root, r * 0.62, life, 0.1, 0.12)
	for k in maxi(1, roundi(life / 1.6)):
		Ice.fall(root, r * 0.85, 2.9, 22, 2.2, 0.17, 1.5 * k)
	return true


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	SkinKit.painting = null
	if rec.ground in ["flash_bulb", "white_out"]:
		Ice.burst(root, Vector3.ZERO, 8, 2.6, 1.8, 0.26 * sc, 0.6)


# --------------------------------------------------------- leaving and dying

## The globe has gone up: the snow that was in it comes down where he stood.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	Ice.mark(root, 1.1 * sc, 1.3)
	Ice.fall(root, 1.1 * sc, 2.6 * sc, 18, 1.4, 0.16)
	Ice.puffs(root, PuffFx.ring(9, 0.8 * sc, 0.6 * sc, 0.8, 0.3), 0.9, 0.4)
	return true


## The plates he fell in split once more, and go.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	RayFx.light(root, Ice.LINE, [[Vector3(-0.12, 0.2, 0.25) * sc, Vector3(0.24, 1.7, 0) * sc, 0.12, 0.0]], 0.35, {"tip": 0.3})
	Ice.shatter(root, Vector3(0, 1.0, 0) * sc, 9, 1.8, 1.4, 0.2 * sc, 0.8, 0.3)
	MomentKit.later(root, VoyagerMoments.BODY_GONE - 0.08, func() -> void:
		SkinKit.painting = null
		Ice.shatter(root, Vector3(0, 0.3, 0) * sc, 14, 2.0, 2.2, 0.24 * sc, 0.8)
		Ice.burst(root, Vector3(0, 0.4, 0) * sc, 14, 1.8, 2.2, 0.2 * sc, 1.1)
		Ice.puffs(root, PuffFx.ring(8, 0.4 * sc, 0.6 * sc, 1.0, 0.4), 0.8, 0.45))
	return true


## Mirror Plate's snowflakes. They break when a shot is thrown back (his
## reflect ends early) and melt when the time is up.
class Guard extends Node3D:
	var who
	var life := 2.0
	var big := 1.0
	var _t := 0.0
	var _held := false
	var _flakes: PropFx.Props

	func _ready() -> void:
		_flakes = Ice.shields(self, 3, 1.05 * big, 1.0 * big, 1.35 * big, life, 2.6)
		PaneFx.pool(self, Color(Ice.LINE[1]), 1.4 * big, 0.6, 0.3)

	func _process(delta: float) -> void:
		_t += delta
		if _flakes == null:
			return
		var on: bool = is_instance_valid(who) and float(who.get("reflect_time") if who.get("reflect_time") != null else 0.0) > 0.0
		_held = _held or on
		if _t >= life - 0.15:
			return
		if not is_instance_valid(who) or who.get("alive") == false:
			_flakes.queue_free()
			_flakes = null
		elif _held and not on:
			for i in 3:
				var a := TAU * i / 3.0 + 2.6 * _t
				Ice.shatter(self, Vector3(sin(a) * 1.05, 1.0, cos(a) * 1.05) * big, 6, 2.4, 2.0, 0.26 * big, 0.6)
			_flakes.queue_free()
			_flakes = null
