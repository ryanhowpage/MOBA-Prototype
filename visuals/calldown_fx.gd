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
##   pod_open(pod_node)              burst when an ally takes it / it breaks
##   walker_drop(pos, secs, team_col) dropship lowering the walker on cables
##   walker_model(team_col)          the Siege Walker body (a Node3D to parent)
##   walker_step(model)              one stomp: leg swing + dust puff
##   walker_fire(model)              cannon recoil, muzzle flash and smoke
##   walker_death(model, world)      the walker buckles, topples and burns out
##
## Rail warnings are meant to draw for BOTH teams, even in fog: callers skip
## the usual viewer_sees check for rail_warn (not for rail_hit's debris).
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
## Paint and trim of the calldown hardware (PropLook.GEAR).
const PAINT := NpcLook.STRUCTURE[0]
const TRIM := NpcLook.STRUCTURE[1]

## Height the dropship and strike beams start from.
const SKY := 18.0
## The recon satellite flies low enough to stay on screen over its scan line.
const SAT_HEIGHT := 9.0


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


# ------------------------------------------------------------ recon satellite

## A small satellite: body, two solar wings, a dish and a blinking light.
static func satellite_model() -> Node3D:
	var n := Node3D.new()
	n.name = "Satellite"
	AbilityFx._mesh(n, AbilityFx._box(Vector3(1.2, 1.2, 1.6)), _paint(0.04), Vector3.ZERO, Vector3.ZERO)
	AbilityFx._mesh(n, AbilityFx._box(Vector3(1.3, 0.2, 1.7)), _trim(0.04), Vector3(0, 0.3, 0), Vector3.ZERO)
	# Solar wings: dark cell panels in a trim frame, with a faint teal sheen.
	var cells := ArtDirection.trim_mat(Color("1E3A44"))
	cells.emission_enabled = true
	cells.emission = RECON.darkened(0.5)
	cells.emission_energy_multiplier = 0.4
	ArtDirection.add_ink(cells, 0.04)
	for side in [-1.0, 1.0]:
		AbilityFx._mesh(n, AbilityFx._box(Vector3(3.2, 0.06, 1.2)), cells, Vector3(side * 2.4, 0, 0), Vector3.ZERO)
		for k in 3:
			AbilityFx._mesh(n, AbilityFx._box(Vector3(0.05, 0.08, 1.22)), _trim(0.02), Vector3(side * (1.3 + k * 1.1), 0, 0), Vector3.ZERO)
		AbilityFx._mesh(n, AbilityFx._cyl(0.06, 0.8), _trim(), Vector3(side * 0.8, 0, 0), Vector3(0, 0, 90))
	var dish := CylinderMesh.new()
	dish.top_radius = 0.7
	dish.bottom_radius = 0.1
	dish.height = 0.3
	dish.radial_segments = 24
	AbilityFx._mesh(n, dish, PropLook.body(Color("C8D2E6"), 0.04), Vector3(0, -0.85, 0), Vector3.ZERO)
	PropLook.soften(n, NpcLook.STRUCTURE[2])
	var lamp := AbilityFx._mesh(n, SphereMesh.new(), _glow(RECON, ArtDirection.CORE_ENERGY), Vector3(0, 0.75, 0), Vector3.ZERO)
	lamp.scale = Vector3.ONE * 0.18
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
	# The scan line: a long thin glowing wall that slides along the ground.
	var line := MeshInstance3D.new()
	line.mesh = AbilityFx._box(Vector3(width, 1.4, 0.35))
	line.material_override = _glow(Color(RECON, 0.55), ArtDirection.GLOW_CAP)
	(line.material_override as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(line)
	line.position = Vector3(0, 0.7, 0)
	line.rotation = Vector3(0, yaw, 0)
	var tw := root.create_tween().set_parallel()
	tw.tween_property(sat, "position", dir + Vector3(0, SAT_HEIGHT, 0), secs)
	tw.tween_property(line, "position", dir + Vector3(0, 0.7, 0), secs)
	tw.chain().tween_property(line, "scale", Vector3(1, 0.01, 1), 0.3)
	tw.parallel().tween_property(sat, "position", dir * 1.3 + Vector3(0, SKY * 2.0, 0), 1.2).set_ease(Tween.EASE_IN)
	return root


## A cyan reticle spinning over a revealed enemy for `secs`.
static func reveal_mark(u, secs := 10.0) -> Node3D:
	if not AbilityFx.enabled():
		return null
	var root := AbilityFx.attach_root(u, secs)
	if root == null:
		return null
	var h := 2.6 * AbilityFx._scale(u)
	var s := AbilityFx.sprite(RECON, 1.5, "frame", Vector3(0, h, 0))
	root.add_child(s)
	NpcCue.marker(root, 1.3 * AbilityFx._scale(u), Color(RECON, 0.8), 6, 0.05, 0.15)
	var tw := s.create_tween().set_loops()
	tw.tween_property(s, "scale", Vector3.ONE * 1.25, 0.4)
	tw.tween_property(s, "scale", Vector3.ONE, 0.4)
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
	# Faint targeting light from the sky so it reads from across the screen.
	var lite := MeshInstance3D.new()
	lite.mesh = AbilityFx._cyl(0.08, SKY)
	var m := ShaderMaterial.new()
	m.shader = AbilityFx.BEAM_SHADER
	m.set_shader_parameter("color", RAIL)
	m.set_shader_parameter("alpha", 0.35)
	lite.material_override = m
	lite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lite.position = Vector3(0, SKY * 0.5, 0)
	root.add_child(lite)
	return root


## The strike: a white-hot beam from the sky, a flash and shock ring, debris,
## and a scorched ring that stays for `scorch_secs` (the 20% slow zone).
static func rail_hit(pos: Vector3, radius := 5.0, scorch_secs := 3.0) -> Node3D:
	if not AbilityFx.enabled():
		return null
	var root := AbilityFx.spawn_root(Vector3(pos.x, 0.0, pos.z), scorch_secs + 0.6)
	if root == null:
		return null
	AbilityFx.pillar(root, Vector3.ZERO, RAIL_CORE, SKY * 1.6, radius * 0.38, 0.45)
	AbilityFx.pillar(root, Vector3.ZERO, RAIL, SKY * 1.6, radius * 0.6, 0.7)
	AbilityFx.flash(root, Vector3(0, 1.0, 0), RAIL_CORE, radius * 1.4, 0.3)
	AbilityFx.nova(root, Vector3(0, 0.5, 0), RAIL, radius * 1.1, 0.5)
	AbilityFx.shock_ring(root, Vector3.ZERO, RAIL, radius * 1.5, 0.6, 0.12)
	AbilityFx.shock_ring(root, Vector3.ZERO, RAIL_CORE, radius, 0.35, 0.08)
	AbilityFx.particles(root, {"tex": "spark", "col": Color("FFC0A0"), "amount": 40, "once": true, "life": 0.7,
		"speed": 9.0, "size": 0.12, "gravity": Vector3(0, -9, 0), "sphere": 0.6, "spread": 70.0})
	AbilityFx.particles(root, {"tex": "smoke", "col": Color(0.25, 0.2, 0.2, 0.7), "add": false, "amount": 18,
		"once": true, "life": 1.6, "speed": 2.0, "size": 1.2, "grow": 2.5, "ring": [radius * 0.3, radius * 0.9]})
	var scorch := AbilityFx.ground_decal(root, Vector3.ZERO, _rec(SCORCH, RAIL), radius, RAIL.darkened(0.4), "cracks")
	var tw := root.create_tween()
	tw.tween_interval(maxf(scorch_secs - 0.6, 0.0))
	tw.tween_method(func(v: float) -> void: scorch.set_shader_parameter("fade", v), 1.0, 0.0, 0.6)
	_shake(pos, 15.0, 0.35)
	return root


# ------------------------------------------------------------ supply pod

## The pod on the ground: a ribbed crate with glowing green seams and a beacon.
static func pod_model(team_col := POD) -> Node3D:
	var n := Node3D.new()
	n.name = "SupplyPod"
	n.scale = Vector3.ONE * 1.4
	var body := CylinderMesh.new()
	body.top_radius = 0.55
	body.bottom_radius = 0.75
	body.height = 1.3
	body.radial_segments = 8
	AbilityFx._mesh(n, body, _paint(0.025), Vector3(0, 0.65, 0), Vector3.ZERO).set_meta("sharp", true)
	for y in [0.35, 0.75, 1.1]:
		var rib := CylinderMesh.new()
		rib.top_radius = 0.75 - y * 0.15
		rib.bottom_radius = rib.top_radius
		rib.height = 0.12
		rib.radial_segments = 8
		AbilityFx._mesh(n, rib, _trim(0.02), Vector3(0, y, 0), Vector3.ZERO).set_meta("sharp", true)
		var band := CylinderMesh.new()
		band.top_radius = 0.765 - y * 0.15
		band.bottom_radius = band.top_radius
		band.height = 0.04
		band.radial_segments = 8
		AbilityFx._mesh(n, band, _glow(POD), Vector3(0, y, 0), Vector3.ZERO).set_meta("sharp", true)
	var cap := CylinderMesh.new()
	cap.top_radius = 0.2
	cap.bottom_radius = 0.55
	cap.height = 0.3
	cap.radial_segments = 8
	AbilityFx._mesh(n, cap, _trim(0.02), Vector3(0, 1.45, 0), Vector3.ZERO).set_meta("sharp", true)
	# Four landing struts.
	for k in 4:
		var a := TAU * k / 4.0 + PI / 4.0
		AbilityFx._mesh(n, AbilityFx._box(Vector3(0.12, 0.5, 0.12)), _trim(0.02), Vector3(cos(a) * 0.7, 0.2, sin(a) * 0.7), Vector3(sin(a) * 20.0, 0, -cos(a) * 20.0))
	PropLook.soften(n, NpcLook.STRUCTURE[2])
	var beacon := AbilityFx._mesh(n, SphereMesh.new(), PropLook.team_light(team_col), Vector3(0, 1.7, 0), Vector3.ZERO)
	beacon.scale = Vector3.ONE * 0.22
	var tw := beacon.create_tween().set_loops()
	tw.tween_property(beacon, "scale", Vector3.ONE * 0.34, 0.5)
	tw.tween_property(beacon, "scale", Vector3.ONE * 0.2, 0.5)
	NpcCue.marker(n, 1.5, Color(POD, 0.75), 6, 0.05, 0.15)
	AbilityFx.particles(n, {"tex": "dot", "col": POD, "amount": 10, "life": 1.4, "speed": 0.6, "size": 0.1,
		"ring": [0.9, 1.4], "dir": Vector3.UP, "spread": 10.0})
	return n


## The fall: green flare smoke at the spot, a shadow that grows, and the pod
## dropping from the sky with a fire trail, landing exactly at `secs`.
static func pod_fall(pos: Vector3, secs := 2.0) -> Node3D:
	if not AbilityFx.enabled():
		return null
	var root := AbilityFx.spawn_root(Vector3(pos.x, 0.0, pos.z), secs + 0.1)
	if root == null:
		return null
	AbilityFx.particles(root, {"tex": "smoke", "col": Color(POD, 0.55), "add": false, "amount": 24, "life": 2.0,
		"speed": 1.6, "size": 0.7, "grow": 2.2, "dir": Vector3.UP, "spread": 12.0, "pos": Vector3(0, 0.2, 0)})
	var shadow := _ring_mi(root, Color(0, 0, 0, 0.6), 0.4, 0.9)
	# The knockback zone's wind-up, filling out to its rim as the pod drops.
	NpcCue.warning_disc(root, root.global_position, 3.0, POD, secs)
	var pod := pod_model()
	root.add_child(pod)
	pod.position = Vector3(0, SKY * 1.4, 0)
	AbilityFx.particles(pod, {"tex": "spark", "col": Color("FFB070"), "amount": 30, "life": 0.4, "speed": 4.0,
		"size": 0.1, "dir": Vector3.UP, "spread": 15.0, "world": true, "pos": Vector3(0, 1.8, 0)})
	var tw := root.create_tween().set_parallel()
	tw.tween_property(pod, "position", Vector3.ZERO, secs).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_method(func(v: float) -> void: shadow.set_shader_parameter("radius", v), 0.2, 0.95, secs)
	return root


## Impact: dust ring, flash and a shock ring the size of the knockback zone.
static func pod_land(pos: Vector3, radius := 3.0) -> Node3D:
	if not AbilityFx.enabled():
		return null
	var root := AbilityFx.spawn_root(Vector3(pos.x, 0.0, pos.z), 1.8)
	if root == null:
		return null
	AbilityFx.flash(root, Vector3(0, 0.6, 0), POD, 2.2, 0.25)
	AbilityFx.shock_ring(root, Vector3.ZERO, POD, radius, 0.45, 0.1)
	AbilityFx.particles(root, {"tex": "smoke", "col": Color(0.55, 0.5, 0.42, 0.7), "add": false, "amount": 20,
		"once": true, "life": 1.2, "speed": 4.0, "size": 0.8, "grow": 2.0, "ring": [0.6, 1.0],
		"dir": Vector3(0, 0.2, 1), "spread": 180.0, "damping": 4.0})
	_shake(pos, 15.0, 0.2)
	return root


## The pod taken by an ally (or broken): a green burst where it stood.
static func pod_open(pod_node: Node3D) -> void:
	if not AbilityFx.enabled():
		return
	if pod_node == null or not is_instance_valid(pod_node) or not pod_node.is_inside_tree():
		return
	var p := pod_node.global_position
	var root := AbilityFx.spawn_root(Vector3(p.x, 0.0, p.z), 1.2)
	if root == null:
		return
	AbilityFx.nova(root, Vector3(0, 0.8, 0), POD, 1.6, 0.4)
	AbilityFx.particles(root, {"tex": "plus", "col": POD, "amount": 14, "once": true, "life": 0.9, "speed": 2.5,
		"size": 0.22, "sphere": 0.4, "dir": Vector3.UP, "spread": 50.0, "gravity": Vector3(0, -1, 0)})


# ------------------------------------------------------------ siege walker

## The walker: a painted armored body with a team-colored visor and stripe,
## a turret with a siege cannon (named "Cannon", its tip "Muzzle"), vents that
## puff smoke, and two jointed legs (named "LegL"/"LegR" for walker_step).
## Team color only as light; the unit adds its team ring.
static func walker_model(team_col := WALKER) -> Node3D:
	var n := Node3D.new()
	n.name = "SiegeWalker"
	n.scale = Vector3.ONE * 1.3
	var paint := _paint(0.035)
	var trim := _trim(0.035)
	var body := Node3D.new()
	body.name = "Body"
	n.add_child(body)
	body.position = Vector3(0, 2.3, 0)
	AbilityFx._mesh(body, AbilityFx._box(Vector3(1.9, 1.0, 2.2)), paint, Vector3.ZERO, Vector3.ZERO)
	AbilityFx._mesh(body, AbilityFx._box(Vector3(2.0, 0.22, 2.3)), trim, Vector3(0, -0.42, 0), Vector3.ZERO)
	AbilityFx._mesh(body, AbilityFx._box(Vector3(1.6, 0.5, 1.6)), paint, Vector3(0, 0.7, -0.1), Vector3.ZERO)
	AbilityFx._mesh(body, AbilityFx._box(Vector3(1.3, 0.3, 0.2)), trim, Vector3(0, 0.15, 1.1), Vector3.ZERO)
	AbilityFx._mesh(body, AbilityFx._box(Vector3(1.1, 0.14, 0.08)), PropLook.team_light(team_col), Vector3(0, 0.15, 1.21), Vector3.ZERO).set_meta("sharp", true)
	AbilityFx._mesh(body, AbilityFx._box(Vector3(2.04, 0.08, 0.5)), PropLook.team_light(team_col), Vector3(0, -0.2, -0.5), Vector3.ZERO).set_meta("sharp", true)
	# Back vents.
	for side in [-1.0, 1.0]:
		AbilityFx._mesh(body, AbilityFx._box(Vector3(0.35, 0.3, 0.25)), trim, Vector3(side * 0.55, 0.3, -1.15), Vector3.ZERO)
	var gun := Node3D.new()
	gun.name = "Cannon"
	body.add_child(gun)
	gun.position = Vector3(0.6, 0.75, 1.0)
	AbilityFx._mesh(gun, AbilityFx._cyl(0.18, 1.8), trim, Vector3.ZERO, Vector3(90, 0, 0))
	AbilityFx._mesh(gun, AbilityFx._cyl(0.24, 0.3), paint, Vector3(0, 0, -0.55), Vector3(90, 0, 0))
	AbilityFx._mesh(gun, AbilityFx._cyl(0.23, 0.16), trim, Vector3(0, 0, 0.85), Vector3(90, 0, 0))
	var muzzle := AbilityFx._mesh(gun, AbilityFx._cyl(0.15, 0.04), _glow(WALKER), Vector3(0, 0, 0.94), Vector3(90, 0, 0))
	muzzle.name = "Muzzle"
	for side in [-1.0, 1.0]:
		var hip := Node3D.new()
		hip.name = "LegL" if side < 0.0 else "LegR"
		n.add_child(hip)
		hip.position = Vector3(side * 0.75, 1.9, 0)
		AbilityFx._mesh(hip, AbilityFx._box(Vector3(0.42, 0.42, 0.5)), trim, Vector3(0, 0, 0), Vector3.ZERO)
		AbilityFx._mesh(hip, AbilityFx._box(Vector3(0.32, 1.1, 0.4)), paint, Vector3(0, -0.5, 0.15), Vector3(-15, 0, 0))
		AbilityFx._mesh(hip, SphereMesh.new(), trim, Vector3(0, -1.05, 0.3), Vector3.ZERO).scale = Vector3.ONE * 0.3
		AbilityFx._mesh(hip, AbilityFx._box(Vector3(0.1, 0.1, 0.06)), PropLook.team_light(team_col), Vector3(0, -1.05, 0.46), Vector3.ZERO)
		AbilityFx._mesh(hip, AbilityFx._box(Vector3(0.26, 0.95, 0.3)), trim, Vector3(0, -1.5, 0.15), Vector3(20, 0, 0))
		AbilityFx._mesh(hip, AbilityFx._box(Vector3(0.6, 0.15, 0.9)), trim, Vector3(0, -1.85, 0.1), Vector3.ZERO)
	PropLook.soften(n, NpcLook.STRUCTURE[2])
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
		AbilityFx.particles(root, {"tex": "smoke", "col": Color(0.5, 0.46, 0.4, 0.6), "add": false, "amount": 6,
			"once": true, "life": 0.8, "speed": 1.4, "size": 0.5, "grow": 1.8, "sphere": 0.3, "spread": 180.0, "damping": 3.0})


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
	AbilityFx.flash(root, local, WALKER, 0.9, 0.15)
	AbilityFx.particles(root, {"tex": "spark", "col": WALKER.lightened(0.3), "amount": 10, "once": true, "life": 0.35,
		"speed": 6.0, "size": 0.1, "pos": local, "dir": fwd, "spread": 20.0})
	AbilityFx.particles(root, {"tex": "smoke", "col": Color(0.35, 0.34, 0.33, 0.6), "add": false, "amount": 6, "once": true,
		"life": 1.1, "speed": 1.2, "size": 0.5, "grow": 1.6, "pos": local, "dir": fwd + Vector3.UP * 0.5, "spread": 25.0, "damping": 1.5})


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
	AbilityFx.particles(root, {"tex": "spark", "col": WALKER, "amount": 24, "once": true, "life": 0.8, "speed": 5.0,
		"size": 0.1, "pos": Vector3(0, 2.4, 0), "sphere": 0.8, "spread": 180.0, "gravity": Vector3(0, -8, 0)})
	AbilityFx.particles(root, {"tex": "smoke", "col": Color(0.22, 0.21, 0.22, 0.65), "add": false, "amount": 14, "life": 1.6,
		"speed": 1.2, "size": 0.8, "grow": 1.6, "pos": Vector3(0, 1.6, 0), "sphere": 0.7, "dir": Vector3.UP, "spread": 25.0})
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
	var ship := Node3D.new()
	ship.name = "Dropship"
	root.add_child(ship)
	AbilityFx._mesh(ship, AbilityFx._box(Vector3(3.6, 0.9, 5.0)), _paint(0.05), Vector3.ZERO, Vector3.ZERO)
	AbilityFx._mesh(ship, AbilityFx._box(Vector3(7.0, 0.2, 1.6)), _trim(0.05), Vector3(0, 0.1, -0.6), Vector3.ZERO)
	AbilityFx._mesh(ship, AbilityFx._box(Vector3(2.4, 0.5, 1.4)), _trim(0.05), Vector3(0, 0.55, 1.2), Vector3.ZERO)
	for side in [-1.0, 1.0]:
		AbilityFx._mesh(ship, AbilityFx._cyl(0.45, 1.2), _trim(0.05), Vector3(side * 3.0, -0.2, -0.6), Vector3.ZERO)
		var jet := AbilityFx.particles(ship, {"tex": "spark", "col": Color("FFB070"), "amount": 24, "life": 0.35,
			"speed": 6.0, "size": 0.14, "dir": Vector3.DOWN, "spread": 10.0})
		jet.position = Vector3(side * 3.0, -0.9, -0.6)
	AbilityFx._mesh(ship, AbilityFx._box(Vector3(2.4, 0.12, 0.12)), PropLook.team_light(team_col), Vector3(0, -0.2, 2.5), Vector3.ZERO)
	PropLook.soften(ship, NpcLook.STRUCTURE[2])
	var walker := walker_model(team_col)
	root.add_child(walker)
	var cables: Array = []
	for side in [-1.0, 1.0]:
		var c := MeshInstance3D.new()
		c.mesh = AbilityFx._cyl(0.04, 1.0)
		c.material_override = ArtDirection.trim_mat(Color("C8D2E6"))
		root.add_child(c)
		cables.append([c, side])
	var dust := _ring_mi(root, Color(0, 0, 0, 0.45), 2.0, 0.9)
	# Where it lands: a wind-up in the walker amber, filling as it comes down.
	NpcCue.warning_disc(root, root.global_position, 2.2, WALKER, secs)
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
	dust.set_shader_parameter("alpha", 0.0)
	var tc := root.create_tween()
	tc.tween_method(func(v: float) -> void:
		dust.set_shader_parameter("alpha", v * 0.6)
		var sh = ship_ref.get_ref()
		var wk = walker_ref.get_ref()
		if sh == null or wk == null:
			return
		for c in cables:
			var mi = c[0]
			if not is_instance_valid(mi):
				continue
			var top: Vector3 = sh.position + Vector3(c[1] * 0.9, -0.4, 0)
			var bot: Vector3 = wk.position + Vector3(c[1] * 0.6, 3.0, 0)
			if top.distance_to(bot) < 0.05:
				continue
			mi.position = (top + bot) * 0.5
			mi.basis = AbilityFx._basis_along(top - bot) * Basis.from_scale(Vector3(1, top.distance_to(bot), 1)), 0.0, 1.0, secs)
	return root


static func pod_land_dust(root: Node3D) -> void:
	AbilityFx.shock_ring(root, Vector3.ZERO, WALKER, 3.5, 0.5, 0.1)
	AbilityFx.particles(root, {"tex": "smoke", "col": Color(0.55, 0.5, 0.42, 0.7), "add": false, "amount": 22,
		"once": true, "life": 1.3, "speed": 4.5, "size": 0.9, "grow": 2.0, "ring": [0.8, 1.3],
		"dir": Vector3(0, 0.2, 1), "spread": 180.0, "damping": 4.0})


# ------------------------------------------------------------ helpers

## A small camera shake if the local player is within `range` of `pos`.
static func _shake(pos: Vector3, range: float, strength: float) -> void:
	var me = Game.player
	if me == null or not is_instance_valid(me) or not me.is_inside_tree():
		return
	if Vector2(me.global_position.x - pos.x, me.global_position.z - pos.z).length() > range:
		return
	EpochFx.shake(strength * 0.25, 0.3)
