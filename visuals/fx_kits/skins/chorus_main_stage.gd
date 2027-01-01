extends "res://visuals/fx_kits/chorus.gd"
## Main Stage (Chorus): the same music, played as a show. A spotlight finds the
## ally Uplink speeds up and stays on them, Patch Note spins a gold record over
## their head, Feedback is a square wave out of the speakers, and Broadcast
## turns every light on and lets the confetti fall. Presentation only.

const BEAM := preload("res://entities/models/skins/chorus_main_stage.gdshader")
const Sea := preload("res://visuals/fx_kits/skins/sea.gd")
const PINK := ["B81C8A", "FF62C8", "FFF0FA"]
const CYAN := ["1283C8", "5AE0FF", "F0FDFF"]
const GOLD := ["D98A10", "FFCF4A", "FFFBE8"]

static var _cone: CylinderMesh
static var _paper: QuadMesh
static var _disc: CylinderMesh


## A spotlight from above onto the feet of whatever `root` rides on, for `life`
## seconds. It swings in from the side before it settles.
func _spot(root: Node3D, glow: Array, r: float, life: float, high := 4.2, from := 1.6, power := 2.6) -> void:
	if _cone == null:
		_cone = CylinderMesh.new()
		_cone.top_radius = 0.045
		_cone.bottom_radius = 0.24
		_cone.height = 1.25
		_cone.radial_segments = 24
		_cone.rings = 1
		_cone.cap_top = false
		_cone.cap_bottom = false
	var mat := ShaderMaterial.new()
	mat.shader = BEAM
	mat.set_shader_parameter("tint", Color(glow[1]))
	mat.set_shader_parameter("power", 0.0)
	var foot := Node3D.new()
	root.add_child(foot)
	# The lamp hangs back from the camera, so the light falls toward it.
	var cone := AbilityFx._mesh(foot, _cone, mat, Vector3(0, high * 0.5, -high * 0.10), Vector3(-11, 0, 0))
	cone.scale = Vector3(r / 0.24, high / 1.25, r / 0.24)
	GrowFx.shine(foot, Color(glow[1]), r * 1.05, life, 0.9)
	StrandFx.up(foot, StrandFx.hoop(), glow, [[Transform3D(Basis.from_scale(Vector3(r, 1, r)), Vector3(0, 0.07, 0)), 0.0, 0.10]], life, {"taper": 0.0})
	foot.position = Vector3(from, 0, -from * 0.4)
	foot.create_tween().tween_property(foot, "position", Vector3.ZERO, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var tw := cone.create_tween()
	tw.tween_property(mat, "shader_parameter/power", power, 0.12)
	tw.tween_interval(maxf(life - 0.42, 0.05))
	tw.tween_property(mat, "shader_parameter/power", 0.0, 0.3)


## Paper that flutters down from `high` over a ring `r` wide.
func _confetti(root: Node3D, count: int, r: float, high: float, life: float, delay := 0.0) -> void:
	if _paper == null:
		_paper = QuadMesh.new()
		_paper.size = Vector2(1.0, 0.62)
	var tones := [PINK[1], CYAN[1], GOLD[1], "FFFFFF"]
	for i in 4:
		var c := Color(tones[i])
		SprayFx.burst(root, _paper, count / 4, Vector3(0, high, 0), r * (0.35 + 0.2 * i), 0.9, 2.2, 0.17, life,
				{"cold": c, "hot": c, "gravity": 4.6, "drag": 0.8, "tumble": 9.0, "glow": 0.55, "glint": 0.8, "cool": life}, Vector3.ZERO, delay + 0.05 * i)


## A gold record, playing over a head.
func _record(root: Node3D, at: Vector3, size: float, life: float) -> void:
	if _disc == null:
		_disc = CylinderMesh.new()
		_disc.top_radius = 0.5
		_disc.bottom_radius = 0.5
		_disc.height = 0.035
		_disc.radial_segments = 32
		_disc.rings = 1
	var lean := Node3D.new()
	lean.position = at
	lean.rotation_degrees = Vector3(34, 0, -10)
	root.add_child(lean)
	var spin := AbilityFx.Spin.new()
	spin.rate = 7.0
	lean.add_child(spin)
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color("FFC43A")
	gold.metallic = 0.55
	gold.roughness = 0.28
	gold.emission_enabled = true
	gold.emission = Color("E89A12")
	gold.emission_energy_multiplier = 0.45
	AbilityFx._mesh(spin, _disc, gold, Vector3.ZERO, Vector3.ZERO)
	var groove := DarkRelay.hull_mat(Color("A8700E"))
	for r in [0.42, 0.34, 0.27]:
		var ring := TorusMesh.new()
		ring.inner_radius = r - 0.008
		ring.outer_radius = r + 0.008
		ring.rings = 32
		ring.ring_segments = 4
		AbilityFx._mesh(spin, ring, groove, Vector3(0, 0.018, 0), Vector3.ZERO)
	var label := AbilityFx._mesh(spin, _disc, DarkRelay.glow_mat(Color(PINK[1]), 0.8), Vector3(0, 0.008, 0), Vector3.ZERO)
	label.scale = Vector3(0.36, 1.2, 0.36)
	# Two glints, so that it can be seen to turn.
	for s in [-1.0, 1.0]:
		var glint := AbilityFx._mesh(spin, AbilityFx._box(Vector3(0.06, 0.012, 0.24)), DarkRelay.glow_mat(Color("FFF6D8"), 1.0), Vector3(0, 0.022, 0.345 * s), Vector3.ZERO)
		glint.rotation.y = 0.0
	lean.scale = Vector3.ONE * 0.01
	var tw := lean.create_tween()
	tw.tween_property(lean, "scale", Vector3.ONE * size, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(lean, "position:y", at.y + 0.12, life)
	tw.tween_property(lean, "scale", Vector3.ONE * 0.01, 0.16).set_ease(Tween.EASE_IN)


## Lamps of the whole rig: beams that fan up from the stage and sweep.
func _rig(root: Node3D, count: int, sc: float, life: float) -> void:
	var spin := AbilityFx.Spin.new()
	spin.rate = 0.9
	root.add_child(spin)
	for k in 3:
		var rays := []
		for i in range(k, count, 3):
			var a := TAU * i / count
			var way := Vector3(cos(a), 0, sin(a))
			rays.append([way * 0.55 * sc + Vector3.UP * 0.2, (way * 1.5 + Vector3.UP * 3.8) * sc, 0.34 * sc, 0.05 * (i % 3)])
		RayFx.light(spin, [PINK, CYAN, GOLD][k], rays, life, {"tip": 0.9, "taper": -0.6, "flow": 3.0}).power = 0.55


func _sing(root: Node3D, glow: Array, count: int, r: float, high: float, size: float, life: float) -> void:
	_notes(root, glow, count, r, high, size, life)


## Dissonance keeps to this skin's own pink.
func sour() -> Array:
	return PINK


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	SkinKit.painting = null
	match rec.ground:
		"choir_link":
			_climb(root, CYAN, 3, 0.8 * sc, 1.9 * sc, 0.6)
			_climb(root, PINK, 2, 0.55 * sc, 2.1 * sc, 0.7)
		"stave":
			WaveFx.roll(root, GOLD, [[1.4 * sc, 0.55 * sc, 0.0]], 0.7, {"waves": 9.0, "swell": Vector2(0.4, 1.0)})
			_sing(root, GOLD, 3, 0.85 * sc, 1.2 * sc, 0.42 * sc, 0.85)
		"howlround":
			# Both stacks thump: the level bars jump.
			WaveFx.roll(root, PINK, [[1.35 * sc, 1.0 * sc, 0.0]], 0.45, {"bars": 22.0, "run": 6.0, "swell": Vector2(0.6, 1.0), "depth": 0.8})
			WaveFx.roll(root, CYAN, [[1.6 * sc, 0.6 * sc, 0.06]], 0.45, {"bars": 22.0, "run": -6.0, "swell": Vector2(0.6, 1.0), "depth": 0.8})
		"broadcast":
			WaveFx.roll(root, PINK, [[2.3 * sc, 1.9 * sc, 0.0]], 1.15, {"bars": 32.0, "waves": 7.0, "run": 3.0, "swell": Vector2(0.45, 1.0), "depth": 0.75})
			WaveFx.roll(root, CYAN, [[4.6 * sc, 0.8 * sc, 0.1]], 0.95, {"bars": 48.0, "run": -4.0, "swell": Vector2(0.2, 1.0), "depth": 0.7})
			_rig(root, 9, sc, 1.2)
			_confetti(root, 60, 2.2 * sc, 2.6 * sc, 1.5)
			_sing(root, GOLD, 6, 1.5 * sc, 1.5 * sc, 0.55 * sc, 1.15)
		_:
			var reach: float = rec.get("reach", 7.0)
			if rec.key.ends_with("damage_enemies"):
				# Dissonance: the bass drops, as far as it hurts.
				WaveFx.roll(root, PINK, [[reach, 1.25, 0.0], [reach * 0.8, 0.8, 0.08]], 0.6, {"harsh": 1.0, "waves": 24.0, "swell": Vector2(0.1, 1.0), "veil": 0.6})
				WaveFx.roll(root, PINK, [[1.0 * sc, 1.4 * sc, 0.0]], 0.4, {"bars": 18.0, "swell": Vector2(0.7, 1.0)})
			else:
				WaveFx.roll(root, CYAN, [[reach, 0.95, 0.0], [reach * 0.72, 0.6, 0.12]], 0.85, {"waves": 20.0, "swell": Vector2(0.1, 1.0), "veil": 0.6})
				_climb(root, CYAN, 2, 0.8 * sc, 1.6 * sc, 0.7)


func help(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> bool:
	SkinKit.painting = null
	match rec.ground:
		"choir_link":
			# aura() keeps the light on them.
			_sing(root, CYAN, 3, 0.85 * sc, 1.4 * sc, 0.4 * sc, 0.9)
		"stave":
			_record(root, Vector3(0, 3.05 * sc, 0), 1.15 * sc, 1.05)
			_sing(root, GOLD, 4, 0.9 * sc, 1.5 * sc, 0.45 * sc, 1.0)
			StrandFx.up(root, StrandFx.helix(1.6, 0.8), GOLD, [[Transform3D(Basis.from_scale(Vector3(0.85, 1.9, 0.85) * sc), Vector3(0, 0.1, 0)), 0.0, 0.16 * sc]], 0.9, {"spin": 4.0, "draw_time": 0.3, "beads": 5.0, "bead_speed": 2.0})
		"broadcast":
			_spot(root, GOLD, 0.95 * sc, 1.35, 4.2 * sc, 0.6, 1.8)
			_confetti(root, 40, 1.0 * sc, 2.4 * sc, 1.4)
			_sing(root, PINK, 4, 0.9 * sc, 1.5 * sc, 0.45 * sc, 1.0)
		_:
			StrandFx.up(root, StrandFx.hoop(), CYAN, [[Transform3D(Basis.from_scale(Vector3(0.95, 1, 0.95) * sc), Vector3(0, 0.12, 0)), 0.0, 0.16 * sc]], 0.7, {"climb": 1.8 * sc, "taper": 0.0})
	return true


## Uplink holds: the spotlight stays on the ally for as long as they are fast.
func aura(root: Node3D, _rec: Dictionary, life: float, sc: float) -> void:
	SkinKit.painting = null
	_spot(root, CYAN if RiseFx.odd(int(root.global_position.x)) > 0.5 else GOLD, 0.95 * sc, life, 4.2 * sc)


# -------------------------------------------------------------- square wave

## A square wave one unit long and one unit wide, lying on the deck along Z.
static func _square() -> ArrayMesh:
	if not _signs.has("stage_square"):
		var pts := []
		const TEETH := 5
		for i in TEETH:
			var z := -0.5 + float(i) / TEETH
			var side := 0.5 if i % 2 == 0 else -0.5
			for j in 4:
				pts.append(Vector3(side, 0, z + 0.004 + (1.0 / TEETH - 0.008) * j / 3.0))
			if i < TEETH - 1:
				for j in [0.25, 0.5, 0.75]:
					pts.append(Vector3(lerpf(side, -side, j), 0, z + 1.0 / TEETH))
		_signs["stage_square"] = StrandFx.strip(pts)
	return _signs["stage_square"]


static func _frame() -> ArrayMesh:
	return StrandFx.sign_of("stage_frame", [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)])


## Feedback: a square wave drags along behind a stack of square sound fronts.
func head(node: Node3D, _rec: Dictionary, w: float) -> void:
	SkinKit.painting = null
	for i in 2:
		StrandFx.up(node, _square(), [PINK, CYAN][i], [[Transform3D(Basis.from_scale(Vector3(w * (1.35 - 0.35 * i), 1, w * 4.2)), Vector3(0, 0.22 * i - 0.12, -w * (2.4 + 0.5 * i))), 0.0, 0.24 - 0.05 * i]],
				60.0, {"taper": 0.0, "beads": 4.0, "bead_speed": 3.0, "strength": 1.2})
	var fronts := []
	for i in 3:
		fronts.append([Transform3D(Basis.from_scale(Vector3(1, 1, 1) * w * (1.9 - 0.42 * i)), Vector3(0, 0, w * (0.25 - 0.55 * i))), 0.0, 0.17 - 0.03 * i])
	StrandFx.up(node, _frame(), PINK, fronts, 60.0, {"taper": 0.0, "strength": 1.2})
	node.add_child(AbilityFx.sprite(Color(1.6, 1.3, 1.6), w * 0.9, "dot", Vector3.ZERO))


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	SkinKit.painting = null
	if rec.ground != "howlround":
		return
	WaveFx.roll(root, PINK, [[1.25 * sc, 1.1 * sc, 0.0]], 0.5, {"bars": 20.0, "run": 6.0, "swell": Vector2(0.4, 1.0), "foot": -0.9 * sc, "depth": 0.8})
	var fronts := []
	for i in 3:
		fronts.append([StrandFx.facing(Vector3(0, 0.1, 0.2), (1.0 + 0.5 * i) * sc), 0.07 * i, 0.15])
	StrandFx.up(root, _frame(), CYAN, fronts, 0.45, {"taper": 0.0, "swell": Vector2(0.4, 1.0)})


## Basic attack: a note, as before, in the stage's own pink and cyan.
func bolt(node: Node3D, rec: Dictionary, u) -> void:
	SkinKit.painting = null
	var r := rec.duplicate()
	r["color"] = Color(PINK[1])
	super(node, r, u)


func loose(f: Node3D, _rec: Dictionary, _u) -> void:
	SkinKit.painting = null
	for i in 3:
		HandShots.hoop(f, [PINK, CYAN, GOLD][i], 0.3 + 0.16 * i, 0.3, 0.1 + 0.12 * i, 0.11, 0.04 * i)


func landed(root: Node3D, _rec: Dictionary, _u) -> void:
	SkinKit.painting = null
	HandShots.hoop(root, PINK, 0.4, 0.32, 0.0, 0.12)
	_notes(root, CYAN, 3, 0.36, 0.5, 0.32, 0.5)


# --------------------------------------------------------- leaving and dying

## The lights cut, one spotlight is left, and then that goes too.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	var rays := []
	for i in 6:
		var way := Vector3(cos(TAU * i / 6.0), 0, sin(TAU * i / 6.0))
		rays.append([way * 0.7 * sc, (way * 0.8 + Vector3.UP * 3.0) * sc, 0.3 * sc, 0.0])
	RayFx.light(root, PINK, rays, 0.22, {"tip": 0.9, "taper": -0.6})
	_spot(root, GOLD, 1.05 * sc, 1.25, 4.2 * sc, 0.0)
	_confetti(root, 24, 0.9 * sc, 2.2 * sc, 1.4)
	_sing(root, GOLD, 2, 0.5 * sc, 1.1 * sc, 0.42 * sc, 1.1)
	return true


## Power cut: the stacks spit sparks, and one speaker keeps buzzing.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	var gone: float = VoyagerMoments.BODY_GONE
	for i in 3:
		for s in [-1.0, 1.0]:
			MomentKit.later(root, 0.05 + 0.30 * i + 0.12 * maxf(s, 0.0), func() -> void:
				AbilityFx.particles(root, {"tex": "spark", "col": Color(GOLD[1]), "size": 0.16, "amount": 12, "life": 0.45, "pos": Vector3(0.62 * s, 0.9, 0.1) * sc,
					"dir": Vector3(s, 0.8, 0), "spread": 40.0, "speed": 3.2, "gravity": Vector3(0, -8, 0), "once": true}))
	MomentKit.later(root, gone + 0.25, func() -> void:
		PuffFx.burst(root, Color("4A4458"), Color("8C86A0"), PuffFx.ring(9, 0.6 * sc, 0.8 * sc, 1.6, 0.5), 0.9, 0.6)
		_confetti(root, 16, 0.4 * sc, 1.0 * sc, 1.3)
		# What is left of the left stack.
		var box := Node3D.new()
		root.add_child(box)
		box.position = Vector3(-0.35, 0.30, 0.2) * sc
		box.rotation_degrees = Vector3(-38, 18, 12)
		AbilityFx._mesh(box, AbilityFx._box(Vector3(0.62, 0.78, 0.5) * sc), DarkRelay.hull_mat(Color("241C36")), Vector3.ZERO, Vector3.ZERO)
		for y in [0.16, -0.18]:
			AbilityFx._mesh(box, Sea.plate((0.20 if y < 0.0 else 0.13) * sc, 0.05 * sc), DarkRelay.glow_mat(Color(PINK[1]) if y < 0.0 else Color("51496A"), 0.8), Vector3(0, y, 0.25) * sc, Vector3(90, 0, 0))
		var tw := box.create_tween()
		for i in 6:
			tw.tween_property(box, "position:y", 0.33 * sc, 0.04)
			tw.tween_property(box, "position:y", 0.30 * sc, 0.09)
		tw.tween_property(box, "scale", Vector3.ONE * 0.01, 0.2)
		var buzz := []
		for i in 5:
			buzz.append([Transform3D(Basis(Vector3.RIGHT, -0.66) * Basis.from_scale(Vector3.ONE * (0.7 + 0.12 * i) * sc), Vector3(-0.30, 0.55 + 0.08 * i, 0.55) * sc), 0.17 * i, 0.10])
		StrandFx.up(root, _frame(), CYAN, buzz, 0.4, {"taper": 0.0, "swell": Vector2(0.4, 1.0), "climb": 0.5}))
	return true
