extends "res://visuals/fx_kits/epoch.gd"
## Sand King: she keeps time in sand. Hours are stone markers with gold caps,
## cogs are heaps that jump out of the deck, and a clock that strikes is an
## hourglass that breaks. visuals/epoch_fx.gd still times it all.

const Desert := preload("res://visuals/fx_kits/skins/desert.gd")
const SHINE := {"glow": 1.4, "metal": 0.3}


func cogs(root: Node3D, count: int, r: float, size: float, life: float, _lean := 0.35, delay := 0.0) -> void:
	Desert.heaps(root, Desert.ring_of(count, r, Vector3(size * 0.75, size * 0.95, size * 0.75), delay), life + 0.2)
	Desert.puff(root, count, r, size * 1.1, 1.2, life, delay, 0.42)


## The twelve hours, clockwise from the far side.
func hours(root: Node3D, r: float, tall: float, secs: float, life: float) -> void:
	PropFx.play(root, Desert.stone(), 12, secs + life, r + 2.0, func(i: int, t: float) -> Transform3D:
		var a := TAU * i / 12.0
		var way := Vector3(sin(a), 0, -cos(a))
		var up := PropFx.pop(t - secs * i / 12.0, secs + life - secs * i / 12.0, 0.12, 0.2)
		var size := (1.15 if i % 3 == 0 else 0.8) * tall
		return Transform3D(Basis(Vector3.UP, -a) * Basis.from_scale(Vector3(size, maxf(size * up * (1.0 - 0.35 * maxf(way.z, 0.0)), 0.001), size)), way * r), SHINE)


## Loose sand instead of loose cogs.
func parts(root: Node3D, count: int, at: Vector3, size: float, out: float, up: float, delay := 0.0) -> void:
	if delay > 0.0:
		MomentKit.later(root, delay, parts.bind(root, count, at, size, out, up))
		return
	Desert.grains(root, count * 5, out * 0.2, up, 0.9, at)


func hoops(root: Node3D, r: float, at: Array, wait: float, life: float, swell := Vector2(0.25, 1.0), width := 0.2) -> void:
	var rings := []
	for i in at.size():
		rings.append([Transform3D(Basis.from_scale(Vector3(r, 1, r)), Vector3(0, at[i], 0)), wait * i, width])
	StrandFx.up(root, StrandFx.hoop(), Desert.SUN, rings, life, {"swell": swell, "taper": 0.0, "wriggle": 0.05, "wriggle_size": 2.0})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	super.cast(root, rec, sc)
	if rec.ground == "midnight_dial":
		Desert.puff(root, 14, 0.8 * sc, 1.2 * sc, 2.6, 0.9)
	elif rec.ground == "hour_struck" or rec.ground == "escapement":
		Desert.show(root, Desert.hourglass(), Vector3(0, 2.4, -0.4) * sc, 0.42 * sc, 0.5, PI, SHINE)


## Wind Up: the hours come up around the rim, and above the far side, where it
## hides nobody, an hourglass turns over once and runs out.
func warn(area, tel: Node3D, _rec: Dictionary) -> void:
	var r: float = area.radius
	var wait: float = maxf(area.delay, 0.1)
	hours(tel, r * 0.78, 0.85, wait * 0.85, wait + 0.35)
	var size := r * 0.42
	var at := Vector3(0, 2.7, -r * 0.55)
	PropFx.play(tel, Desert.hourglass(), 1, 60.0, r + 3.0, func(_i: int, t: float) -> Transform3D:
		var k := clampf(t / wait, 0.0, 1.0)
		var over := smoothstep(0.0, 0.35, k)
		return Transform3D(Basis(Vector3.RIGHT, -0.35) * Basis(Vector3.BACK, PI * over) * Basis.from_scale(Vector3.ONE * size * clampf(k / 0.15, 0.05, 1.0)), at + Vector3(0, 0.4 * sin(PI * over), 0)), SHINE)
	Desert.pour(tel, at, 0.10, 44)
	PropFx.play(tel, Desert.dune(), 1, 60.0, r + 1.0, func(_i: int, t: float) -> Transform3D:
		var k := smoothstep(0.2, 1.0, t / wait)
		return Transform3D(Basis.from_scale(Vector3(r * 0.5 * k + 0.01, 0.35 * k + 0.001, r * 0.5 * k + 0.01)), Vector3(0, 0.02, 0)))


## Time is up: it breaks, and the sand of the whole hour comes out at once.
func land(area, root: Node3D, _rec: Dictionary, _mat: ShaderMaterial) -> void:
	var r: float = area.radius
	hours(root, r * 0.78, 0.85, 0.0, 0.7)
	Desert.heaps(root, [[Vector3.ZERO, Vector3(r * 0.6, r * 0.62, r * 0.6), 0.0]] + Desert.ring_of(8, r * 0.55, Vector3(r * 0.30, r * 0.36, r * 0.30), 0.05), 0.95)
	hoops(root, r * 0.9, [0.15, 0.55], 0.07, 0.45, Vector2(0.15, 1.0), 0.3)
	Desert.toss(root, Desert.tile(0), 9, Vector3(0, 0.8, 0), 3.4, 4.6, 0.32, 0.95, 0.0, SHINE)
	Desert.puff(root, 16, r * 0.4, 1.4, 3.0, 0.9)
	Desert.grains(root, 60, r * 0.4, 5.4, 1.0)


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	if rec.ground != "escapement":
		return
	hoops(root, 1.0 * sc, [-0.3, 0.1], 0.06, 0.35)
	Desert.grains(root, 34, 0.3 * sc, 3.0, 0.7, Vector3.ZERO)
	PuffFx.burst(root, Desert.SAND[0], Desert.SAND[1], [[Vector3.ZERO, Vector3(0.8, 0.3, 0), 0.9 * sc, 0.0], [Vector3(0, -0.3, 0), Vector3(-0.8, 0.2, 0.2), 0.8 * sc, 0.03]], 0.55, 0.5)


## A clock over an enemy strikes: an hourglass drops in, tips over and breaks,
## and its sand falls down them, more of it with every chime.
func hour_strikes(root: Node3D, sc: float, n: int) -> bool:
	var at := Vector3(0, EpochClock.HEIGHT - 0.1, -0.2)
	var gone := 0.36
	PropFx.play(root, Desert.hourglass(), 1, gone, 5.0, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Basis(Vector3.RIGHT, -0.4) * Basis(Vector3.BACK, PI * smoothstep(0.05, gone, t)) * Basis.from_scale(Vector3.ONE * 0.72 * sc * PropFx.pop(t, 9.0, 0.10)), at), SHINE)
	Desert.toss(root, Desert.tile(0), 5 + n, at, 2.4, 1.6, 0.20 * sc, 0.8, gone - 0.03, SHINE)
	MomentKit.later(root, gone - 0.04, func() -> void:
		AbilityFx.particles(root, {"tex": "dot", "col": Desert.GRAIN, "sphere": 0.3 * sc, "pos": at, "amount": 24 + 14 * n, "life": 0.75,
			"speed": 1.6, "dir": Vector3.DOWN, "spread": 60.0, "gravity": Vector3(0, -10, 0), "size": 0.09, "once": true})
		Desert.heaps(root, [[Vector3.ZERO, Vector3(0.95, 0.35 + 0.08 * n, 0.95) * sc, 0.12]], 0.8))
	return true


## Leap Second: her shape stays behind for a blink as a pillar of sand, and
## falls.
func moment_skipped(root: Node3D, sc: float) -> bool:
	Desert.heaps(root, [[Vector3.ZERO, Vector3(0.62, 1.9, 0.62) * sc, 0.0], [Vector3(0.1, 0, 0.05), Vector3(0.95, 0.7, 0.95) * sc, 0.08]], 0.85, 0.16)
	Desert.puff(root, 9, 0.5 * sc, 0.9 * sc, 1.4, 0.8, 0.12)
	AbilityFx.particles(root, {"tex": "dot", "col": Desert.GRAIN, "box": Vector3(0.35, 0.9, 0.3) * sc, "pos": Vector3(0, 1.1 * sc, 0), "amount": 60, "life": 0.7,
		"speed": 0.5, "dir": Vector3.DOWN, "spread": 60.0, "gravity": Vector3(0, -7, 0), "size": 0.085, "once": true})
	return true


## Her hands are gold, and leave a little sand where they pass.
static func solid_hand(arm: Node3D, long: float, wide := 1.0, hub := 1.0) -> void:
	var lay := Vector3(-90, 0, 0)
	var body := AbilityFx._mesh(arm, hand(), metal(Color("FFE7AE")), Vector3.ZERO, lay)
	body.scale = Vector3(wide * 0.9, long, wide * 0.9)
	var under := AbilityFx._mesh(arm, hand(), DarkRelay.glow_mat(Color("FFC24A"), 1.6), Vector3(0, -0.05, 0.02), lay)
	under.scale = Vector3(wide * 1.25, long * 1.05, wide * 0.4)
	AbilityFx._mesh(arm, AbilityFx._cyl((0.13 * wide + 0.06) * hub, 0.14 * lerpf(hub, 1.0, 0.3)), metal(Color("B98428")), Vector3.ZERO, Vector3.ZERO)
	AbilityFx.particles(arm, {"tex": "dot", "col": Desert.GRAIN, "pos": Vector3(0, 0, -long * 0.6), "sphere": 0.08, "amount": int(14 * wide), "life": 0.5,
		"speed": 0.4, "dir": Vector3.DOWN, "spread": 60.0, "gravity": Vector3(0, -5, 0), "size": 0.07, "world": true})


func landed(root: Node3D, _rec: Dictionary, _u) -> void:
	PuffFx.burst(root, Desert.SAND[0], Desert.SAND[1], HandShots.puffs(5, 0.3, 1.4, 0.7), 0.45, 0.45)
	Desert.grains(root, 12, 0.12, 2.2, 0.5, Vector3.ZERO)
	HandShots.burst(root, Desert.SUN, 4, 0.45, 0.12, 0.22, -0.6)


## She has run up into the beam: the last of the sand follows her, and the
## hollow she leaves fills in.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	AbilityFx.particles(root, {"tex": "dot", "col": Desert.GRAIN, "ring": [0.05, 0.45 * sc], "pos": Vector3(0, 0.3, 0), "amount": 80, "life": 0.8,
		"speed": 7.0, "dir": Vector3.UP, "spread": 5.0, "gravity": Vector3(0, 6, 0), "size": 0.09, "once": true})
	RayFx.light(root, Desert.SUN, [RayFx.column(Vector3.ZERO, 0.9 * sc, 11.0)], 0.6, {"flow": -10.0, "floor": 1.2 * sc})
	Desert.heaps(root, [[Vector3.ZERO, Vector3(1.0, 0.35, 1.0) * sc, 0.0]], 1.2)
	Desert.puff(root, 9, 0.6 * sc, 0.8 * sc, 1.4, 0.8)
	Desert.show(root, Desert.hourglass(), Vector3(0, 1.3, -0.3) * sc, 0.45 * sc, 0.7, PI, SHINE, 1.6 * sc)
	return true


## The robe is empty and the mask is on the pile: wind takes the pile.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	Desert.puff(root, 7, 0.6 * sc, 0.8 * sc, 1.0, 0.9, 0.35, 0.4)
	MomentKit.later(root, VoyagerMoments.BODY_GONE - 0.08, func() -> void:
		Desert.heaps(root, [[Vector3.ZERO, Vector3(1.4, 0.65, 1.3) * sc, 0.0]], 1.3)
		Desert.puff(root, 10, 0.8 * sc, 1.0 * sc, 1.6, 1.1)
		AbilityFx.particles(root, {"tex": "dot", "col": Desert.GRAIN, "ring": [0.2, 0.9 * sc], "pos": Vector3(0, 0.3, 0), "amount": 60, "life": 1.1,
			"speed": 2.4, "dir": Vector3(0.9, 0.6, -0.3), "spread": 22.0, "gravity": Vector3(0, -1.5, 0), "size": 0.08, "once": true}))
	return true
