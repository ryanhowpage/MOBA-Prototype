extends "res://visuals/fx_kits/lumen.gd"
## Lucky Goldfish (Lumen): bubbles, bowls and small gold fish. Glint is a soap
## bubble that pops into a flash, Nanite Mend sends fish swimming round the
## ally, Halo Field is a glass bowl with water in it, and Mass Reboot turns the
## deck to clear shallow water. Presentation only.

const Sea := preload("res://visuals/fx_kits/skins/sea.gd")
const GILT := ["D9780A", "FFB638", "FFF4D8"]
const AQUA := ["1480B4", "74DEFF", "FFFFFF"]
const WATER := [Color("0E6E9A"), Color("4CCBEE"), Color("F4FEFF")]
const SCALE := Color("FF7A0A")
const FIN := Color("FFDC8A")


func light() -> Array:
	return AQUA


func _tick_color() -> Color:
	return Color(GILT[1])


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	SkinKit.painting = null
	match rec.ground:
		"triage_glint":
			Sea.bubbles(root, Color(AQUA[1]), 8, 0.6 * sc, 1.6 * sc, 0.6)
		"nanite_mend":
			Sea.school(root, SCALE, FIN, 5, 1.0 * sc, 0.5 * sc, 0.7)
			Sea.splash(root, WATER, Vector3(0, 0.3, 0), 0.6 * sc, 10)
		"halo_field":
			Sea.bubbles(root, Color(AQUA[1]), 12, 0.9 * sc, 1.8 * sc, 0.8)
		"mass_reboot":
			# Straight up out of the water, and down again as rain.
			for i in 3:
				Sea.splash(root, WATER, Vector3(0, 0.2, 0), (1.1 + 0.35 * i) * sc, 16, 0.10 * i)
			TideFx.wave(root, WATER, 0.6 * sc, 2.6 * sc, 0.8 * sc, 0.8, {"swirl": 0.9, "thick": 0.7})
			Sea.school(root, SCALE, FIN, 8, 1.5 * sc, 0.68 * sc, 1.3, {"climb": 0.7, "high": 0.7, "laps": 0.9})
			RayFx.light(root, AQUA, [RayFx.column(Vector3(0, 0, -0.5) * sc, 0.9 * sc, 5.0)], 0.6, {"floor": 1.2 * sc}).power = 0.4
		_:
			# Triage: one ripple as far as it reaches.
			var reach: float = rec.get("reach", 6.0)
			StrandFx.up(root, StrandFx.hoop(), AQUA, [[Transform3D(Basis.from_scale(Vector3(reach, 1, reach)), Vector3(0, 0.08, 0)), 0.0, 0.16], [Transform3D(Basis.from_scale(Vector3(reach, 1, reach) * 0.8), Vector3(0, 0.08, 0)), 0.1, 0.10]],
					0.75, {"swell": Vector2(0.12, 1.0), "taper": 0.0, "strength": 0.7})
			Sea.bubbles(root, Color(AQUA[1]), 6, 0.7 * sc, 1.3 * sc, 0.6)


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	SkinKit.painting = null
	if rec.ground != "mass_reboot":
		return
	var a = AbilityFx._ability_of(u, "R")
	var r := float(ev.get("ally_radius", a.ally_radius if a != null else 12.0))
	Sea.pool(root, WATER, r, 1.55, {"spread": 0.7, "thick": 0.30, "ripples": r * 0.75})


## Plus signs that rise with the bubbles, so a heal still reads as one.
func _pluses(root: Node3D, sc: float, count: int, size: float, life: float) -> void:
	var signs := []
	for i in count:
		var a := TAU * (i + 0.3) / count
		var near := maxf(sin(a), 0.0)
		signs.append([StrandFx.facing(Vector3(cos(a) * 0.85, 0.7 + 0.7 * RiseFx.odd(i * 3 + 2) - 0.3 * near, sin(a) * 0.6) * sc, size * sc * (0.75 + 0.5 * RiseFx.odd(i * 5))), 0.08 * i, 0.15 * sc])
	StrandFx.up(root, _cross(), GILT, signs, life, {"climb": 1.0 * sc, "taper": 0.0, "swell": Vector2(0.4, 1.0)})


func help(root: Node3D, rec: Dictionary, sc: float, u, src) -> bool:
	SkinKit.painting = null
	var sent: bool = AbilityFx._ok(src) and src != u
	match rec.ground:
		"halo_field":
			var bowl := Sea.bowl(root, 1.18 * sc, 1.55)
			bowl.position.y = 0.02
			Sea.school(root, SCALE, FIN, 2, 0.8 * sc, 0.42 * sc, 1.35, {"high": 0.75 * sc, "deep": 0.3, "laps": 0.45})
			Sea.bubbles(root, Color(AQUA[1]), 7, 0.7 * sc, 1.3 * sc, 0.9, 0.12)
		"mass_reboot":
			Sea.school(root, SCALE, FIN, 6, 1.0 * sc, 0.58 * sc, 1.4, {"climb": 0.45, "high": 0.75 * sc})
			Sea.splash(root, WATER, Vector3(0, 0.15, 0), 1.0 * sc, 16, 0.18)
			_pluses(root, sc, 4, 0.5, 1.1)
			if sent:
				SwarmFx.fly(src.global_position, u, int(u.team), Sea.fish(), SCALE, FIN, 6, 0.72, 0.4, 0.95)
		"nanite_mend":
			Sea.school(root, SCALE, FIN, 4, 1.0 * sc, 0.5 * sc, 0.95, {"climb": 0.35, "high": 0.8 * sc, "laps": 0.6})
			Sea.bubbles(root, Color(AQUA[1]), 7, 0.8 * sc, 1.8 * sc, 0.9)
			_pluses(root, sc, 3, 0.5, 0.9)
			if sent:
				SwarmFx.fly(src.global_position, u, int(u.team), Sea.fish(), SCALE, FIN, 4, 0.6, 0.28, 0.5)
		_:
			Sea.school(root, SCALE, FIN, 3, 0.8 * sc, 0.42 * sc, 0.8)
			_pluses(root, sc, 1, 0.38, 0.7)
	return true


## Glint: a soap bubble that wobbles as it flies, small ones left behind it.
func head(node: Node3D, _rec: Dictionary, w: float) -> void:
	SkinKit.painting = null
	Sea.bubble(node, w * 0.92)
	node.add_child(AbilityFx.sprite(Color(0.5, 0.7, 0.8, 0.5), w * 0.5, "dot", Vector3.ZERO))
	var tail := Node3D.new()
	node.add_child(tail)
	for i in 3:
		var b := Sea.bubble(tail, w * (0.34 - 0.08 * i))
		b.position = Vector3(0.22 * w * (1.0 if i % 2 == 0 else -1.0), 0.1 * i, -w * (1.35 + 0.55 * i))
	WakeFx.after(node, 0.8, func(root: Node3D, _way: Vector3, _n: int) -> void:
		var p := Sea.bubbles(root, Color(AQUA[1]), 3, 0.2, 0.6, 0.6, 0.12)
		p.position.y += 0.7, 0.8)


func _pop(root: Node3D, at: Vector3, size: float) -> void:
	# The film tears into drops, and the light that was inside gets out.
	var rays := []
	for i in 8:
		var a := PI / 4.0 * i
		var way := Basis(Vector3.RIGHT, -0.6) * Vector3(cos(a), sin(a), 0)
		rays.append([at, way * size * (1.0 if i % 2 == 0 else 0.5), size * 0.2, 0.0])
	RayFx.light(root, AQUA, rays, 0.4, {"tip": 0.9, "taper": 0.8})
	AbilityFx.flash(root, at, Color(AQUA[1]), size * 0.9, 0.28)


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	SkinKit.painting = null
	if rec.ground != "triage_glint":
		return
	_pop(root, Vector3.ZERO, 1.8 * sc)
	Sea.splash(root, WATER, Vector3.ZERO, 0.9 * sc, 14)
	StrandFx.up(root, StrandFx.hoop(), AQUA, [[Transform3D(Basis.from_scale(Vector3.ONE * 1.3 * sc), Vector3(0, -0.5 * sc, 0)), 0.0, 0.2 * sc]], 0.5, {"swell": Vector2(0.2, 1.0), "taper": 0.0})
	Sea.bubbles(root, Color(AQUA[1]), 9, 0.7 * sc, 1.2 * sc, 0.7)


func beam_look(z: LumenKit.Beam, delta: float) -> void:
	SkinKit.painting = null
	super(z, delta)


func clock_look(z: LumenKit.Clock, delta: float) -> void:
	SkinKit.painting = null
	super(z, delta)


func moment(what: String, ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> void:
	SkinKit.painting = null
	super(what, ev, u, target, root, rec)
	match what:
		"bounce", "snap":
			_pop(root, Vector3(0, 1.0, 0), 0.9)
			Sea.splash(root, WATER, Vector3(0, 0.8, 0), 0.5, 8)
		"collapse", "reboot":
			Sea.splash(root, WATER, Vector3(0, 0.2, 0), 1.0, 14)


## Basic attack: a small bubble with a twinkle in it.
func bolt(node: Node3D, _rec: Dictionary, _u) -> void:
	SkinKit.painting = null
	Sea.bubble(node, 0.21, HandShots.FLIGHT)
	node.add_child(AbilityFx.sprite(Color(1.2, 1.5, 1.7, 0.9), 0.2, "dot", Vector3.ZERO))
	RayFx.light(node, AQUA, [[Vector3(0, 0, 0.1), Vector3(0, 0, -0.9), 0.22, 0.0]], HandShots.FLIGHT, {"foot": 0.1, "tip": 0.8, "taper": 0.8})
	Sea.bubble(node, 0.09, HandShots.FLIGHT).position = Vector3(0.1, 0.05, -0.42)
	Sea.bubble(node, 0.06, HandShots.FLIGHT).position = Vector3(-0.08, -0.03, -0.66)


func loose(f: Node3D, _rec: Dictionary, _u) -> void:
	SkinKit.painting = null
	HandShots.hoop(f, AQUA, 0.3, 0.22, 0.06)


func landed(root: Node3D, _rec: Dictionary, _u) -> void:
	SkinKit.painting = null
	_pop(root, Vector3.ZERO, 0.65)
	Sea.splash(root, WATER, Vector3.ZERO, 0.45, 7)


# --------------------------------------------------------- leaving and dying

## A plump goldfish of its own colors, for the ends of its story.
func _stand_in(at: Node3D, size: float) -> Node3D:
	var f := Node3D.new()
	at.add_child(f)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = SCALE
	mat.emission_enabled = true
	mat.emission = SCALE
	mat.emission_energy_multiplier = 0.35
	mat.roughness = 0.35
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var body := AbilityFx._mesh(f, Sea.fish(), mat, Vector3.ZERO, Vector3.ZERO)
	body.scale = Vector3(1.5, 1.25, 1.0) * size
	for s in [-1.0, 1.0]:
		AbilityFx._mesh(f, Sea.plate(0.085 * size, 0.03 * size), DarkRelay.hull_mat(Color("FFFFFF")), Vector3(0.20 * s, 0.07, 0.24) * size, Vector3(0, 0, 90))
		AbilityFx._mesh(f, Sea.plate(0.048 * size, 0.04 * size), DarkRelay.hull_mat(Color("15202E")), Vector3(0.205 * s, 0.07, 0.25) * size, Vector3(0, 0, 90))
	f.set_meta("mat", mat)
	return f


## The scoop that caught it (the model's own recall) whisks it out of view.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	Sea.pool(root, WATER, 1.5 * sc, 1.3, {"thick": 0.5, "spread": 0.2})
	Sea.splash(root, WATER, Vector3(0, 0.2, 0), 1.2 * sc, 20, 0.12)
	var scoop := Node3D.new()
	root.add_child(scoop)
	var hoop := TorusMesh.new()
	hoop.inner_radius = 0.5 * sc
	hoop.outer_radius = 0.58 * sc
	var pink := DarkRelay.hull_mat(Color("E23B5A"))
	AbilityFx._mesh(scoop, hoop, pink, Vector3.ZERO, Vector3.ZERO)
	AbilityFx._mesh(scoop, Sea.plate(0.53 * sc, 0.015), DarkRelay.hull_mat(Color("F4F8FA")), Vector3.ZERO, Vector3.ZERO)
	AbilityFx._mesh(scoop, AbilityFx._cyl(0.045 * sc, 1.1 * sc), pink, Vector3(1.08, 0.1, 0) * sc, Vector3(0, 0, 80))
	var fish := _stand_in(scoop, 1.15 * sc)
	fish.position = Vector3(0, 0.28 * sc, 0)
	fish.rotation_degrees = Vector3(0, 35, 78)
	fish.create_tween().set_loops(6).tween_property(fish, "rotation_degrees:y", 55.0, 0.09).from(20.0)
	scoop.position = Vector3(0.2, 1.3, 0.2) * sc
	scoop.rotation_degrees = Vector3(0, 115, 4)
	var tw := scoop.create_tween()
	tw.tween_property(scoop, "position", Vector3(0.6, 11.0, 0) * sc, 0.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	SprayFx.burst(root, MoltenFx.drop(), 12, Vector3(0, 1.2, 0) * sc, 0.5 * sc, 0.4, 0.6, 0.10 * sc, 0.9,
			{"cold": WATER[1], "hot": WATER[2], "gravity": 9.0, "splat": 1.0, "glow": 0.3, "cool": 0.8, "tumble": 0.0}, Vector3.ZERO, 0.1)
	return true


## It floats up, belly to the sky, then winks and fades.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	Sea.bubbles(root, Color(AQUA[1]), 10, 0.6 * sc, 1.8 * sc, 1.2)
	MomentKit.later(root, VoyagerMoments.BODY_GONE, func() -> void:
		Sea.pool(root, WATER, 1.3 * sc, 1.3, {"thick": 0.45, "spread": 0.25})
		var fish := _stand_in(root, 1.3 * sc)
		fish.position = Vector3(0, 0.45, 0) * sc
		fish.rotation_degrees = Vector3(0, 70, 165)
		var ball := Sea.bubble(fish, 0.85 * sc, 1.05)
		ball.scale = Vector3.ONE * 0.85 * sc
		var tw := fish.create_tween()
		tw.tween_property(fish, "position:y", 2.1 * sc, 1.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
		tw.parallel().tween_property(fish, "rotation_degrees:x", 12.0, 0.6).set_trans(Tween.TRANS_SINE)
		tw.parallel().tween_property(fish, "scale", Vector3.ONE * 0.01, 0.18).set_delay(1.05)
		MomentKit.later(root, 0.95, func() -> void: _pop(root, Vector3(0, 1.95, 0) * sc, 0.9 * sc)))
	return true
