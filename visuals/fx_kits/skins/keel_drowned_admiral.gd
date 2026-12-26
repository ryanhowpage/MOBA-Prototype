extends "res://visuals/fx_kits/keel.gd"
## Drowned Admiral (Keel): everything he orders comes up from the sea floor. A
## tentacle does the towing, a shell closes over whoever he braces, the anchor
## lands in a splash among barnacles, and his last line is held from the deck
## of a ghost ship. Presentation only.

const Sea := preload("res://visuals/fx_kits/skins/sea.gd")
const WATER := [Color("0A3E56"), Color("2FA6B6"), Color("E6FCFF")]
const HIDE := Color("12807C")
const BELLY := Color("35B8A6")
const CUP := Color("F0D8C6")
const GHOST := ["0F7A80", "7DF5E4", "F4FFFC"]
const SHELL_LOW := Color("1F7C86")
const SHELL_HIGH := Color("A6F0DC")


## Tentacles that burst out of the deck in a ring and curl in over it.
func _arms(root: Node3D, count: int, r: float, tall: float, life: float, delay := 0.0, turn := 0.0) -> void:
	var out := []
	for p: Array in GrowFx.ring(count, r, Vector3(tall * 0.95, tall, tall * 0.95), 0.0, delay, 0.45, turn):
		# They face the middle.
		p[0] = Transform3D(p[0].basis * Basis(Vector3.UP, PI), p[0].origin)
		p[2] = -0.10
		out.append(p)
	GrowFx.up(root, Sea.arm(), HIDE, CUP, out, life, {"sprout": 0.26, "shut": -0.5, "open_time": 0.45, "sway": 0.12, "rough": 0.3, "glow": 0.18})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	SkinKit.painting = null
	match rec.ground:
		"capstan":
			_arms(root, 5, 0.95 * sc, 1.05 * sc, 0.9)
			Sea.splash(root, WATER, Vector3(0, 0.2, 0), 0.8 * sc, 12)
		"bulwark":
			# He leaps to the ally at once: only the water stays behind.
			Sea.splash(root, WATER, Vector3(0, 0.2, 0), 1.3 * sc, 22)
		"anchor":
			_arms(root, 4, 0.85 * sc, 0.85 * sc, 0.6)
		"fleet":
			_arms(root, 6, 1.5 * sc, 1.25 * sc, 1.2, 0.12)
			TideFx.wave(root, WATER, 1.0 * sc, 3.4 * sc, 0.9 * sc, 0.95, {"swirl": 0.5, "thick": 0.7})
		_:
			_arms(root, 3, 0.8 * sc, 0.6 * sc, 0.7)


## Last Line: the ghost ship comes up under the team and goes down again.
func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	SkinKit.painting = null
	if rec.ground != "fleet":
		return
	var hull := Node3D.new()
	root.add_child(hull)
	var d := AbilityFx.aim_dir(ev, u)
	# Broadside to the camera, bow toward the side he looks to.
	hull.rotation.y = PI * 0.5 * (1.0 if d.x >= 0.0 else -1.0) + 0.22
	Sea.ship(hull, Color(GHOST[0]), Color(GHOST[1]), 1.55, 1.12)
	hull.position.y = -1.3
	var tw := hull.create_tween()
	tw.tween_property(hull, "position:y", 0.0, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.65)
	tw.tween_property(hull, "position:y", -1.0, 0.45).set_ease(Tween.EASE_IN)
	Sea.pool(root, WATER, 3.9, 1.5, {"thick": 0.34, "spread": 0.35})


## A scallop that closes over a body from both sides.
func _shell(root: Node3D, sc: float, life: float, tall := 2.0) -> void:
	var halves := []
	for s in [-1.0, 1.0]:
		halves.append([Transform3D(Basis(Vector3.UP, PI * 0.5 * s) * Basis.from_scale(Vector3(0.82, 1.0, 0.95) * tall * sc), Vector3(0.62 * s * sc, 0.02, 0)), 0.0, -0.30])
	GrowFx.up(root, Sea.scallop(), SHELL_LOW, SHELL_HIGH, halves, life, {"soft": true, "solid": 0.46, "sprout": 0.16, "shut": 0.95, "open_at": 0.10, "open_time": 0.24, "sway": 0.0, "glow": 0.45, "rough": 0.3})


func help(root: Node3D, rec: Dictionary, sc: float, u, src) -> bool:
	SkinKit.painting = null
	var tied: bool = AbilityFx._ok(src) and src != u
	match rec.ground:
		"capstan":
			if tied:
				Sea.reach(src, u, HIDE, BELLY, CUP, 1.0, sc)
			Sea.splash(root, WATER, Vector3(0, 0.2, 0), 0.9 * sc, 12)
		"bulwark":
			_shell(root, sc, 1.15)
			Sea.bubbles(root, Color(GHOST[1]), 9, 0.7 * sc, 1.8 * sc, 0.9)
		"fleet":
			if tied:
				# A rope of light from him to each of them.
				StrandFx.cord(src, u, 1.35, GHOST, ["1B5A60", "6FD8CC", "E8FFFA"], 0.34).sag = 0.35
			StrandFx.up(root, StrandFx.hoop(), GHOST, [[Transform3D(Basis.from_scale(Vector3.ONE * 0.9 * sc), Vector3(0, 0.75 * sc, 0)), 0.1, 0.2 * sc], [Transform3D(Basis.from_scale(Vector3.ONE * 0.8 * sc), Vector3(0, 0.95 * sc, 0)), 0.16, 0.12 * sc]],
					1.1, {"braid": 18.0, "taper": 0.0, "swell": Vector2(1.6, 1.0)})
			Sea.bubbles(root, Color(GHOST[1]), 8, 0.8 * sc, 1.8 * sc, 1.0)
		_:
			_arms(root, 4, 0.85 * sc, 0.7 * sc, 0.9)
			if tied:
				Sea.reach(src, u, HIDE, BELLY, CUP, 0.7, sc)
	return true


# ------------------------------------------------------------------ anchor

## His own anchor after years on the sea floor: barnacles and one tentacle.
static func _sunk(rec: Dictionary, r: float) -> Node3D:
	var a := _anchor(rec, r)
	var body: Node3D = a.get_child(0)
	var chalk := DarkRelay.hull_mat(Color("DCE6D6"))
	for p: Array in [[Vector3(0.10, 1.75, 0.10), 0.13, 40.0], [Vector3(-0.08, 1.30, 0.12), 0.10, -20.0], [Vector3(0.46, 2.18, 0.06), 0.12, 10.0], [Vector3(-0.40, 2.18, 0.05), 0.09, 25.0],
			[Vector3(0.10, 0.55, 0.16), 0.15, -35.0], [Vector3(-0.66, 0.62, 0.10), 0.13, 30.0], [Vector3(0.80, 0.78, 0.10), 0.12, -15.0], [Vector3(0.05, 0.95, 0.13), 0.08, 0.0]]:
		var m := AbilityFx._mesh(body, Sea.barnacle(), chalk, p[0], Vector3(62, 0, p[2]))
		m.scale = Vector3.ONE * float(p[1])
	# A tentacle wound up the shank.
	var hide := DarkRelay.hull_mat(HIDE.lightened(0.12))
	var ball := SphereMesh.new()
	ball.radial_segments = 8
	ball.rings = 4
	for i in 30:
		var t := i / 29.0
		var turn := t * TAU * 2.4
		var m := AbilityFx._mesh(body, ball, hide, Vector3(cos(turn) * 0.20, 0.45 + 1.45 * t, sin(turn) * 0.20), Vector3.ZERO)
		m.scale = Vector3.ONE * lerpf(0.19, 0.09, t)
	return a


## The anchor hangs over the spot, then falls for the last moment.
func warn(area, tel: Node3D, rec: Dictionary) -> void:
	SkinKit.painting = null
	if area.ability == null or area.ability.stun_duration <= 0.0:
		return
	var a := _sunk(rec, area.radius)
	tel.add_child(a)
	a.position = SPOT + Vector3(0, 5.2, 0)
	a.scale = Vector3.ONE * 0.01
	var wait := maxf(area.delay - 0.16, 0.05)
	var tw := a.create_tween()
	tw.tween_property(a, "scale", Vector3.ONE, minf(0.2, wait * 0.5)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(a, "position:y", 5.8, wait).set_ease(Tween.EASE_OUT)
	tw.tween_property(a, "position:y", 0.0, 0.15).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)


func land(area, root: Node3D, rec: Dictionary, mat: ShaderMaterial) -> void:
	SkinKit.painting = null
	var r: float = area.radius
	if AbilityFx.rim_for(area.ability)[1] == 0:
		# The outer shockwave only slows: the splash rolls out as far as it does.
		mat.set_shader_parameter("edge_color", AbilityFx.SLOW_EDGE)
		mat.set_shader_parameter("rim_style", 2)
		TideFx.wave(root, WATER, r * 0.42, r * 0.90, 0.75, 0.75, {"swirl": 0.3, "thick": 0.75})
		return
	var a := _sunk(rec, r)
	root.add_child(a)
	a.position = SPOT - Vector3(0, 0.28, 0)
	a.rotation = Vector3(-0.12, 0.45, 0.2)
	Sea.splash(root, WATER, SPOT + Vector3(0, 0.2, 0), 1.9, 26)
	Sea.pool(root, WATER, r * 0.94, 1.25, {"thick": 0.38, "spread": 0.16})
	# Barnacles take the whole floor inside the ring.
	var crust := []
	var n := clampi(int(r * r * 9.0), 20, 56)
	for i in n:
		var turn := i * 2.39996
		var far := r * 0.88 * sqrt((i + 0.6) / n)
		var big := 0.17 + 0.17 * RiseFx.odd(i * 7 + 1)
		crust.append([Transform3D(Basis(Vector3.UP, turn).rotated(Vector3.RIGHT, 0.25 * (RiseFx.odd(i) - 0.5)) * Basis.from_scale(Vector3(big, big * 1.05, big)), Vector3(cos(turn) * far, 0.0, sin(turn) * far)),
			0.05 + 0.16 * far / r + 0.05 * RiseFx.odd(i * 3), 0.0])
	GrowFx.up(root, Sea.barnacle(), Color("2C5A5C"), Color("D8E4CC"), crust, 1.0, {"sway": 0.0, "glow": 0.12, "rough": 0.8, "sprout": 0.14})
	var tw := a.create_tween()
	tw.tween_property(a, "position:y", 0.1, 0.07)
	tw.tween_property(a, "position:y", -0.2, 0.1)
	tw.tween_interval(0.7)
	tw.tween_property(a, "position:y", -3.4, 0.3).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)


# --------------------------------------------------------- leaving and dying

## His hat, for when it is all that is left: three turned-up sides and a crown.
func _tricorn(at: Node3D, sc: float) -> Node3D:
	var hat := Node3D.new()
	at.add_child(hat)
	var felt := StandardMaterial3D.new()
	felt.vertex_color_use_as_albedo = true
	felt.roughness = 0.7
	# The turned-up brim is seen from inside too.
	felt.cull_mode = BaseMaterial3D.CULL_DISABLED
	AbilityFx._mesh(hat, Sea.brim(), felt, Vector3.ZERO, Vector3.ZERO).scale = Vector3.ONE * 1.15 * sc
	var ball := SphereMesh.new()
	ball.radial_segments = 14
	ball.rings = 6
	var crown := AbilityFx._mesh(hat, ball, DarkRelay.hull_mat(Color("20405E")), Vector3(0, 0.04, 0) * sc, Vector3.ZERO)
	crown.scale = Vector3(0.60, 0.50, 0.60) * sc
	return hat


## The water rises to his hat, and then the hat sinks.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	TideFx.wave(root, WATER, 1.5 * sc, 0.7 * sc, 1.9 * sc, 0.62, {"swirl": 1.6, "thick": 0.8})
	Sea.pool(root, WATER, 1.7 * sc, 1.55, {"thick": 0.75, "spread": 0.3})
	var hat := _tricorn(root, sc)
	hat.position = Vector3(0, 1.75, 0) * sc
	var tw := hat.create_tween()
	tw.tween_property(hat, "position:y", 0.06 * sc, 0.42).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	hat.create_tween().tween_property(hat, "rotation:y", 1.4, 1.0)
	tw.tween_property(hat, "position:y", 0.14 * sc, 0.16).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(hat, "rotation:z", 0.28, 0.2)
	tw.tween_property(hat, "position:y", -0.6 * sc, 0.45).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	MomentKit.later(root, 0.42, func() -> void:
		Sea.splash(root, WATER, Vector3(0, 0.1, 0), 0.8 * sc, 14))
	MomentKit.later(root, 0.95, func() -> void:
		Sea.bubbles(root, Color(GHOST[1]), 10, 0.4 * sc, 0.8 * sc, 0.6))
	return true


## A small crab that waits a moment and then walks off sideways.
func _crab(root: Node3D, sc: float) -> void:
	var crab := Node3D.new()
	root.add_child(crab)
	crab.position = Vector3(0, 0.02, 0.35) * sc
	var shell := DarkRelay.hull_mat(Color("F0A030"))
	var dark := DarkRelay.hull_mat(Color("B86A18"))
	var ball := SphereMesh.new()
	ball.radial_segments = 12
	ball.rings = 6
	var hull := AbilityFx._mesh(crab, ball, shell, Vector3(0, 0.17, 0) * sc, Vector3.ZERO)
	hull.scale = Vector3(0.52, 0.24, 0.38) * sc
	var legs := []
	for s in [-1.0, 1.0]:
		for i in 3:
			var leg := Node3D.new()
			crab.add_child(leg)
			leg.position = Vector3(0.20 * s, 0.17, -0.10 + 0.10 * i) * sc
			AbilityFx._mesh(leg, AbilityFx._box(Vector3(0.22, 0.045, 0.05) * sc), dark, Vector3(0.09 * s, 0.0, 0) * sc, Vector3(0, 0, 18.0 * s))
			AbilityFx._mesh(leg, AbilityFx._box(Vector3(0.045, 0.18, 0.045) * sc), dark, Vector3(0.20 * s, -0.06, 0) * sc, Vector3(0, 0, 12.0 * s))
			legs.append(leg)
		var claw := AbilityFx._mesh(crab, ball, shell, Vector3(0.30 * s, 0.24, 0.20) * sc, Vector3(0, -25.0 * s, 0))
		claw.scale = Vector3(0.17, 0.13, 0.24) * sc
		AbilityFx._mesh(crab, AbilityFx._cyl(0.018 * sc, 0.12 * sc), dark, Vector3(0.07 * s, 0.31, 0.10) * sc, Vector3.ZERO)
		var eye := AbilityFx._mesh(crab, ball, DarkRelay.hull_mat(Color("10202A")), Vector3(0.07 * s, 0.38, 0.10) * sc, Vector3.ZERO)
		eye.scale = Vector3.ONE * 0.075 * sc
	for i in legs.size():
		legs[i].create_tween().set_loops(12).tween_property(legs[i], "rotation:y", 0.45, 0.10).from(-0.45).set_delay(0.03 * (i % 3))
	crab.scale = Vector3.ONE * 0.01
	var tw := crab.create_tween()
	tw.tween_property(crab, "scale", Vector3.ONE, 0.14).set_delay(0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.12)
	tw.tween_property(crab, "position:x", 2.1 * sc, 0.95)
	tw.parallel().tween_property(crab, "scale", Vector3.ONE * 0.01, 0.2).set_delay(0.78)


## The coat empties as seawater, and a small crab leaves.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	for i in 4:
		Sea.splash(root, WATER, Vector3(0, 0.9 - 0.15 * i, 0.1) * sc, 0.55 * sc, 9, 0.22 * i)
	Sea.pool(root, WATER, 1.75 * sc, VoyagerMoments.BODY_GONE + 1.45, {"thick": 0.5, "spread": 1.3})
	MomentKit.later(root, VoyagerMoments.BODY_GONE, func() -> void:
		Sea.splash(root, WATER, Vector3(0, 0.2, 0), 1.3 * sc, 22)
		Sea.bubbles(root, Color(GHOST[1]), 12, 0.9 * sc, 1.0 * sc, 1.0)
		_crab(root, sc))
	return true
