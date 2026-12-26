extends "res://visuals/fx_kits/keel.gd"
## Ghost Fleet (Keel): the fleet he lost answers him. Pale sails, green sea
## light and cannon smoke, with more masts and ships in every form.

const Harbor := preload("res://visuals/fx_kits/skins/harbor.gd")
const Sea := preload("res://visuals/fx_kits/skins/sea.gd")
const GHOST := ["0E6E5C", "8CFFD8", "F2FFFA"]
const BODY := Color("1C6E62")
const LIGHT := Color("A6FFE2")
const WATER := [Color("0B4A48"), Color("4FB8A4"), Color("EFFFF8")]
const SMOKE := [Color("46605A"), Color("DDEDE4")]
const CANVAS := [Color("5FAE9C"), Color("F2FFF8")]
const ROPE := ["5C5140", "CDBB92", "F2FFFA"]


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/keel_ghost_fleet.gdshader")


## Sails that fill in a ring round a body, open toward the camera.
func _sails(root: Node3D, count: int, r: float, tall: float, life: float, delay := 0.0) -> void:
	var out := []
	for i in count:
		var a := PI + (i - (count - 1) * 0.5) * minf(TAU * 0.72 / maxi(count - 1, 1), 1.1)
		out.append([Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3(tall * 0.9, tall, tall * 0.9)), Vector3(sin(a) * r, 0.12, cos(a) * r)), delay + 0.04 * i, 0.10])
	GrowFx.up(root, Harbor.sail(), CANVAS[0], CANVAS[1], out, life, {"soft": true, "solid": 0.42, "sprout": 0.18, "sway": 0.10, "glow": 0.35, "rough": 0.7})


func _mast(root: Node3D, at: Vector3, tall: float, life: float, lean := 0.0, delay := 0.0) -> void:
	var up := func() -> void:
		Harbor.ghost(root, Harbor.mast(), Transform3D(Basis(Vector3.BACK, lean) * Basis.from_scale(Vector3.ONE * tall / 3.4), at), BODY, LIGHT, life, tall * 0.7)
	if delay <= 0.0:
		up.call()
	else:
		MomentKit.later(root, delay, up)


## A gun going off at `at` toward `way`: a tongue of green fire in smoke.
func _gun(root: Node3D, at: Vector3, way: Vector3, size := 1.0, delay := 0.0) -> void:
	var puffs := []
	for i in 5:
		puffs.append([at + way * 0.12 * i * size, way * (2.6 - 0.35 * i) * size + Vector3(0, 0.25 + 0.12 * i, 0), (0.42 + 0.13 * i) * size, delay + 0.02 * i])
	PuffFx.burst(root, SMOKE[0], SMOKE[1], puffs, 0.95, 0.5, {"dense": 0.25, "grow": 2.0})
	RayFx.light(root, GHOST, [[at, way * 0.9 * size, 0.26 * size, delay]], 0.16, {"tip": 0.8, "taper": 0.6, "boil": 0.6})


func _mist(root: Node3D, r: float, size := 0.9, life := 1.1) -> void:
	Harbor.mist(root, Color("2E8C78"), Color("D6FFF0"), r, size, life)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	SkinKit.painting = null
	var f := Harbor.form(rec)
	_mist(root, 0.7 * sc, 0.8 * sc)
	match rec.ground:
		"capstan":
			# A hawser runs off the capstan round him.
			StrandFx.up(root, StrandFx.helix(2.2), ROPE, [[Transform3D(Basis.from_scale(Vector3(0.85, 1.0, 0.85) * sc), Vector3(0, 0.1, 0)), 0.0, 0.16]], 0.75, {"braid": 26.0, "draw_time": 0.25, "spin": 5.0, "taper": 0.2})
			_sails(root, f, 0.85 * sc, 1.3 * sc, 0.8)
		"bulwark":
			# He is off to the ally at once: only his wake and smoke stay.
			Sea.splash(root, WATER, Vector3(0, 0.15, 0), 0.9 * sc, 12)
			for i in 2 + 2 * f:
				var a := TAU * (i + 0.5) / (2 + 2 * f)
				_gun(root, Vector3(0, 0.4, 0), Vector3(sin(a), 0, cos(a)), 0.7 * sc, 0.02 * i)
		"anchor":
			_gun(root, Vector3(0, 1.4, 0) * sc, Vector3(0, 1, -0.35).normalized(), 0.8 * sc)
			if f > 1:
				_sails(root, f, 0.9 * sc, 1.2 * sc, 0.6)
		"fleet":
			_mist(root, 2.0 * sc, 1.0 * sc, 1.2)
			TideFx.wave(root, WATER, 0.8 * sc, 3.2 * sc, 0.7 * sc, 0.9, {"swirl": 0.4, "thick": 0.6})
		_:
			_sails(root, mini(f, 2), 0.8 * sc, 0.9 * sc, 0.7)


## Last Line: his ships come up behind him and fire a broadside. One, then
## two, then three of them.
func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	SkinKit.painting = null
	if rec.ground != "fleet":
		return
	var f := Harbor.form(rec)
	var s := 1.0 if AbilityFx.aim_dir(ev, u).x >= 0.0 else -1.0
	for i in f:
		var at: Vector3 = [Vector3(0, 0, -1.7), Vector3(-3.4 * s, 0, -0.4), Vector3(3.3 * s, 0, -2.6)][i]
		var size: float = [0.74, 0.48, 0.52][i]
		MomentKit.later(root, 0.01 + 0.14 * i, func() -> void:
			var hull := Node3D.new()
			root.add_child(hull)
			hull.position = at
			hull.rotation.y = PI * 0.5 * s + [0.10, -0.25, 0.30][i] * s
			Sea.ship(hull, BODY, LIGHT, 1.9, size)
			Harbor._surface(hull, 0.0, 1.5, 1.9)
			var drift := hull.create_tween()
			drift.tween_property(hull, "position:x", at.x + 0.7 * s, 1.9)
			Sea.splash(root, WATER, at, 0.9, 10)
			for g in 3:
				_gun(root, at + Vector3((g - 1) * 1.0 * size, 0.55 * size, 0.7 * size), Vector3(0.15 * (g - 1), 0.05, 1).normalized(), 0.8 * size, 0.45 + 0.09 * g))


## What reaches a friend: canvas closes round them, and a line holds them.
func help(root: Node3D, rec: Dictionary, sc: float, u, src) -> bool:
	SkinKit.painting = null
	var f := Harbor.form(rec)
	var tied: bool = AbilityFx._ok(src) and src != u
	_mist(root, 0.6 * sc, 0.7 * sc)
	match rec.ground:
		"capstan":
			if tied:
				StrandFx.cord(src, u, 0.95, GHOST, ROPE, 0.34).sag = 0.3
			_sails(root, 1 + f, 0.8 * sc, 1.35 * sc, 0.95)
		"bulwark":
			_sails(root, 3 + f, 0.88 * sc, 1.55 * sc, 1.2)
			StrandFx.up(root, StrandFx.hoop(), GHOST, [[Transform3D(Basis.from_scale(Vector3.ONE * 0.95 * sc), Vector3(0, 0.12, 0)), 0.0, 0.16]], 1.1, {"taper": 0.0, "beads": 6.0, "swell": Vector2(1.5, 1.0)})
			if f == 3:
				_mast(root, Vector3(0, 0, -0.75) * sc, 2.5 * sc, 1.2)
		"fleet":
			if tied:
				StrandFx.cord(src, u, 1.2, GHOST, ROPE, 0.28).sag = 0.35
			_mast(root, Vector3(0, 0, -0.6) * sc, (1.7 + 0.3 * f) * sc, 1.4, 0.0, 0.1)
		_:
			_sails(root, 1 + f, 0.78 * sc, 1.0 * sc, 0.9)
			if tied:
				StrandFx.cord(src, u, 0.6, GHOST, ROPE, 0.2).sag = 0.25
	return true


# ------------------------------------------------------------------ anchor

## His anchor as it is now, on the sea floor: see it through, lit by the sea.
static func _drowned(rec: Dictionary, r: float) -> Node3D:
	var a := _anchor(rec, r)
	var iron := SkinProps._ghost("5FD8B8", 0.62)
	var edge := SkinProps._ghost("E4FFF4", 0.75)
	for m in a.find_children("*", "MeshInstance3D", true, false):
		m.material_override = edge if m.mesh is PrismMesh or m.mesh is TorusMesh else iron
	return a


## The anchor hangs over the spot, then falls for the last moment.
func warn(area, tel: Node3D, rec: Dictionary) -> void:
	SkinKit.painting = null
	if area.ability == null or area.ability.stun_duration <= 0.0:
		return
	var a := _drowned(rec, area.radius)
	tel.add_child(a)
	StrandFx.up(a, StrandFx.line(), ROPE, [[Transform3D(Basis.from_scale(Vector3(1, 5, 1)), Vector3(0, 2.9, 0)), 0.0, 0.14]], area.delay + 0.3, {"braid": 30.0, "taper": 0.0})
	a.position = SPOT + Vector3(0, 5.2, 0)
	a.scale = Vector3.ONE * 0.01
	var wait := maxf(area.delay - 0.16, 0.05)
	var tw := a.create_tween()
	tw.tween_property(a, "scale", Vector3.ONE, minf(0.2, wait * 0.5)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(a, "position:y", 5.8, wait).set_ease(Tween.EASE_OUT)
	tw.tween_property(a, "position:y", 0.0, 0.15).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	Harbor.mist(tel, Color("2E8C78"), Color("D6FFF0"), area.radius * 0.6, 0.9, area.delay + 0.2, 0.2, 0.3)


func land(area, root: Node3D, rec: Dictionary, mat: ShaderMaterial) -> void:
	SkinKit.painting = null
	var r: float = area.radius
	var f := Harbor.form(rec)
	if AbilityFx.rim_for(area.ability)[1] == 0:
		# The outer shockwave only slows: a swell of green water as far as it goes.
		mat.set_shader_parameter("edge_color", AbilityFx.SLOW_EDGE)
		mat.set_shader_parameter("rim_style", 2)
		TideFx.wave(root, WATER, r * 0.42, r * 0.90, 0.7, 0.75, {"swirl": 0.3, "thick": 0.7})
		Harbor.mist(root, Color("2E8C78"), Color("D6FFF0"), r * 0.65, 1.1, 1.0, 0.25, 1.2, 12)
		return
	var a := _drowned(rec, r)
	root.add_child(a)
	a.position = SPOT - Vector3(0, 0.28, 0)
	a.rotation = Vector3(-0.12, 0.45, 0.2)
	Sea.splash(root, WATER, SPOT + Vector3(0, 0.2, 0), 1.8, 24)
	Sea.pool(root, WATER, r * 0.94, 1.3, {"thick": 0.42, "spread": 0.18})
	# Cannon smoke breaks out from under it.
	for i in 5 + f:
		var turn := TAU * i / (5 + f)
		_gun(root, Vector3(sin(turn), 0.3, cos(turn)) * r * 0.25, Vector3(sin(turn), 0.12, cos(turn)), clampf(r * 0.42, 0.5, 1.0), 0.03 * (i % 3))
	if f >= 2:
		# Sunken masts tilt up round it.
		for i in f:
			var x: float = [-0.62, 0.66, 0.05][i]
			_mast(root, Vector3(x * r, 0, (-0.45 if i < 2 else -0.72) * r), 1.9 + 0.35 * f, 1.05, -0.34 * signf(x) if i < 2 else 0.0, 0.04 * i)
	var tw := a.create_tween()
	tw.tween_property(a, "position:y", 0.1, 0.07)
	tw.tween_property(a, "position:y", -0.2, 0.1)
	tw.tween_interval(0.7)
	tw.tween_property(a, "position:y", -3.4, 0.3).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)


func hit(root: Node3D, _rec: Dictionary, sc: float, _u, _src) -> void:
	SkinKit.painting = null
	Sea.splash(root, WATER, Vector3.ZERO, 0.7 * sc, 9)


## Basic attack: a cutlass, with pistol smoke behind it in the later forms.
func swung(pivot: Node3D, rec: Dictionary, gap: float) -> bool:
	SkinKit.painting = null
	var f := Harbor.form(rec)
	var reach := clampf(gap - 0.1, 1.0, 2.0)
	SlashFx.cut(pivot, GHOST, 1.8, [[SlashFx.at(0.0, reach, 0.0, 0.35), 0.0, 1.0]], 0.28, {"swell": Vector2(0.85, 1.0), "body": 0.6})
	if f >= 2:
		_gun(pivot, Vector3(0.1, 0.0, reach * 0.35), Vector3.BACK, 0.42)
	if f == 3:
		SlashFx.cut(pivot, GHOST, 1.5, [[SlashFx.at(0.05, reach * 0.9, 0.0, -0.4), 0.05, -1.0]], 0.28, {"swell": Vector2(0.85, 1.0), "body": 0.4})
	return true


# ------------------------------------------------------- leaving and dying

## The ship that came for him is away: it slips off into the mist.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	var hull := Node3D.new()
	root.add_child(hull)
	hull.rotation.y = PI * 0.5
	Sea.ship(hull, BODY, LIGHT, 1.6, (0.34 + 0.05 * Harbor.form(rec)) * sc)
	var tw := hull.create_tween()
	tw.tween_property(hull, "position:x", 1.7 * sc, 1.6).set_ease(Tween.EASE_IN)
	Sea.pool(root, WATER, 1.4 * sc, 1.6, {"thick": 0.45, "spread": 0.35})
	Harbor.mist(root, Color("2E8C78"), Color("D6FFF0"), 0.7 * sc, 1.0 * sc, 1.6, 0.4, 0.8, 12)
	return true


## The sea takes the masts: one splash for each, then only bubbles.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	var f := Harbor.form(rec)
	Sea.pool(root, WATER, 1.6 * sc, VoyagerMoments.BODY_GONE + 1.4, {"thick": 0.5, "spread": 1.0})
	for i in f:
		Sea.splash(root, WATER, Vector3([0.0, 0.5, -0.5][i], 0.15, -0.3) * sc, 0.6 * sc, 9, 0.35 + 0.3 * i)
	Harbor.mist(root, Color("2E8C78"), Color("D6FFF0"), 0.8 * sc, 1.0 * sc, 1.8, 0.35, 0.4, 10, 0.2)
	# The ship's masts go under one at a time, the one with the flag last.
	for i in 3:
		_mast(root, Vector3([-0.75, 0.75, 0.0][i], 0.0, [-0.25, -0.25, -0.75][i]) * sc, [1.7, 1.7, 2.2][i] * sc, 1.35 + 0.6 * i, [0.08, -0.08, 0.0][i], 0.2)
	MomentKit.later(root, VoyagerMoments.BODY_GONE, func() -> void:
		Sea.splash(root, WATER, Vector3(0, 0.1, 0), 0.9 * sc, 14)
		Sea.bubbles(root, Color(GHOST[1]), 12, 0.7 * sc, 0.9 * sc, 1.0))
	return true
