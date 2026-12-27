extends FxKit
## Infall's effects: a disc of hot gas that is torn, widened and taken back,
## clocks that run too slowly, and things that fall. What stays with her (the
## shell, the burn's edge) and her ring are in visuals/infall_fx.gd.

const CHEST := Vector3(0, 1.1, 0)

## Outer glow, the gas, the hottest light; the dust's shade and lit side; what
## Slow Clock wipes off; and a chip of floor with its heat. A skin sets its own.
var gas := ["A23C04", "FF9C22", "FFEBBA"]
var dust := ["3A2A22", "8A6E58"]
var red := ["7A0808", "FF2A1C", "FFB09A"]
var chips := ["4D3D35", "FF9C22"]
## What visuals/infall_fx.gd draws her ring, her shell, the torn strip and the
## edge of the burn with: three colors of light, the edge's embers, the marks on
## the shell, and the shaders. A skin's own shader takes the same uniforms.
var heat: Array = InfallFx.GAS
var ember := Color(1.0, 0.61, 0.14)
var mark := Color(1.0, 0.13, 0.08)
var ring_shader: Shader = InfallFx.RING
var tear_shader: Shader = InfallFx.TEAR
var shell_shader: Shader = InfallFx.SHELL


func _init() -> void:
	shader = preload("res://visuals/fx_kits/infall.gdshader")
	grounds = ["hot_disc", "torn", "soft_clock", "fall_in", "last_ring"]
	motes = false


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"soft_clock":
			_clock(root, sc)
		"fall_in":
			# The floor she leaves tips after her.
			PuffFx.burst(root, Color(dust[0]), Color(dust[1]), PuffFx.ring(9, 0.6 * sc, 0.55 * sc, 0.8, 0.5), 0.6, 0.5)
		"last_ring":
			# Everything loose is drawn in, then thrown out to the edge.
			var arms := []
			for i in 7:
				arms.append([Transform3D(Basis(Vector3.UP, TAU * i / 7.0) * Basis.from_scale(Vector3(5.0, 1.0, 5.0)), Vector3(0, 0.25, 0)), 0.02 * i, 0.32])
			StrandFx.up(root, _spiral(), gas, arms, 0.55, {"spin": 7.0, "swell": Vector2(1.0, 0.1)})
			AbilityFx.flash(root, CHEST * sc, Color(gas[2]), 1.6 * sc, 0.3)
			PuffFx.burst(root, Color(dust[0]), Color(gas[0]), PuffFx.ring(9, 1.1 * sc, 0.6 * sc, -0.8, 1.2), 0.6, 0.5)
		_:
			# A lick of gas stands up off the disc.
			StrandFx.up(root, StrandFx.arc(1.4), gas, [[Transform3D(Basis(Vector3.RIGHT, 1.1) * Basis.from_scale(Vector3.ONE * 0.95 * sc), Vector3(0, 0.95 * sc, 0)), 0.0, 0.3],
					[Transform3D(Basis(Vector3.UP, 2.3) * Basis(Vector3.RIGHT, 0.9) * Basis.from_scale(Vector3.ONE * 0.8 * sc), Vector3(0, 0.95 * sc, 0)), 0.05, 0.22]], 0.4, {"draw_time": 0.1})


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	if rec.ground != "torn":
		return
	var a: AbilityData = u.abilities.get("Q")
	var reach: float = maxf(float(ev.get("rng", 0.0)), 0.0)
	if reach <= 0.0:
		reach = a.cast_range if a != null else 4.0
	var dir := AbilityFx.aim_dir(ev, u)
	InfallFx.tear(root, dir, reach, a.cone_angle if a != null else 120.0, self)
	TossFx.fling(root, TossFx.shard(), Color(chips[0]), Color(chips[1]), 7, Vector3(0, 0.9, 0) + dir * 1.2,
			{"aim": dir, "out": 5.0, "up": 1.6, "size": 0.12, "life": 0.6, "heat": 0.8})


## One tick, stretched: a clock face drawn in the air whose hand hardly moves.
func _clock(root: Node3D, sc: float) -> void:
	var at := Vector3(0, 1.25 * sc, 0)
	var face := StrandFx.facing(at, 2.5 * sc)
	StrandFx.up(root, _face(), gas, [[face, 0.0, 0.16]], 1.0, {"draw_time": 0.12, "swell": Vector2(0.75, 1.0)})
	StrandFx.up(root, _hand(), gas, [[face, 0.05, 0.24]], 1.0, {"draw_time": 0.05})


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	match rec.ground:
		"torn":
			StrandFx.up(root, StrandFx.arc(1.9), gas, [[Transform3D(Basis(Vector3.RIGHT, 0.5) * Basis(Vector3.UP, 0.6) * Basis.from_scale(Vector3.ONE * 0.9 * sc), Vector3.ZERO), 0.0, 0.4],
					[Transform3D(Basis(Vector3.RIGHT, -0.4) * Basis(Vector3.UP, 2.4) * Basis.from_scale(Vector3.ONE * 0.7 * sc), Vector3(0, 0.1, 0)), 0.05, 0.28]], 0.35, {"draw_time": 0.08})
			PuffFx.burst(root, Color(gas[0]), Color(gas[1]), PuffFx.disc(4, 0.4 * sc, 0.5 * sc), 0.4, 0.5)
		"fall_in":
			PuffFx.burst(root, Color(dust[0]), Color(dust[1]), PuffFx.disc(4, 0.4 * sc, 0.5 * sc), 0.45, 0.5)
		"last_ring":
			# The edge has hold of them: a line of light snaps.
			StrandFx.up(root, StrandFx.hoop(), gas, [[Transform3D(Basis(Vector3.RIGHT, 1.2) * Basis.from_scale(Vector3.ONE * 1.1 * sc), Vector3.ZERO), 0.0, 0.5]], 0.45, {"swell": Vector2(1.0, 0.2)})
			AbilityFx.flash(root, Vector3.ZERO, Color(gas[2]), 1.3 * sc, 0.22)


func dash(u, rec: Dictionary) -> bool:
	if rec.ground != "fall_in":
		return false
	# She is drawn out along the way: a stretched after-image of hot lines.
	PathFx.dash(u, 0.55, func(root: Node3D, way: Vector3, _n: int) -> void:
		var flat := Basis(Vector3.UP, atan2(way.x, way.z)) * Basis(Vector3.RIGHT, PI * 0.5)
		var lines := []
		for i in 4:
			var side := Vector3(cos(i * 2.4) * 0.32, 0.5 + 0.35 * i, 0).rotated(Vector3.UP, atan2(way.x, way.z))
			lines.append([Transform3D(flat * Basis.from_scale(Vector3(1, 1.5, 1)), side - way * 0.9), 0.02 * i, 0.22])
		StrandFx.up(root, StrandFx.line(), gas, lines, 0.42, {})
		PuffFx.burst(root, Color(dust[0]), Color(dust[1]), PuffFx.disc(2, 0.3, 0.45), 0.5, 0.4), 0.7)
	return true


func moment(what: String, ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> void:
	match what:
		"e_land":
			var r := float(ev.get("r", 2.2))
			var mark := AbilityFx.ground_flash(root, rec, r, Color(gas[1]))
			if u != null:
				AbilityFx.mark_zone(mark, u.team, u.abilities.get("E"))
			PuffFx.burst(root, Color(dust[0]), Color(dust[1]), PuffFx.ring(16, r * 0.55, 0.8, r * 1.3, 0.6), 0.75, 0.65)
			TossFx.fling(root, TossFx.shard(), Color(chips[0]).darkened(0.05), Color(chips[1]), 9, Vector3(0, 0.2, 0), {"ring": 0.6, "out": 3.4, "up": 3.6, "size": 0.16, "life": 0.7, "heat": 0.5})
			StrandFx.up(root, StrandFx.hoop(), gas, [[Transform3D(Basis.from_scale(Vector3(r, 1, r)), Vector3(0, 0.12, 0)), 0.0, 0.34]], 0.45, {"swell": Vector2(0.15, 1.0)})
		"r_cross":
			var middle := Vector3(float(ev.get("px", 0.0)), 0.0, float(ev.get("pz", 0.0)))
			InfallFx.flare(middle, root.global_position)
			var out := (root.global_position - middle).normalized()
			var turn := Basis(Vector3.UP, atan2(out.x, out.z))
			var hooks := []
			for i in 5:
				hooks.append([Transform3D(turn * Basis(Vector3.UP, (i - 2) * 0.28) * Basis(Vector3.RIGHT, -0.5 - 0.1 * i) * Basis.from_scale(Vector3.ONE * (1.3 + 0.15 * i)), -out * 1.0 + Vector3(0, 0.2, 0)), 0.02 * i, 0.4])
			StrandFx.up(root, StrandFx.arc(1.1), gas, hooks, 0.5, {"draw_time": 0.1})
			PuffFx.burst(root, Color(gas[0]), Color(gas[1]), PuffFx.ring(7, 0.4, 0.6, 1.2, 1.4), 0.5, 0.5)
		"wiped":
			# What the clock held comes off her as red marks going out.
			if target != null:
				var marks := []
				for i in 9:
					var a := i * 2.4
					marks.append([Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.4) * Basis.from_scale(Vector3(1, 0.5, 1)), Vector3(sin(a) * 0.7, 0.5 + 0.16 * i, cos(a) * 0.7)), 0.02 * i, 0.16])
				StrandFx.up(root, StrandFx.line(), red, marks, 0.6, {"climb": 1.4})


## Sets the colors for recipe `rec`, for a skin whose light changes with its form.
func wear(_rec: Dictionary) -> void:
	pass


## Adds to her ring `z` on the floor, under `look`, for as long as it lies there.
func ring_more(_z: InfallRing, _look: Node3D, _rec: Dictionary) -> void:
	pass


static var _made := {}


static func _spiral() -> ArrayMesh:
	if not _made.has("spiral"):
		var pts := []
		for i in 21:
			var k := i / 20.0
			pts.append(Vector3(sin(k * 2.6), 0.12 * k, cos(k * 2.6)) * lerpf(1.0, 0.1, k))
		_made["spiral"] = StrandFx.strip(pts)
	return _made["spiral"]


## A clock's rim gone soft: round at the top, hanging at one side.
static func _face() -> ArrayMesh:
	var pts := []
	for i in 28:
		var a := TAU * i / 28.0
		var p := Vector2(cos(a), sin(a)) * 0.42
		if p.y < 0.0 and p.x > -0.1:
			p.y *= 1.0 + 0.75 * smoothstep(-0.1, 0.3, p.x)
		pts.append(p)
	return StrandFx.sign_of("infall_face", pts)


static func _hand() -> ArrayMesh:
	return StrandFx.sign_of("infall_hand", [Vector2(-0.12, 0.2), Vector2(0, 0), Vector2(0.17, -0.3)], false)
