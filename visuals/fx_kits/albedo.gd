extends FxKit
## Albedo's effects: polished mirrors that catch the light and throw it back.

const SILVER := ["93B8C6", "DDF2FA", "FFFFFF"]
const WARM := Color("FFF8D0")
const HAZE_LOW := Color("9FB4BC")
const HAZE := Color("F4FBFF")


func _init() -> void:
	shader = preload("res://visuals/fx_kits/albedo.gdshader")
	grounds = ["glint", "flash_bulb", "mirror_plate", "step_in", "white_out"]


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"flash_bulb":
			# Light flares out of his visor.
			var rays := []
			for i in 6:
				var a := TAU * i / 6.0 + 0.3
				rays.append([Vector3(0, 1.65 * sc, 0.1), Vector3(cos(a), sin(a), 0.25) * 0.95 * sc, 0.32 * sc, 0.0])
			RayFx.light(root, SILVER, rays, 0.3, {"tip": 0.8, "taper": 0.7, "boil": 0.2})
			root.add_child(AbilityFx.sprite(WARM, 1.0 * sc, "star", Vector3(0, 1.65 * sc, 0.2)))
			_fade(root.get_child(-1), 0.28)
		"mirror_plate":
			_mirrors(root, PaneFx.ring(6, 0.8 * sc, Vector2(0.5, 0.8) * sc, -0.2, 0.0, 0.02), 0.45, {"gather": 0.5}, PaneFx.sail())
		"step_in":
			# The place he left still shows him for a moment.
			_mirrors(root, PaneFx.ring(3, 0.4 * sc, Vector2(0.9, 1.9) * sc, 0.0, 0.0, 0.04, 0.4), 0.6, {"leave": 0.6})
			_shatter(root, Vector3(0, 0.9 * sc, 0), 8, 0.34 * sc, 0.3)
		"white_out":
			_mirrors(root, PaneFx.ring(8, 1.0 * sc, Vector2(0.62, 1.7) * sc, -0.12, 0.0, 0.015), 0.6, {"gather": 0.6}, PaneFx.sail())
			RayFx.light(root, SILVER, [RayFx.column(Vector3.ZERO, 1.7 * sc, 8.0)], 0.6, {"boil": 0.3})
		_:
			# One face of the armor flashes.
			var at := []
			for i in 3:
				var a := TAU * i / 3.0
				at.append([Transform3D(PaneFx.facing(Vector3(sin(a), 0.1, cos(a))) * Basis.from_scale(Vector3(0.6, 0.6, 1) * sc), Vector3(sin(a) * 0.6, 1.15, cos(a) * 0.6) * sc), 0.0])
			_mirrors(root, at, 0.4, {"unfold": 1.0}, PaneFx.disc())


## The mirror plates orbit him until they catch a shot or run out.
func acted(ev: Dictionary, u, _root: Node3D, rec: Dictionary) -> void:
	if rec.ground != "mirror_plate" or not AbilityFx._ok(u):
		return
	var a = AbilityFx._ability_of(u, "W")
	var life: float = maxf(float(ev.get("dur", 0.0)), a.duration if a != null else 2.0)
	var on := AbilityFx.attach_root(u, life + 1.0)
	if on == null:
		return
	# A second cast swaps the plates for new ones.
	for old in u.get_children():
		if old.has_meta("mirror_plates"):
			old.queue_free()
	on.set_meta("mirror_plates", true)
	var plates := Plates.new()
	plates.who = u
	plates.life = life
	plates.kit = self
	plates.big = AbilityFx._scale(u)
	on.add_child(plates)


## Damage thrown back: the light runs from his armor to whoever dealt it.
func struck(_ev: Dictionary, u, target, root: Node3D, _rec: Dictionary) -> bool:
	if not AbilityFx.viewer_sees(u):
		return false
	var to := Vector3(0, 1.0 * AbilityFx._scale(target), 0)
	var from: Vector3 = u.global_position - root.global_position + Vector3(0, 1.1, 0)
	RayFx.light(root, SILVER, [[from, to - from, 0.24, 0.0]], 0.28, {"boil": 0.2, "tip": 0.05})
	_shatter(root, to, 6, 0.26, 0.35, from.direction_to(to))
	return true


## Flash: the whole cone goes white, rays first, then the haze they leave.
func cone(cone, root: Node3D, _rec: Dictionary) -> bool:
	var far: float = cone.length
	var half := deg_to_rad(float(cone.angle) * 0.5)
	var from := Vector3(0, 1.5, 0.2)
	var rays := []
	for i in 9:
		var a := lerpf(-half, half, (i + 0.5) / 9.0)
		var end := Vector3(sin(a), 0, cos(a)) * far * (0.94 if i % 2 == 0 else 0.8) + Vector3(0, 0.25 + 0.5 * RiseFx.odd(i), 0)
		rays.append([from, end - from, 0.5 + 0.25 * RiseFx.odd(i + 4), 0.012 * absf(i - 4)])
	RayFx.light(root, SILVER, rays, 0.42, {"boil": 0.35, "tip": 0.6, "taper": -0.6})
	var haze := []
	for i in 14:
		var a := lerpf(-half, half, fmod(i * 0.618, 1.0)) * 0.92
		var r := far * sqrt((i + 1.5) / 16.0) * 0.92
		haze.append([Vector3(sin(a) * r, 0.35, cos(a) * r), Vector3(sin(a), 0.25, cos(a)) * 1.4, 0.7 + r * 0.13, 0.03 + 0.02 * r])
	PuffFx.burst(root, HAZE_LOW, HAZE, haze, 0.5, 0.28, {"glow": 0.9})
	# Glints hang where the light touches something.
	var glints := []
	for i in 9:
		var a := lerpf(-half, half, fmod(i * 0.382 + 0.1, 1.0)) * 0.9
		var r := far * (0.35 + 0.55 * RiseFx.odd(i * 3))
		glints.append([Transform3D(PaneFx.facing(Vector3(sin(a), 0.6, cos(a))) * Basis(Vector3.BACK, i) * Basis.from_scale(Vector3.ONE * 0.34), Vector3(sin(a) * r, 0.5 + 0.8 * RiseFx.odd(i), cos(a) * r)), 0.05 + 0.02 * i])
	_mirrors(root, glints, 0.45, {"unfold": 1.0, "fly": 1.2}, PaneFx.shard())
	var bulb := AbilityFx.sprite(WARM, 2.0, "dot", from)
	root.add_child(bulb)
	_fade(bulb, 0.3)
	return true


## Step In reaching the ally: mirror sails fold up round them.
func help(root: Node3D, _rec: Dictionary, sc: float, _u, _src) -> bool:
	_mirrors(root, PaneFx.ring(7, 0.95 * sc, Vector2(0.86, 1.6) * sc, 0.12, 0.05, 0.035), 1.1, {"gather": 0.5}, PaneFx.sail())
	PaneFx.pool(root, Color(SILVER[1]), 1.4 * sc, 0.7, 0.35)
	return true


## His own image hangs in mirrors along the way he ran.
func dash(u, _rec: Dictionary) -> bool:
	var wake := Afterimages.new()
	wake.who = u
	wake.kit = self
	return AbilityFx.spawn_into_world(wake, u.global_position)


## White Out: a dome of mirror tiles, clear enough to follow the fight in it.
func dress(thing, root: Node3D, rec: Dictionary) -> bool:
	if rec.ground != "white_out" or not thing is VisionDome:
		return false
	var r: float = thing.radius
	var life: float = thing.duration
	var low := []
	var high := []
	for row: Array in [[14, 0.12, 0.40], [14, 0.48, 0.42], [10, 0.86, 0.42], [5, 1.24, 0.40]]:
		var n: int = row[0]
		for i in n:
			var a := TAU * (i + 0.5 * (low.size() % 2)) / n
			var way := Vector3(sin(a) * cos(row[1]), sin(row[1]), cos(a) * cos(row[1]))
			var size: float = r * row[2] * (1.12 if n > 5 else 1.25)
			var piece := [Transform3D(PaneFx.facing(way) * Basis.from_scale(Vector3(size, size, 1)), way * r), 0.12 * row[1] + 0.02 * RiseFx.odd(i)]
			# The side facing the camera stays the clearest.
			(high if way.z > 0.25 or row[1] > 0.8 else low).append(piece)
	_mirrors(root, low, life, {"unfold": 1.0, "gather": 1.2, "mirror": 0.42, "glass": 0.2, "leave": 0.1, "edge": 0.75}, PaneFx.hex())
	_mirrors(root, high, life, {"unfold": 1.0, "gather": 1.2, "mirror": 0.0, "glass": 0.07, "leave": 0.1, "edge": 0.5}, PaneFx.hex())
	# The flash when it closes.
	var rays := []
	for i in 12:
		var a := TAU * (i + 0.4 * RiseFx.odd(i)) / 12.0
		rays.append([Vector3(0, 0.9, 0), Vector3(sin(a), 0.25, cos(a)) * r * 0.9, 0.55, 0.0])
	RayFx.light(root, SILVER, rays, 0.45, {"boil": 0.3, "tip": 0.7})
	PaneFx.pool(root, Color(SILVER[1]), r, 0.7, 0.6)
	# White haze keeps rolling along the foot of the dome while it stands.
	for k in maxi(1, roundi(life / 0.8)):
		PuffFx.burst(root, HAZE_LOW, HAZE, _delay(PuffFx.ring(12, r * 0.86, 0.85, -0.35, 0.3), 0.8 * k), 1.3, 0.3, {"glow": 0.7})
	return true


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	if rec.ground in ["flash_bulb", "white_out"]:
		_shatter(root, Vector3.ZERO, 7, 0.3 * sc, 0.4)


# ---------------------------------------------------------------- pieces

func _mirrors(root: Node3D, pieces: Array, life: float, look := {}, mesh: Mesh = null) -> PaneFx.Panes:
	return PaneFx.up(root, mesh if mesh != null else PaneFx.panel(), SILVER, pieces, life, {"mirror": 0.9, "glass": 0.4}.merged(look, true))


## Splinters of mirror flying off `at`, mostly along `push`.
func _shatter(root: Node3D, at: Vector3, count: int, size: float, rise: float, push := Vector3.ZERO) -> void:
	var bits := PaneFx.splinters(count, at, size, 0.0, rise)
	if push != Vector3.ZERO:
		for b in bits:
			var turned: Basis = PaneFx.facing((b[0] as Transform3D).basis.z.normalized() * 0.7 + push)
			b[0] = Transform3D(turned * Basis.from_scale(Vector3(size, size, 1)), b[0].origin)
	_mirrors(root, bits, 0.6, {"unfold": 1.0, "fly": 5.0}, PaneFx.shard())


static func _delay(puffs: Array, by: float) -> Array:
	for p in puffs:
		p[3] += by
	return puffs


static func _fade(glow: MeshInstance3D, life: float) -> void:
	glow.create_tween().tween_property(glow.material_override, "albedo_color:a", 0.0, life).set_ease(Tween.EASE_IN)


## Mirror Plate's three plates, turning round him. They burst when a shot is
## thrown back (his reflect ends early) and fold away when the time is up.
class Plates extends Node3D:
	var who
	var life := 2.0
	var big := 1.0
	var kit
	var _t := 0.0
	var _held := false
	var _panes: PaneFx.Panes

	func _ready() -> void:
		_panes = kit._mirrors(self, PaneFx.ring(3, 1.02 * big, Vector2(0.95, 1.5) * big, 0.0, 0.0, 0.06), life, {"spin": 2.6, "gather": 0.6, "leave": 0.12, "edge": 1.2})
		_panes.position.y = 0.12
		PaneFx.pool(self, Color(SILVER[1]), 1.4 * big, 0.6, 0.3)

	func _process(delta: float) -> void:
		_t += delta
		if _panes == null:
			return
		var on: bool = is_instance_valid(who) and float(who.get("reflect_time") if who.get("reflect_time") != null else 0.0) > 0.0
		_held = _held or on
		if _t >= life - 0.15:
			return
		if not is_instance_valid(who) or who.get("alive") == false:
			_panes.queue_free()
			_panes = null
		elif _held and not on:
			for i in 3:
				var a := TAU * i / 3.0 + _panes.rotation.y
				kit._shatter(self, Vector3(sin(a), 0.85, cos(a)) * Vector3(1.02, 1.0, 1.02) * big, 7, 0.42 * big, 0.3)
			_panes.queue_free()
			_panes = null


## Mirrors left standing behind him as he dashes, each showing him less.
class Afterimages extends SkinKit.Trail:
	const STEP := 1.0
	var who
	var kit
	var _last := Vector3.INF
	var _n := 0
	var _dash_watch := AbilityFx.DashWatch.new()
	var _t := 0.0

	func _advance(delta: float) -> void:
		_t += delta
		if not AbilityFx._ok(who) or (_dash_watch.over(who, _t)) or _t > 1.5:
			queue_free()
			return
		var here := Vector3(who.global_position.x, 0, who.global_position.z)
		if _last == Vector3.INF:
			_last = here
		var way := here - _last
		if way.length() < STEP:
			return
		_last = here
		_n += 1
		var root := AbilityFx.spawn_root(here - way * 0.5, 0.8) if AbilityFx.viewer_sees(who) else null
		if root == null:
			return
		var turn := PaneFx.facing(way.rotated(Vector3.UP, 0.5 if _n % 2 == 0 else -0.5))
		kit._mirrors(root, [[Transform3D(turn * Basis.from_scale(Vector3(0.85, 1.55, 1)), Vector3.ZERO), 0.0]], 0.55, {"leave": 0.7, "snap": 0.08})
