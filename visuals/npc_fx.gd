class_name NpcFx
extends RefCounted
## Particle effects for creeps, jungle monsters and objectives: the idle
## particles each model carries (thruster motes, spores, embers...) and the
## one-shot hit and death bursts. Presentation only: nothing here touches the
## simulation.
##
## NpcModels adds the idle particles itself, so gameplay code only calls
## `hit()` and `death()`. Both spawn a self-freeing node under `parent` (use
## the unit's parent, so the burst outlives the unit).
##
## Effect ids match the models: "melee", "caster", "cannon", "minor_a",
## "minor_b", "minor_c", "major", "salvage", "salvage_last", "relay_beast",
## "relay_gate", "tower".

## Shared textures, generated once: a soft glow dot, a hard spark streak and a
## smoke puff. These are the particle "assets" every effect draws with.
static var _dot: Texture2D
static var _spark: Texture2D
static var _smoke: Texture2D


# ------------------------------------------------------------------ idle

## Idle particles for one model, added under `model` (built at radius 1.0, so
## they scale with it). `id` is an effect id; `c` its glow color.
static func add_idle(model: Node3D, id: String, c: Color) -> void:
	match id:
		"melee":
			_emit(model, {"pos": Vector3(0, 0.55, -0.1), "col": c, "amount": 14, "life": 0.7,
				"box": Vector3(0.3, 0.02, 0.3), "dir": Vector3.DOWN, "speed": 0.6, "size": 0.12, "world": true})
		"caster":
			_emit(model, {"pos": Vector3(0, 1.45, 0), "col": c.lightened(0.3), "amount": 18, "life": 0.6,
				"ring": [0.66, 0.76], "speed": 0.15, "size": 0.08, "tex": "spark", "spread": 180.0})
			_emit(model, {"pos": Vector3(0, 0.45, 0), "col": c, "amount": 10, "life": 0.6,
				"box": Vector3(0.1, 0.02, 0.1), "dir": Vector3.DOWN, "speed": 0.5, "size": 0.1, "world": true})
		"cannon":
			_emit(model, {"pos": Vector3(0, 0.95, -0.95), "col": Color(DarkRelay.HULL, 0.75), "amount": 10,
				"life": 1.4, "box": Vector3(0.35, 0.05, 0.05), "dir": Vector3(0, 1, -0.6), "speed": 0.6, "size": 0.35,
				"tex": "smoke", "add": false, "grow": 2.2, "world": true})
			_emit(model, {"pos": Vector3(0, 0.95, -0.9), "col": c, "amount": 6, "life": 0.5,
				"box": Vector3(0.35, 0.05, 0.05), "dir": Vector3(0, 1, -0.4), "speed": 1.2, "size": 0.06, "tex": "spark"})
		"minor_a":
			_emit(model, {"pos": Vector3(0, 0.95, -0.1), "col": c.lightened(0.3), "amount": 10, "life": 1.6,
				"box": Vector3(0.45, 0.1, 0.5), "dir": Vector3.UP, "speed": 0.35, "size": 0.09})
		"minor_b":
			_emit(model, {"pos": Vector3(0, 0.6, 0), "col": c.lightened(0.25), "amount": 16, "life": 2.4,
				"ring": [0.3, 0.55], "dir": Vector3.DOWN, "speed": 0.2, "size": 0.1, "gravity": Vector3(0, -0.15, 0), "world": true})
		"minor_c":
			_emit(model, {"pos": Vector3(0, 1.0, 0.5), "col": DarkRelay.SIGNAL.lerp(c, 0.4), "amount": 6, "life": 0.45,
				"box": Vector3(0.3, 0.2, 0.6), "dir": Vector3.UP, "speed": 1.5, "size": 0.05, "tex": "spark",
				"gravity": Vector3(0, -6, 0), "spread": 60.0, "explosive": 0.6})
		"major":
			_emit(model, {"pos": Vector3(0, 1.7, -0.3), "col": c.lightened(0.3), "amount": 22, "life": 2.0,
				"box": Vector3(0.7, 0.2, 0.9), "dir": Vector3.UP, "speed": 0.45, "size": 0.12})
			_emit(model, {"pos": Vector3(0, 0.05, 0), "col": Color(c.darkened(0.3), 0.5), "amount": 8, "life": 1.6,
				"ring": [0.8, 1.2], "dir": Vector3.UP, "speed": 0.15, "size": 0.45, "tex": "smoke", "add": false, "grow": 1.8})
		"salvage", "salvage_last":
			_emit(model, {"pos": Vector3(0, 0.08, 0), "col": Color(DarkRelay.HULL_EDGE, 0.5), "amount": 14,
				"life": 1.0, "ring": [0.3, 0.6], "radial": 2.0, "speed": 0.2, "size": 0.35, "tex": "smoke", "add": false, "grow": 2.0})
			if id == "salvage_last":
				_emit(model, {"pos": Vector3(0, 0.55, 0), "col": NpcModels.LOOT, "amount": 16, "life": 1.2,
					"box": Vector3(0.3, 0.05, 0.3), "dir": Vector3.DOWN, "speed": 0.4, "size": 0.07, "tex": "spark",
					"gravity": Vector3(0, -1.5, 0), "world": true})
		"relay_gate":
			# Motes drawn into the portal's heart, plus mist creeping over the dais.
			_emit(model, {"pos": Vector3(0, 3.1, 0), "col": NpcModels.RELAY, "amount": 40, "life": 1.4,
				"ring": [2.0, 2.1], "ring_axis": Vector3(0, 0, 1), "radial": -2.6, "speed": 0.0, "size": 0.12})
			_emit(model, {"pos": Vector3(0, 0.6, 0), "col": Color(DarkRelay.NEBULA, 0.45), "amount": 12, "life": 3.0,
				"ring": [1.4, 2.6], "speed": 0.1, "size": 0.9, "tex": "smoke", "grow": 1.6})
		"relay_beast":
			_emit(model, {"pos": Vector3(0, 2.2, -1.6), "col": c, "amount": 30, "life": 2.5,
				"box": Vector3(2.4, 0.1, 0.8), "dir": Vector3.DOWN, "speed": 0.15, "size": 0.1, "world": true,
				"gravity": Vector3(0, -0.1, 0)})
		"tower":
			_emit(model, {"pos": Vector3(0, 1.35, 0), "col": Color("FF7A3D"), "amount": 14, "life": 1.6,
				"box": Vector3(0.4, 0.05, 0.4), "dir": Vector3.UP, "speed": 0.7, "size": 0.06, "tex": "spark",
				"gravity": Vector3(0.2, 0.3, 0)})
			_emit(model, {"pos": Vector3(0, 1.4, 0), "col": Color(DarkRelay.HULL, 0.7), "amount": 8, "life": 3.0,
				"box": Vector3(0.3, 0.05, 0.3), "dir": Vector3.UP, "speed": 0.6, "size": 0.5, "tex": "smoke", "add": false, "grow": 3.0})
		"tower_recaptured":
			_emit(model, {"pos": Vector3(0, 0.35, 0), "col": c, "amount": 18, "life": 1.8,
				"ring": [1.3, 1.45], "dir": Vector3.UP, "speed": 0.6, "size": 0.07})


# ------------------------------------------------------------------ bursts

## A small spark burst where something was hit. `size` is the unit's radius.
static func hit(parent: Node, pos: Vector3, c: Color, size := 0.5) -> void:
	var p := _emit(null, {"col": c.lightened(0.35), "amount": 8, "life": 0.3, "sphere": 0.15, "speed": 3.0,
		"spread": 180.0, "size": 0.07, "tex": "spark", "gravity": Vector3(0, -5, 0), "once": true})
	_drop(parent, p, pos + Vector3(0, size * 1.6, 0), size)


## The death burst for effect `id` at `pos`, sized by the unit's `size` (its
## radius). Team units pass their team color; neutrals can pass NEBULA.
static func death(parent: Node, pos: Vector3, id: String, c: Color, size := 0.5) -> void:
	var root := Node3D.new()
	var flash_col := c.lightened(0.4)
	match id:
		"salvage_last":
			flash_col = NpcModels.LOOT
		"relay_gate", "relay_beast":
			flash_col = NpcModels.RELAY
	# Every death: a bright flash and a ring of glow.
	_emit(root, {"pos": Vector3(0, 1.0, 0), "col": flash_col, "amount": 1, "life": 0.4, "speed": 0.0,
		"size": 2.6, "grow_out": true, "once": true})
	_emit(root, {"pos": Vector3(0, 0.6, 0), "col": c, "amount": 32, "life": 0.55, "ring": [0.1, 0.2],
		"radial": 12.0, "speed": 0.0, "size": 0.12, "once": true})
	match id:
		"melee", "caster", "cannon":
			# Hull shards and team sparks.
			_emit(root, {"pos": Vector3(0, 1.0, 0), "col": c.darkened(0.2), "amount": 14, "life": 0.9,
				"sphere": 0.3, "speed": 4.5, "spread": 70.0, "dir": Vector3.UP, "size": 0.22, "tex": "shard",
				"gravity": Vector3(0, -12, 0), "once": true})
			_emit(root, {"pos": Vector3(0, 1.0, 0), "col": c, "amount": 18, "life": 0.6, "sphere": 0.2, "speed": 5.0,
				"spread": 180.0, "size": 0.07, "tex": "spark", "gravity": Vector3(0, -6, 0), "once": true})
			if id == "cannon":
				_emit(root, {"pos": Vector3(0, 0.8, 0), "col": Color(DarkRelay.HULL, 0.8), "amount": 10, "life": 1.5,
					"sphere": 0.5, "speed": 1.0, "spread": 180.0, "size": 0.7, "tex": "smoke", "add": false, "grow": 2.0, "once": true})
		"minor_a":
			# Crystal shards scatter and glint.
			_emit(root, {"pos": Vector3(0, 0.8, 0), "col": c.lightened(0.3), "amount": 16, "life": 0.9, "sphere": 0.3,
				"speed": 4.0, "spread": 80.0, "dir": Vector3.UP, "size": 0.14, "tex": "shard", "gravity": Vector3(0, -10, 0), "once": true})
		"minor_b":
			# The jelly pops into a cloud of slow spores.
			_emit(root, {"pos": Vector3(0, 1.3, 0), "col": c.lightened(0.3), "amount": 40, "life": 2.0, "sphere": 0.4,
				"speed": 1.2, "spread": 180.0, "size": 0.1, "gravity": Vector3(0, -0.3, 0), "damping": 1.0, "once": true})
		"minor_c":
			# Scrap bolts and a short electrical fizz.
			_emit(root, {"pos": Vector3(0, 0.8, 0), "col": c.darkened(0.1), "amount": 14, "life": 0.9,
				"sphere": 0.3, "speed": 3.5, "spread": 70.0, "dir": Vector3.UP, "size": 0.18, "tex": "shard",
				"gravity": Vector3(0, -12, 0), "once": true})
			_emit(root, {"pos": Vector3(0, 0.9, 0), "col": DarkRelay.SIGNAL, "amount": 20, "life": 0.4, "sphere": 0.4,
				"speed": 3.0, "spread": 180.0, "size": 0.05, "tex": "spark", "gravity": Vector3(0, -8, 0), "once": true})
		"major", "relay_beast":
			# A heavy crystal-and-dust eruption.
			_emit(root, {"pos": Vector3(0, 1.2, 0), "col": c.lightened(0.3), "amount": 36, "life": 1.3, "sphere": 0.6,
				"speed": 5.0, "spread": 75.0, "dir": Vector3.UP, "size": 0.2, "tex": "shard", "gravity": Vector3(0, -9, 0), "once": true})
			_emit(root, {"pos": Vector3(0, 0.3, 0), "col": Color(c.darkened(0.7), 0.7), "amount": 14, "life": 2.0, "ring": [0.6, 1.0],
				"radial": 2.5, "speed": 0.3, "size": 1.0, "tex": "smoke", "add": false, "grow": 2.0, "once": true})
		"salvage", "salvage_last":
			_emit(root, {"pos": Vector3(0, 1.6, 0), "col": c.darkened(0.1), "amount": 20, "life": 1.2,
				"sphere": 0.6, "speed": 4.0, "spread": 80.0, "dir": Vector3.UP, "size": 0.26, "tex": "shard",
				"gravity": Vector3(0, -10, 0), "once": true})
			if id == "salvage_last":
				# The payout: a fountain of gold glints.
				_emit(root, {"pos": Vector3(0, 1.2, 0), "col": NpcModels.LOOT, "amount": 50, "life": 1.4, "sphere": 0.3,
					"speed": 5.5, "spread": 35.0, "dir": Vector3.UP, "size": 0.1, "tex": "spark", "gravity": Vector3(0, -9, 0), "once": true})
		"tower":
			_emit(root, {"pos": Vector3(0, 1.5, 0), "col": Color(DarkRelay.HULL, 0.85), "amount": 20, "life": 2.5,
				"sphere": 1.0, "speed": 1.5, "spread": 180.0, "size": 1.2, "tex": "smoke", "add": false, "grow": 2.0, "once": true})
			_emit(root, {"pos": Vector3(0, 2.0, 0), "col": Color("FF7A3D"), "amount": 30, "life": 1.2, "sphere": 0.8,
				"speed": 5.0, "spread": 80.0, "dir": Vector3.UP, "size": 0.08, "tex": "spark", "gravity": Vector3(0, -8, 0), "once": true})
	_drop(parent, root, pos, size)


## A minion's shot leaving it at `pos`: a bright flash and a few sparks, and
## with `smoke` a short puff (the cannon's muzzle). `size` scales it.
static func muzzle(parent: Node, pos: Vector3, c: Color, size := 0.5, smoke := false) -> void:
	var root := Node3D.new()
	_emit(root, {"col": c.lightened(0.5), "amount": 1, "life": 0.14, "speed": 0.0,
		"size": 1.4, "grow_out": true, "once": true})
	_emit(root, {"col": c.lightened(0.3), "amount": 6, "life": 0.22, "sphere": 0.1, "speed": 3.5,
		"spread": 180.0, "size": 0.06, "tex": "spark", "gravity": Vector3(0, -4, 0), "once": true})
	if smoke:
		_emit(root, {"col": Color(DarkRelay.HULL.lightened(0.25), 0.7), "amount": 5, "life": 0.7, "sphere": 0.15,
			"speed": 0.6, "spread": 180.0, "size": 0.45, "tex": "smoke", "add": false, "grow": 2.2, "once": true})
	_drop(parent, root, pos, size)


# ------------------------------------------------------------------ helpers

## Adds `n` under `parent` at `pos`, scaled by `size`, and frees it once its
## longest particle has died.
static func _drop(parent: Node, n: Node3D, pos: Vector3, size: float) -> void:
	if parent == null or not parent.is_inside_tree():
		n.free()
		return
	parent.add_child(n)
	n.global_position = pos
	n.scale = Vector3.ONE * size
	var longest := 0.0
	for p in ([n] if n is CPUParticles3D else n.get_children()):
		if p is CPUParticles3D:
			longest = maxf(longest, p.lifetime)
	n.get_tree().create_timer(longest + 0.2, false).timeout.connect(n.queue_free)


## Builds one CPUParticles3D from a small spec dictionary and adds it under
## `parent` (if given). Keys: pos, col, amount, life, speed, size, dir, spread,
## gravity, box / sphere / ring [inner, outer] (+ ring_axis), radial, damping,
## tex ("dot", "spark", "smoke", "shard"), add (additive, default true), grow
## (end size multiple), grow_out (flash that grows and fades), world (leave a
## trail in world space), explosive, once.
static func _emit(parent: Node3D, s: Dictionary) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.position = s.get("pos", Vector3.ZERO)
	p.amount = s.get("amount", 8)
	p.lifetime = s.get("life", 1.0)
	p.one_shot = s.get("once", false)
	p.explosiveness = 1.0 if p.one_shot else s.get("explosive", 0.0)
	p.local_coords = not s.get("world", false)
	p.direction = s.get("dir", Vector3.UP)
	p.spread = s.get("spread", 20.0)
	p.gravity = s.get("gravity", Vector3.ZERO)
	p.initial_velocity_min = s.get("speed", 0.5) * 0.6
	p.initial_velocity_max = s.get("speed", 0.5)
	p.radial_accel_min = s.get("radial", 0.0)
	p.radial_accel_max = s.get("radial", 0.0)
	p.damping_min = s.get("damping", 0.0)
	p.damping_max = s.get("damping", 0.0)
	if s.has("box"):
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		p.emission_box_extents = s["box"]
	elif s.has("sphere"):
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		p.emission_sphere_radius = s["sphere"]
	elif s.has("ring"):
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		p.emission_ring_inner_radius = s["ring"][0]
		p.emission_ring_radius = s["ring"][1]
		p.emission_ring_height = 0.02
		p.emission_ring_axis = s.get("ring_axis", Vector3.UP)
	# Size over life: shrink to nothing, or grow (smoke, flashes).
	var curve := Curve.new()
	if s.get("grow_out", false):
		curve.add_point(Vector2(0, 0.3))
		curve.add_point(Vector2(1, 1.0))
	elif s.has("grow"):
		curve.max_value = s["grow"]
		curve.add_point(Vector2(0, 1.0))
		curve.add_point(Vector2(1, s["grow"]))
	else:
		curve.add_point(Vector2(0, 1.0))
		curve.add_point(Vector2(1, 0.0))
	p.scale_amount_curve = curve
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.0
	if s.get("tex", "dot") == "shard":
		p.angle_min = 0.0
		p.angle_max = 360.0
		p.angular_velocity_min = -540.0
		p.angular_velocity_max = 540.0
	# Color: full at birth, fading out.
	var col: Color = s.get("col", DarkRelay.SIGNAL)
	var ramp := Gradient.new()
	ramp.set_color(0, col)
	ramp.set_color(1, Color(col, 0.0))
	p.color_ramp = ramp
	var q := QuadMesh.new()
	var sz: float = s.get("size", 0.1)
	var stretch := {"spark": 3.0, "shard": 0.45}
	q.size = Vector2(sz, sz * stretch.get(s.get("tex", "dot"), 1.0))
	q.material = _mat(s.get("tex", "dot"), s.get("add", true))
	p.mesh = q
	# The dedicated server never draws: an emitter that never starts costs
	# nothing per frame (callers still get a node to place or free).
	p.emitting = Game.presentation
	if parent != null:
		parent.add_child(p)
	return p


static func _mat(tex: String, additive: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if additive:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.albedo_texture = _texture(tex)
	if additive:
		m.albedo_color = Color(1.6, 1.6, 1.6)  # pushes additive glow past the bloom threshold
	return m


static func _texture(kind: String) -> Texture2D:
	match kind:
		"spark":
			if _spark == null:
				_spark = _radial(Color(1, 1, 1), 0.0, 0.5, Vector2(0.5, 0.5), Vector2(0.5, 0.0))
			return _spark
		"smoke":
			if _smoke == null:
				_smoke = _radial(Color(1, 1, 1, 0.8), 0.15, 0.5, Vector2(0.5, 0.5), Vector2(1.0, 0.5))
			return _smoke
		"shard":
			return null
		_:
			if _dot == null:
				_dot = _radial(Color(1, 1, 1), 0.08, 0.5, Vector2(0.5, 0.5), Vector2(1.0, 0.5))
			return _dot


## A radial gradient texture: solid `c` out to `core`, fading to clear at `edge`.
static func _radial(c: Color, core: float, edge: float, from: Vector2, to: Vector2) -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, c)
	g.set_offset(0, core / edge * 0.5 if core > 0.0 else 0.0)
	g.set_color(1, Color(c, 0.0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = from
	t.fill_to = to
	t.width = 64
	t.height = 64
	return t
