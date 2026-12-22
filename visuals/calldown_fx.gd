class_name CalldownFx
extends RefCounted
## Looks for the four team calldowns (core/team_systems.gd): Recon Satellite,
## Supply Pod, Rail Strike and Siege Walker. Presentation only, built from
## AbilityFx primitives. The game code calls these at the moments below; each
## returns the effect root (or null with no world) and frees itself.
##
##   recon_sweep(from, to, secs)     satellite crossing the sky + ground scan line
##   reveal_mark(u, secs)            "scanned" reticle over a revealed enemy
##   rail_warn(pos, radius, secs)    red target circle with a closing countdown ring
##   rail_hit(pos, radius)           the beam, flash, shock ring and scorched ground
##   pod_fall(pos, secs)             flare smoke, growing shadow, falling pod
##   pod_land(pos)                   impact dust and ring
##   pod_model(team_col)             the pod on the ground (a Node3D to parent)
##   pod_open(pod_node)              supplies burst out when an ally takes some
##   pod_break(pod_node, pos)        the pod comes apart: spent, broken or out of time
##   walker_drop(pos, secs, team_col) dropship lowering the walker on cables
##   walker_model(team_col)          the Siege Walker body (a Node3D to parent)
##   walker_step(model)              one stomp: leg swing + dust puff
##   walker_fire(model)              cannon recoil, muzzle flash and smoke
##   walker_death(model, world)      the walker buckles, topples and burns out
##
## Rail warnings are meant to draw for BOTH teams, even in fog: callers skip
## the usual viewer_sees check for rail_warn (not for rail_hit's debris).
##
## Every call has something real standing in it: a curtain of scanning light,
## a beam with torn deck and fire under it, a pod falling in its own flames.
## They are built from the same tools as the Voyagers' abilities (FlameFx,
## RayFx, PuffFx, RiseFx, TossFx, StrandFx, MoltenFx).
##
## Lit Hull look (visuals/prop_look.gd): the satellite, pod, walker and
## dropship wear the structures' painted station ceramic with ink outlines;
## team color shows only as light (visor, stripe, beacon, team ring); ground
## cues are NpcCue markers and wind-ups, never bare circles. The calldown
## colors keep 30 deg of hue from every team color (tests/prop_look_smoke.gd),
## so a calldown never reads as one team's: recon teal, supply lime, rail
## strike molten orange, walker amber.

const RECON := Color("4FF0D8")
const POD := Color("C8F04A")
const RAIL := Color("FF9F1C")
const RAIL_CORE := Color("FFF4E0")
const WALKER := Color("FFB040")
const SCORCH := Color("2A1410")
## [halo, sheath, core] for RayFx, StrandFx and ArcFx; [edge, body, heart] for FlameFx.
const RAIL_HOT := ["C24A06", "FF9F1C", "FFF8EA"]
const BURN := ["C8480A", "FF9A26", "FFF0B0"]
const DUST := ["5A5348", "B9AF9C"]
## Paint and trim of the calldown hardware (PropLook.GEAR).
const PAINT := NpcLook.STRUCTURE[0]
const TRIM := NpcLook.STRUCTURE[1]

## Height the dropship and strike beams start from.
const SKY := 18.0
## The recon satellite flies low enough to stay on screen over its scan line.
const SAT_HEIGHT := 9.0
## The scan curtain's height, and how far behind it the deck still glows.
const SCAN_TALL := 3.4
const SCAN_WAKE := 7.0
const SCAN_SHADER := preload("res://visuals/shaders/fx_scan.gdshader")


static func _rec(col: Color, accent: Color, ground := "") -> Dictionary:
	return {"key": "calldown", "color": col, "accent": accent, "motif": "embers", "ground": ground, "form": "", "shape": ""}


## A small light, capped to ArtDirection.GLOW_CAP.
static func _glow(col: Color, energy := 1.6) -> StandardMaterial3D:
	var m := PropLook.light(col, energy)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


## Painted hull (main panels) and trim (frames, joints, barrels), ink outlined.
static func _paint(ink := 0.03) -> StandardMaterial3D:
	return PropLook.body(PAINT, ink)


static func _trim(ink := 0.03) -> StandardMaterial3D:
	return PropLook.trim(TRIM, ink)


static func _ring_mi(parent: Node3D, col: Color, radius: float, width: float) -> ShaderMaterial:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(2, 2)
	mi.mesh = pm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = AbilityFx.RING_SHADER
	m.set_shader_parameter("color", col)
	m.set_shader_parameter("width", width)
	m.set_shader_parameter("radius", 0.95)
	m.set_shader_parameter("alpha", 1.0)
	mi.material_override = m
	mi.position = Vector3(0, 0.08, 0)
	mi.scale = Vector3(radius, 1.0, radius)
	parent.add_child(mi)
	return m


## The soft shadow of something coming straight down, darkening and closing up
## over `secs`.
static func _shade(root: Node3D, radius: float, secs: float) -> void:
	var mi := AbilityFx.sprite(Color.BLACK, radius * 2.0, "smoke", Vector3(0, 0.07, 0))
	mi.rotation.x = -PI / 2.0
	root.add_child(mi)
	var m: StandardMaterial3D = mi.material_override
	m.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	m.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	m.albedo_color = Color(0, 0, 0, 0)
	var tw := root.create_tween().set_parallel()
	tw.tween_property(m, "albedo_color:a", 0.75, secs).set_ease(Tween.EASE_IN)
	tw.tween_property(mi, "scale", Vector3.ONE, secs).from(Vector3.ONE * 1.7)


## Dust thrown out along the deck from something heavy landing.
static func _dust(root: Node3D, r: float, size: float, out: float) -> void:
	PuffFx.burst(root, Color(DUST[0]), Color(DUST[1]), PuffFx.ring(14, r, size, out, 0.35) + PuffFx.ring(9, r * 0.5, size * 1.2, out * 0.5, 0.9, 0.05), 1.0, 0.6)


## Turns with nothing: what stands on a unit but should keep facing the camera.
class Upright extends Node3D:
	func _process(_delta: float) -> void:
		global_rotation = Vector3.ZERO


# ------------------------------------------------------------ recon satellite

## The satellite (SharedGear.recon_satellite), its light blinking.
static func satellite_model() -> Node3D:
	var n := SharedGear.recon_satellite(RECON)
	n.name = "Satellite"
	var lamp := n.get_node("Lamp")
	var tw := lamp.create_tween().set_loops()
	tw.tween_property(lamp, "scale", Vector3.ONE * 0.32, 0.25)
	tw.tween_property(lamp, "scale", Vector3.ONE * 0.12, 0.35)
	return n


## The satellite flies over from `from` to `to` (map points, y ignored) while a
## cyan scan line `width` wide sweeps the ground under it in `secs`.
static func recon_sweep(from: Vector3, to: Vector3, secs := 3.0, width := 220.0) -> Node3D:
	if not AbilityFx.enabled():
		return null
	var a := Vector3(from.x, 0.0, from.z)
	var b := Vector3(to.x, 0.0, to.z)
	var root := AbilityFx.spawn_root(a, secs + 1.5)
	if root == null:
		return null
	var dir := (b - a)
	if dir.length() < 0.1:
		dir = Vector3.FORWARD
	var yaw := atan2(dir.x, dir.z)
	var sat := satellite_model()
	root.add_child(sat)
	sat.position = Vector3(0, SAT_HEIGHT, 0)
	sat.rotation = Vector3(0, yaw, 0.3)
	sat.scale = Vector3.ONE * 1.5
	var trail := AbilityFx.particles(sat, {"tex": "dot", "col": RECON, "amount": 30, "life": 0.8, "speed": 0.2,
		"size": 0.25, "world": true, "sphere": 0.3, "spread": 180.0})
	trail.position = Vector3(0, 0, -0.9)
	# The scan: a curtain of light standing on the deck across the whole map,
	# hanging from the satellite by a fan of light, and the strip it just read.
	var line := Node3D.new()
	root.add_child(line)
	line.rotation = Vector3(0, yaw, 0)
	var half := width * 0.5
	var mats := [
		_scan(line, 0, [Vector3(-half, 0, 0), Vector3(half, 0, 0), Vector3(half, SCAN_TALL, 0), Vector3(-half, SCAN_TALL, 0)], width),
		_scan(line, 2, [Vector3(-half, 0.05, 0), Vector3(half, 0.05, 0), Vector3(half, 0.05, -SCAN_WAKE), Vector3(-half, 0.05, -SCAN_WAKE)], width),
		_scan(line, 1, [Vector3(-9, 0, 0), Vector3(9, 0, 0), Vector3(0.5, SAT_HEIGHT - 0.4, 0), Vector3(-0.5, SAT_HEIGHT - 0.4, 0)], 1.0)]
	var spill := AbilityFx.particles(line, {"tex": "spark", "col": RECON, "amount": 60, "life": 0.7, "speed": 2.4, "size": 0.09,
		"dir": Vector3.UP, "spread": 12.0, "world": true})
	spill.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	spill.emission_box_extents = Vector3(minf(half, 14.0), 0.05, 0.1)
	var tw := root.create_tween().set_parallel()
	tw.tween_property(sat, "position", dir + Vector3(0, SAT_HEIGHT, 0), secs)
	tw.tween_property(line, "position", dir, secs)
	tw.chain().tween_method(func(v: float) -> void:
		for m: ShaderMaterial in mats:
			m.set_shader_parameter("strength", v), 1.0, 0.0, 0.35)
	tw.parallel().tween_property(line, "scale:y", 0.05, 0.35)
	tw.parallel().tween_property(sat, "position", dir * 1.3 + Vector3(0, SKY * 2.0, 0), 1.2).set_ease(Tween.EASE_IN)
	return root


## One sheet of the scan: `at` is its corners, foot first, `along` how many
## meters its UV.x covers.
static func _scan(parent: Node3D, part: int, at: Array, along: float) -> ShaderMaterial:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var uv := [Vector2(0, 0), Vector2(along, 0), Vector2(along, 1), Vector2(0, 1)]
	for i in [0, 1, 2, 0, 2, 3]:
		st.set_uv(uv[i])
		st.set_uv2(Vector2(0, uv[i].y * SCAN_WAKE))
		st.add_vertex(at[i])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = SCAN_SHADER
	m.set_shader_parameter("color", RECON)
	m.set_shader_parameter("part", part)
	mi.material_override = m
	parent.add_child(mi)
	return m


## A revealed enemy: brackets of light locked on around the body and a scan
## ring running up and down it, for `secs`. Nothing at head height, where the
## name plate is.
static func reveal_mark(u, secs := 10.0) -> Node3D:
	if not AbilityFx.enabled():
		return null
	var root := AbilityFx.attach_root(u, secs)
	if root == null:
		return null
	var sc := AbilityFx._scale(u)
	NpcCue.marker(root, 1.3 * sc, Color(RECON, 0.8), 6, 0.05, 0.15)
	GearFx.tie(root)
	var frame := Upright.new()
	root.add_child(frame)
	var corner := StrandFx.sign_of("scan_corner", [Vector2(0, 0.42), Vector2(0, 0), Vector2(0.42, 0)], false)
	var glow := StrandFx.tint(RECON)
	var marks := []
	for i in 4:
		var x := -1.0 if i % 2 == 0 else 1.0
		var low := i < 2
		var way := Basis(Vector3.RIGHT, -0.6) * Basis.from_scale(Vector3(-x, 1.0 if low else -1.0, 1.0) * sc)
		marks.append([Transform3D(way, Vector3(x * 0.92, 0.32 if low else 1.95, 0.75 if low else -0.35) * sc), 0.0, 0.13])
	var lock := StrandFx.up(frame, corner, glow, marks, secs, {"taper": 0.0})
	var ring := StrandFx.up(frame, StrandFx.hoop(), glow, [[Transform3D(Basis.from_scale(Vector3.ONE * 0.85 * sc), Vector3.ZERO), 0.0, 0.13]], secs, {"taper": 0.0, "strength": 0.8})
	lock.create_tween().tween_property(lock, "scale", Vector3.ONE, 0.22).from(Vector3.ONE * 1.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	var tw := ring.create_tween().set_loops()
	tw.tween_property(ring, "position:y", 1.7 * sc, 0.8).from(0.1).set_trans(Tween.TRANS_SINE)
	tw.tween_property(ring, "position:y", 0.1, 0.8).set_trans(Tween.TRANS_SINE)
	return root


# ------------------------------------------------------------ rail strike

## The warning both teams see: a molten reticle decal under an NpcCue
## wind-up (a fill sweeping out to a toothed rim as the `secs` countdown runs
## out, motes drawn in from the edge) and a ring closing on the center.
static func rail_warn(pos: Vector3, radius := 5.0, secs := 2.5) -> Node3D:
	if not AbilityFx.enabled():
		return null
	var root := AbilityFx.spawn_root(Vector3(pos.x, 0.0, pos.z), secs + 0.05)
	if root == null:
		return null
	var decal := AbilityFx.ground_decal(root, Vector3.ZERO, _rec(Color(RAIL, 0.35), RAIL), radius, RAIL, "reticle")
	decal.set_shader_parameter("spin", 1.5)
	NpcCue.warning_disc(root, root.global_position, radius, RAIL, secs)
	var closing := _ring_mi(root, RAIL_CORE, radius, 0.05)
	var tw := root.create_tween().set_parallel()
	tw.tween_method(func(v: float) -> void: closing.set_shader_parameter("radius", v), 0.95, 0.05, secs)
	tw.tween_method(func(v: float) -> void: decal.set_shader_parameter("intensity", v), 0.6, 1.8, secs)
	# Targeting beams from orbit walk in from the rim and meet as the count runs
	# out, and loose deck plate starts to float.
	var spinner := Node3D.new()
	root.add_child(spinner)
	var beams: Array[RayFx.Rays] = []
	for i in 4:
		var a := TAU * i / 4.0
		var arm := Node3D.new()
		spinner.add_child(arm)
		var side := Vector3(sin(a), 0, cos(a))
		arm.position = side * radius * 0.92
		beams.append(RayFx.light(arm, RAIL_HOT, [RayFx.column(Vector3.ZERO, 0.34, SKY)], secs * 2.4, {"floor": 0.6, "flow": 10.0, "boil": 0.4, "tip": 0.2}))
		tw.tween_property(arm, "position", side * 0.12, secs).set_ease(Tween.EASE_IN)
	tw.tween_property(spinner, "rotation:y", 2.4, secs).set_ease(Tween.EASE_IN)
	tw.tween_method(func(v: float) -> void:
		for b in beams:
			b.power = v, 0.35, 1.3, secs).set_ease(Tween.EASE_IN)
	TossFx.fling(root, TossFx.shard(), Color("4A4C58"), RAIL, 12, Vector3(0, 0.1, 0), {"ring": radius * 0.5, "out": 0.25, "up": 0.9, "size": 0.24,
		"gravity": -0.5, "drag": 0.4, "spin": 2.0, "life": secs * 0.7, "delay": secs * 0.35, "heat": 0.7})
	AbilityFx.particles(root, {"tex": "spark", "col": RAIL, "amount": 24, "life": 0.9, "speed": 2.6, "size": 0.08,
		"ring": [radius * 0.15, radius * 0.9], "dir": Vector3.UP, "spread": 5.0})
	return root


## The strike: a white-hot beam from the sky, a flash and shock ring, debris,
## and a scorched ring that stays for `scorch_secs` (the 20% slow zone).
static func rail_hit(pos: Vector3, radius := 5.0, scorch_secs := 3.0) -> Node3D:
	if not AbilityFx.enabled():
		return null
	var root := AbilityFx.spawn_root(Vector3(pos.x, 0.0, pos.z), scorch_secs + 0.6)
	if root == null:
		return null
	# The beam, thick and boiling, and the thread of light it dies down to.
	RayFx.light(root, RAIL_HOT, [RayFx.column(Vector3.ZERO, radius * 1.15, SKY * 1.4)], 0.75, {"flow": 16.0, "floor": radius * 0.95, "tip": 0.15})
	RayFx.light(root, RAIL_HOT, [RayFx.column(Vector3.ZERO, radius * 0.3, SKY * 1.4, 0.1)], 1.2, {"flow": 22.0, "tip": 0.15})
	AbilityFx.flash(root, Vector3(0, 1.0, 0), RAIL_CORE, radius * 1.1, 0.2)
	StrandFx.up(root, StrandFx.hoop(), RAIL_HOT, [[Transform3D(Basis.from_scale(Vector3.ONE * radius * 0.98), Vector3(0, 0.15, 0)), 0.0, 0.5],
		[Transform3D(Basis.from_scale(Vector3.ONE * radius * 0.7), Vector3(0, 0.9, 0)), 0.06, 0.24]], 0.5, {"swell": Vector2(0.15, 1.0), "taper": 0.0})
	# Deck plating torn up around it, molten metal washing out between.
	RiseFx.up(root, RiseFx.slab(), Color("3A3438"), Color("FF8A1E"), RiseFx.ring(9, radius * 0.42, Vector3(1.25, 1.7, 1.0), 0.55, 0.02, 0.45) + RiseFx.ring(11, radius * 0.72, Vector3(1.0, 0.85, 0.9), 0.85, 0.06, 0.5, 0.3), 1.25, 1.5, 0.72)
	MoltenFx.wave(root, radius * 0.15, radius * 0.82, 0.7, 0.8)
	TossFx.fling(root, RiseFx.rock(), Color("3E3A42"), Color("FF7A14"), 14, Vector3(0, 0.4, 0), {"ring": radius * 0.3, "out": 5.5, "up": 7.5, "size": 0.42, "life": 1.2, "heat": 0.9})
	TossFx.fling(root, TossFx.shard(), Color("565A68"), Color("FFB040"), 12, Vector3(0, 0.6, 0), {"ring": radius * 0.2, "out": 7.0, "up": 6.0, "size": 0.45, "life": 1.0, "heat": 0.8})
	FlameFx.light(root, BURN, FlameFx.ring(10, radius * 0.38, 1.5, 3.0, 0.04) + FlameFx.ring(12, radius * 0.72, 1.1, 1.7, 0.1), 0.85)
	PuffFx.burst(root, Color("2C2624"), Color("8A7B6C"), PuffFx.ring(14, radius * 0.55, 1.7, 3.6, 0.5, 0.05) + PuffFx.ring(8, radius * 0.25, 2.0, 0.8, 3.2, 0.12), 1.5, 0.6)
	# What is left: a molten crust that cools while the area slows (cyan dots,
	# the game's sign for a slow), with small fires burning down in it.
	var scorch := AbilityFx.ground_decal(root, Vector3.ZERO, _rec(Color("FF6A10"), RAIL_CORE), radius, AbilityFx.SLOW_EDGE, "cracks")
	scorch.set_shader_parameter("rim_style", 2)
	var beds := []
	for i in 9:
		var a := TAU * (i + 0.5 * RiseFx.odd(i)) / 9.0
		beds.append([Vector3(sin(a), 0, cos(a)) * radius * (0.25 + 0.55 * RiseFx.odd(i * 3 + 1)), 0.85 + 0.4 * RiseFx.odd(i), 0.95 + 0.7 * RiseFx.odd(i * 5), 0.4 + 0.08 * i])
	FlameFx.light(root, BURN, beds, maxf(scorch_secs - 0.9, 0.5), Vector2.ZERO, false)
	AbilityFx.particles(root, {"tex": "dot", "col": RAIL, "amount": 26, "life": 1.3, "speed": 1.5, "size": 0.09,
		"ring": [radius * 0.1, radius * 0.85], "dir": Vector3.UP, "spread": 12.0})
	var cool := root.create_tween()
	cool.tween_method(func(v: float) -> void: scorch.set_shader_parameter("intensity", v), 2.2, 0.8, maxf(scorch_secs, 0.2))
	var tw := root.create_tween()
	tw.tween_interval(maxf(scorch_secs - 0.6, 0.0))
	tw.tween_method(func(v: float) -> void: scorch.set_shader_parameter("fade", v), 1.0, 0.0, 0.6)
	_shake(pos, 15.0, 0.35)
	return root


# ------------------------------------------------------------ supply pod

## The pod on the ground (SharedGear.supply_pod), its team beacon pulsing. A
## standing one also sends up a `beam` that shows from across the lane.
static func pod_model(team_col := POD, beam := true) -> Node3D:
	var n := SharedGear.supply_pod(team_col)
	n.name = "SupplyPod"
	n.scale = Vector3.ONE * 1.4
	var beacon := n.get_node("Beacon")
	var tw := beacon.create_tween().set_loops()
	tw.tween_property(beacon, "scale", Vector3.ONE * 0.34, 0.5)
	tw.tween_property(beacon, "scale", Vector3.ONE * 0.2, 0.5)
	if beam:
		NpcCue.marker(n, 1.5, Color(POD, 0.75), 6, 0.05, 0.15)
	AbilityFx.particles(n, {"tex": "dot", "col": POD, "amount": 10, "life": 1.4, "speed": 0.6, "size": 0.1,
		"ring": [0.9, 1.4], "dir": Vector3.UP, "spread": 10.0})
	if beam and AbilityFx.enabled():
		var ray := RayFx.light(n, StrandFx.tint(POD), [RayFx.column(Vector3(0, 1.3, 0), 0.5, 5.0)], GearFx.FOREVER, {"flow": -2.0, "tip": 0.9, "boil": 0.3})
		ray.power = 0.55
		StrandFx.up(n, StrandFx.hoop(), StrandFx.tint(POD), [[Transform3D(Basis.from_scale(Vector3.ONE * 1.05), Vector3(0, 0.35, 0)), 0.0, 0.10]], GearFx.FOREVER,
			{"spin": 1.4, "taper": 0.0, "beads": 3.0, "bead_speed": 0.0, "bead_power": 0.9})
	return n


## The fall: green flare smoke at the spot, a shadow that grows, and the pod
## dropping from the sky with a fire trail, landing exactly at `secs`.
static func pod_fall(pos: Vector3, secs := 2.0) -> Node3D:
	if not AbilityFx.enabled():
		return null
	var root := AbilityFx.spawn_root(Vector3(pos.x, 0.0, pos.z), secs + 0.1)
	if root == null:
		return null
	# Signal smoke pours off the spot and a beam marks it from far away.
	VentFx.open(root, Color("5E7A1E"), Color("DDF78A"), [[Vector3(0, 0.1, 0), Vector3(0.15, 1.7, -0.1), 0.8, 0.0], [Vector3(0.1, 0.1, 0.1), Vector3(-0.35, 1.2, 0.1), 0.6, 0.15]], secs * 0.85, 0.45, 5)
	RayFx.light(root, StrandFx.tint(POD), [RayFx.column(Vector3.ZERO, 0.55, SKY)], secs * 1.8, {"floor": 1.0, "flow": 8.0, "boil": 0.4})
	_shade(root, 1.5, secs)
	# The knockback zone's wind-up, filling out to its rim as the pod drops.
	NpcCue.warning_disc(root, root.global_position, 3.0, POD, secs)
	var pod := pod_model(POD, false)
	root.add_child(pod)
	pod.position = Vector3(0, SKY * 1.4, 0)
	# It comes down in its own fire: flames wrap the nose and stream off the top.
	var burn := [[Vector3(0, -0.1, 0), 2.4, 3.6, 0.0], [Vector3(0, 0.8, 0), 1.7, 3.4, 0.0]]
	for i in 6:
		var a := TAU * i / 6.0
		burn.append([Vector3(sin(a) * 0.7, 0.1, cos(a) * 0.7), 1.0, 2.0 + 0.7 * RiseFx.odd(i), 0.0])
	FlameFx.light(pod, BURN, burn, 60.0, Vector2.ZERO, false).mat.set_shader_parameter("speed", 2.0)
	AbilityFx.particles(pod, {"tex": "spark", "col": Color("FFB070"), "amount": 40, "life": 0.5, "speed": 4.0,
		"size": 0.1, "dir": Vector3.UP, "spread": 20.0, "world": true, "pos": Vector3(0, 1.0, 0), "sphere": 0.6})
	AbilityFx.particles(pod, {"tex": "smoke", "col": Color(0.24, 0.21, 0.2, 0.5), "add": false, "amount": 22, "life": 0.9, "speed": 0.8,
		"size": 0.9, "grow": 1.8, "dir": Vector3.UP, "spread": 25.0, "world": true, "pos": Vector3(0, 2.2, 0), "sphere": 0.4})
	var tw := root.create_tween()
	tw.tween_property(pod, "position", Vector3.ZERO, secs).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	return root


## Impact: dust ring, flash and a shock ring the size of the knockback zone.
static func pod_land(pos: Vector3, radius := 3.0) -> Node3D:
	if not AbilityFx.enabled():
		return null
	var root := AbilityFx.spawn_root(Vector3(pos.x, 0.0, pos.z), 1.8)
	if root == null:
		return null
	AbilityFx.flash(root, Vector3(0, 0.6, 0), POD, 2.0, 0.2)
	StrandFx.up(root, StrandFx.hoop(), StrandFx.tint(POD), [[Transform3D(Basis.from_scale(Vector3.ONE * radius), Vector3(0, 0.15, 0)), 0.0, 0.32]], 0.45, {"swell": Vector2(0.25, 1.0), "taper": 0.0})
	# The deck buckles under it and the last of its fire rolls out.
	RiseFx.up(root, RiseFx.slab(), Color("4A4C58"), Color("8E94A4"), RiseFx.ring(9, 1.35, Vector3(0.85, 0.75, 0.8), 0.7, 0.0, 0.5), 0.9, 0.1)
	FlameFx.light(root, BURN, FlameFx.ring(9, 1.1, 0.9, 1.5), 0.45)
	TossFx.fling(root, TossFx.shard(), Color("565A68"), RAIL, 12, Vector3(0, 0.3, 0), {"ring": 0.9, "out": 4.5, "up": 5.0, "size": 0.32, "life": 0.95, "heat": 0.6})
	_dust(root, 1.1, 1.3, radius * 1.6)
	_shake(pos, 15.0, 0.2)
	return root


## An ally takes their share: crates and light burst out of the pod.
static func pod_open(pod_node: Node3D) -> void:
	if not AbilityFx.enabled():
		return
	if pod_node == null or not is_instance_valid(pod_node) or not pod_node.is_inside_tree():
		return
	var p := pod_node.global_position
	var root := AbilityFx.spawn_root(Vector3(p.x, 0.0, p.z), 1.2)
	if root == null:
		return
	var glow := StrandFx.tint(POD)
	GearFx.crates(root, Color("7C8A3A"), Color("D9DEE6"), 5, Vector3(0, 1.6, 0), {"ring": 0.3, "out": 2.4, "up": 4.6, "size": 0.34, "life": 1.0, "heat": 0.15})
	RayFx.light(root, glow, [RayFx.column(Vector3(0, 0.6, 0), 1.7, 4.2)], 0.55, {"floor": 1.6, "flow": -9.0, "tip": 0.8})
	StrandFx.up(root, StrandFx.helix(1.5, 1.3), glow, [[Transform3D(Basis.from_scale(Vector3(1.1, 2.6, 1.1)), Vector3.ZERO), 0.0, 0.22],
		[Transform3D(Basis(Vector3.UP, PI) * Basis.from_scale(Vector3(1.1, 2.6, 1.1)), Vector3.ZERO), 0.0, 0.22]], 0.8, {"draw_time": 0.3, "spin": 2.0})
	AbilityFx.particles(root, {"tex": "plus", "col": POD, "amount": 14, "once": true, "life": 0.9, "speed": 2.5,
		"size": 0.22, "sphere": 0.4, "pos": Vector3(0, 1.2, 0), "dir": Vector3.UP, "spread": 50.0, "gravity": Vector3(0, -1, 0)})


## The pod is spent, broken or out of time: its shell falls apart in smoke.
static func pod_break(pos: Vector3) -> void:
	if not AbilityFx.enabled():
		return
	var root := AbilityFx.spawn_root(Vector3(pos.x, 0.0, pos.z), 1.8)
	if root == null:
		return
	AbilityFx.flash(root, Vector3(0, 0.9, 0), POD, 1.6, 0.18)
	TossFx.fling(root, RiseFx.plate(), PAINT, POD, 7, Vector3(0, 0.7, 0), {"ring": 0.6, "out": 3.4, "up": 4.6, "size": 0.75, "life": 1.15, "heat": 0.15, "spin": 6.0})
	TossFx.fling(root, TossFx.shard(), Color(TRIM), POD, 9, Vector3(0, 0.9, 0), {"ring": 0.4, "out": 4.2, "up": 4.8, "size": 0.32, "life": 0.95, "heat": 0.5})
	PuffFx.burst(root, Color("3C3B3E"), Color("A8A69E"), PuffFx.ring(10, 0.7, 1.1, 2.2, 0.5) + PuffFx.ring(5, 0.3, 1.1, 0.4, 2.0, 0.08), 1.1, 0.55)
	AbilityFx.particles(root, {"tex": "spark", "col": POD, "amount": 20, "once": true, "life": 0.5, "speed": 5.0, "size": 0.09,
		"pos": Vector3(0, 0.9, 0), "sphere": 0.4, "spread": 180.0, "gravity": Vector3(0, -8, 0)})


# ------------------------------------------------------------ siege walker

## The walker (visuals/siege_walker_model.gd) with smoke puffing from its
## exhausts. Team color only as light; the unit adds its team ring.
static func walker_model(team_col := WALKER) -> Node3D:
	var n := SiegeWalkerModel.build(team_col, _glow(WALKER))
	var body := n.get_node("Body")
	if Game.presentation:
		for side in [-1.0, 1.0]:
			var smoke := AbilityFx.particles(body, {"tex": "smoke", "col": Color(0.3, 0.3, 0.32, 0.5), "add": false, "amount": 5,
				"life": 1.4, "speed": 0.8, "size": 0.3, "grow": 1.6, "dir": Vector3(0, 1, -0.4), "spread": 15.0, "world": true})
			smoke.position = Vector3(side * 0.55, 0.5, -1.2)
	return n


## One stomp: alternates legs, bobs the body and puffs dust under the foot.
static func walker_step(model: Node3D) -> void:
	if not AbilityFx.enabled():
		return
	if model == null or not is_instance_valid(model) or not model.is_inside_tree():
		return
	var left: bool = not bool(model.get_meta("last_left", false))
	model.set_meta("last_left", left)
	var leg := model.get_node_or_null("LegL" if left else "LegR") as Node3D
	var body := model.get_node_or_null("Body") as Node3D
	if leg != null:
		var tw := leg.create_tween()
		tw.tween_property(leg, "rotation_degrees:x", -22.0, 0.18)
		tw.tween_property(leg, "rotation_degrees:x", 0.0, 0.14)
	if body != null:
		var tb := body.create_tween()
		tb.tween_property(body, "position:y", 2.42, 0.18)
		tb.tween_property(body, "position:y", 2.3, 0.1)
	var foot := model.global_position + model.global_basis.x * (-0.75 if left else 0.75)
	var root := AbilityFx.spawn_root(Vector3(foot.x, 0.0, foot.z), 1.0)
	if root != null:
		PuffFx.burst(root, Color(DUST[0]), Color(DUST[1]), PuffFx.ring(7, 0.45, 0.7, 1.7, 0.15), 0.7, 0.5)
		TossFx.fling(root, TossFx.shard(), Color("4A4C58"), WALKER, 4, Vector3(0, 0.1, 0), {"ring": 0.4, "out": 1.8, "up": 2.6, "size": 0.17, "life": 0.6, "heat": 0.1})


## One cannon shot: the barrel kicks back and returns, a flash and sparks
## at the muzzle, and a puff of smoke that drifts off.
static func walker_fire(model: Node3D) -> void:
	if not AbilityFx.enabled():
		return
	if model == null or not is_instance_valid(model) or not model.is_inside_tree():
		return
	var gun := model.get_node_or_null("Body/Cannon") as Node3D
	var body := model.get_node_or_null("Body") as Node3D
	if gun == null:
		return
	var rest := Vector3(0.6, 0.75, 1.0)
	gun.position = rest
	var tw := gun.create_tween()
	tw.tween_property(gun, "position", rest + Vector3(0, 0, -0.45), 0.06).set_ease(Tween.EASE_OUT)
	tw.tween_property(gun, "position", rest, 0.35).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_BACK)
	if body != null:
		var tb := body.create_tween()
		tb.tween_property(body, "rotation_degrees:x", -4.0, 0.06)
		tb.tween_property(body, "rotation_degrees:x", 0.0, 0.3)
	var muzzle := gun.get_node_or_null("Muzzle") as Node3D
	if muzzle == null:
		return
	var at := muzzle.global_position
	var root := AbilityFx.spawn_root(Vector3(at.x, 0.0, at.z), 1.4)
	if root == null:
		return
	var local := Vector3(0, at.y, 0)
	var fwd := model.global_basis.z.normalized()
	AbilityFx.flash(root, local, WALKER, 0.9, 0.12)
	var tongues := [[local, 0.95, 1.9, 0.0, fwd], [local, 0.6, 1.3, 0.02, (fwd + Vector3.UP * 0.3).normalized()], [local, 0.6, 1.1, 0.02, (fwd - Vector3.UP * 0.15).normalized()]]
	FlameFx.light(root, BURN, tongues, 0.24, Vector2.ZERO, false)
	StrandFx.up(root, StrandFx.hoop(), StrandFx.tint(WALKER), [[Transform3D(Basis(Quaternion(Vector3.UP, fwd)) * Basis.from_scale(Vector3.ONE * 0.8), local + fwd * 0.4), 0.0, 0.16]], 0.28, {"swell": Vector2(0.3, 1.0), "taper": 0.0})
	AbilityFx.particles(root, {"tex": "spark", "col": WALKER.lightened(0.3), "amount": 14, "once": true, "life": 0.35,
		"speed": 7.0, "size": 0.09, "pos": local, "dir": fwd, "spread": 20.0})
	PuffFx.burst(root, Color("3A3836"), Color("A39C92"), [[local, fwd * 2.8, 0.7, 0.03], [local, fwd * 1.8 + Vector3.UP * 0.7, 0.8, 0.05], [local, fwd * 1.1 + Vector3.UP * 1.2, 0.6, 0.08]], 0.9, 0.5)


## The walker's death: its model is left in `world` where it fell; the legs
## buckle, the body drops and tips forward, sparks and smoke pour off it,
## then it sinks away (the big-unit death, like the jungle bosses').
static func walker_death(model: Node3D, world: Node) -> void:
	if not AbilityFx.enabled():
		return
	if model == null or not is_instance_valid(model) or world == null or not is_instance_valid(world):
		return
	var xf := model.global_transform
	model.get_parent().remove_child(model)
	world.add_child(model)
	model.global_transform = xf
	for e in model.find_children("*", "CPUParticles3D", true, false):
		e.emitting = false
	var body := model.get_node_or_null("Body") as Node3D
	for leg_name in ["LegL", "LegR"]:
		var leg := model.get_node_or_null(leg_name) as Node3D
		if leg != null:
			var tl := leg.create_tween()
			tl.tween_property(leg, "rotation_degrees:x", -40.0 if leg_name == "LegL" else -28.0, 0.45).set_ease(Tween.EASE_IN)
	if body != null:
		var tb := body.create_tween().set_parallel()
		tb.tween_property(body, "position:y", 1.1, 0.55).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tb.tween_property(body, "rotation_degrees:x", 18.0, 0.6).set_ease(Tween.EASE_IN)
		tb.tween_property(body, "rotation_degrees:z", 9.0, 0.6).set_ease(Tween.EASE_IN)
	var tw := model.create_tween()
	tw.tween_interval(1.5)
	tw.tween_property(model, "position:y", model.position.y - 2.6, 1.1).set_ease(Tween.EASE_IN)
	tw.tween_callback(model.queue_free)
	var p := xf.origin
	var root := AbilityFx.spawn_root(Vector3(p.x, 0.0, p.z), 3.0)
	if root == null:
		return
	var up := Vector3(0, 1.8, 0)
	FlameFx.light(root, BURN, [[up, 1.3, 2.4, 0.05], [up + Vector3(0.5, -0.2, 0), 1.0, 1.7, 0.15], [up + Vector3(-0.5, -0.1, -0.2), 1.0, 1.9, 0.1]], 1.3)
	TossFx.fling(root, TossFx.shard(), Color(TRIM), WALKER, 14, up, {"ring": 0.7, "out": 4.0, "up": 4.6, "size": 0.42, "life": 1.1, "heat": 0.7})
	TossFx.fling(root, GearFx.cog(), Color("5A5F70"), WALKER, 5, up, {"ring": 0.4, "out": 3.0, "up": 5.2, "size": 0.26, "life": 1.1, "heat": 0.3})
	PuffFx.burst(root, Color("242326"), Color("7A746E"), PuffFx.ring(10, 0.9, 1.4, 2.4, 0.5, 0.45) + PuffFx.ring(6, 0.4, 1.5, 0.4, 2.4, 0.1), 1.6, 0.6)
	# Its reactor keeps smoking while it lies there.
	VentFx.open(root, Color("2A292C"), Color("8A847C"), [[up, Vector3(0.2, 2.2, -0.2), 1.0, 0.5]], 1.9, 0.5, 6)
	_shake(p, 15.0, 0.25)


## The drop: a dropship comes down over `pos`, lowers the walker on two cables,
## lands it at `secs`, then climbs away. Returns the root (the real walker unit
## is spawned by the game at `secs`).
static func walker_drop(pos: Vector3, secs := 2.5, team_col := WALKER) -> Node3D:
	if not AbilityFx.enabled():
		return null
	var root := AbilityFx.spawn_root(Vector3(pos.x, 0.0, pos.z), secs + 2.0)
	if root == null:
		return null
	var ship := DropshipModel.build(team_col)
	root.add_child(ship)
	for mouth: Node3D in ship.get_node("Engines").get_children():
		FlameFx.light(mouth, BURN, [[Vector3.ZERO, 1.0, 2.6, 0.0, Vector3.DOWN], [Vector3.ZERO, 0.6, 1.6, 0.0, Vector3.DOWN]], 60.0, Vector2.ZERO, false).mat.set_shader_parameter("speed", 2.2)
	var walker := walker_model(team_col)
	root.add_child(walker)
	var cables: Array = []
	for side in [-1.0, 1.0]:
		var c := MeshInstance3D.new()
		c.mesh = AbilityFx._cyl(0.04, 1.0)
		c.material_override = ArtDirection.trim_mat(Color("C8D2E6"))
		root.add_child(c)
		cables.append([c, side])
	_shade(root, 2.2, secs)
	# Where it lands: a wind-up in the walker amber, filling as it comes down.
	NpcCue.warning_disc(root, root.global_position, 2.2, WALKER, secs)
	# The engines blow the deck's dust out from under it.
	var wash := []
	for i in 10:
		var a := TAU * i / 10.0
		var side := Vector3(sin(a), 0, cos(a))
		wash.append([side * 1.7 + Vector3(0, 0.15, 0), side * 2.4 + Vector3(0, 0.25, 0), 0.9, secs * 0.4 + 0.03 * i])
	VentFx.open(root, Color(DUST[0]), Color(DUST[1]), wash, secs * 0.6 + 0.5, 0.35, 4)
	var hover := 9.0
	ship.position = Vector3(0, SKY + 12.0, -20.0)
	walker.position = ship.position + Vector3(0, -3.0, 0)
	var tw := root.create_tween()
	var arrive := secs * 0.45
	tw.tween_property(ship, "position", Vector3(0, hover, 0), arrive).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.parallel().tween_property(walker, "position", Vector3(0, hover - 3.0, 0), arrive).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(walker, "position", Vector3.ZERO, secs - arrive).set_ease(Tween.EASE_IN)
	var walker_ref: WeakRef = weakref(walker)
	var ship_ref: WeakRef = weakref(ship)
	var root_ref: WeakRef = weakref(root)
	tw.tween_callback(func() -> void:
		var w = walker_ref.get_ref()
		if w != null:
			w.queue_free()
		for c in cables:
			if is_instance_valid(c[0]):
				c[0].queue_free()
		var r = root_ref.get_ref()
		if r != null and r.is_inside_tree():
			pod_land_dust(r)
			_shake(r.global_position, 15.0, 0.2))
	tw.tween_property(ship, "position", Vector3(0, SKY + 14.0, 25.0), 1.6).set_ease(Tween.EASE_IN)
	var tc := root.create_tween()
	tc.tween_method(func(_v: float) -> void:
		var sh = ship_ref.get_ref()
		var wk = walker_ref.get_ref()
		if sh == null or wk == null:
			return
		for c in cables:
			var mi = c[0]
			if not is_instance_valid(mi):
				continue
			var top: Vector3 = sh.position + Vector3(c[1] * 0.55, -0.55, 0)
			var bot: Vector3 = wk.position + Vector3(c[1] * 0.6, 3.0, 0)
			if top.distance_to(bot) < 0.05:
				continue
			mi.position = (top + bot) * 0.5
			mi.basis = AbilityFx._basis_along(top - bot) * Basis.from_scale(Vector3(1, top.distance_to(bot), 1)), 0.0, 1.0, secs)
	return root


static func pod_land_dust(root: Node3D) -> void:
	StrandFx.up(root, StrandFx.hoop(), StrandFx.tint(WALKER), [[Transform3D(Basis.from_scale(Vector3.ONE * 2.4), Vector3(0, 0.15, 0)), 0.0, 0.3]], 0.45, {"swell": Vector2(0.4, 1.0), "taper": 0.0})
	RiseFx.up(root, RiseFx.slab(), Color("4A4C58"), Color("8E94A4"), RiseFx.ring(8, 1.6, Vector3(0.9, 0.7, 0.8), 0.75, 0.0, 0.5), 0.85, 0.1)
	TossFx.fling(root, TossFx.shard(), Color("565A68"), WALKER, 10, Vector3(0, 0.2, 0), {"ring": 1.2, "out": 3.6, "up": 4.2, "size": 0.3, "life": 0.9, "heat": 0.15})
	_dust(root, 1.4, 1.4, 4.2)


# ------------------------------------------------------------ helpers

## A small camera shake if the local player is within `range` of `pos`.
static func _shake(pos: Vector3, range: float, strength: float) -> void:
	var me = Game.player
	if me == null or not is_instance_valid(me) or not me.is_inside_tree():
		return
	if Vector2(me.global_position.x - pos.x, me.global_position.z - pos.z).length() > range:
		return
	EpochFx.shake(strength * 0.25, 0.3)
