extends "res://visuals/fx_kits/orrery.gd"
## Music Box Ballerina: pearls on satin ribbons where Orrery has worlds on
## brass rings, glitter and a few notes for starlight, and a music box that
## opens over everyone her ultimate reaches.

const SATIN := ["C8508C", "FFA6D4", "FFF0F8"]
const GILT := ["C08A3C", "FFDFA0", "FFF8E6"]
const PEARL := Color("FFF1F4")
const ROSE := Color("F2A0C4")
const GOLD := Color("E2B25E")

static var _mats := {}
static var _forms := {}


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/orrery_music_box.gdshader")


# --------------------------------------------------------------- materials

static func _mat(called: String) -> StandardMaterial3D:
	if not _mats.has(called):
		var m := StandardMaterial3D.new()
		match called:
			"pearl", "blush":
				m.albedo_color = PEARL if called == "pearl" else Color("FFC9DC")
				m.metallic = 0.2
				m.roughness = 0.16
				m.rim_enabled = true
				m.rim = 0.8
				m.emission_enabled = true
				m.emission = Color("FFC4DE")
				m.emission_energy_multiplier = 0.35
			"satin":
				m.albedo_color = ROSE
				m.roughness = 0.3
				m.metallic = 0.15
				m.cull_mode = BaseMaterial3D.CULL_DISABLED
				m.emission_enabled = true
				m.emission = Color("D8669E")
				m.emission_energy_multiplier = 0.35
			"gold":
				m.albedo_color = GOLD
				m.metallic = 0.7
				m.roughness = 0.28
				m.emission_enabled = true
				m.emission = Color("8A5A1C")
				m.emission_energy_multiplier = 0.5
			"mirror":
				m.albedo_color = Color("E6ECFF")
				m.metallic = 0.6
				m.roughness = 0.08
				m.emission_enabled = true
				m.emission = Color("FFE6F2")
				m.emission_energy_multiplier = 0.7
		_mats[called] = m
	return _mats[called]


## A loop of ribbon one unit in radius that ripples as it goes round.
static func _loop() -> ArrayMesh:
	if not _forms.has("loop"):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var n := 56
		var rim := func(i: int, side: float) -> Vector3:
			var a := TAU * i / n
			var lean := 0.5 * sin(a * 3.0)
			return Vector3(cos(a), 0.09 * sin(a * 4.0), sin(a)) * Vector3(1, 1, 1) + (Vector3(cos(a), 0, sin(a)) * sin(lean) + Vector3.UP * cos(lean)) * 0.075 * side
		for i in n:
			RiseFx._face(st, [rim.call(i, -1.0), rim.call(i, 1.0), rim.call(i + 1, 1.0), rim.call(i + 1, -1.0)])
		_forms["loop"] = st.commit()
	return _forms["loop"]


static func _cylinder(top: float, foot: float, tall: float) -> CylinderMesh:
	var key := "%.2f %.2f %.2f" % [top, foot, tall]
	if not _forms.has(key):
		var c := CylinderMesh.new()
		c.top_radius = top
		c.bottom_radius = foot
		c.height = tall
		c.radial_segments = 28
		c.rings = 1
		_forms[key] = c
	return _forms[key]


func _pearl(parent: Node3D, at: Vector3, r: float, blush := false) -> MeshInstance3D:
	var mi := AbilityFx._mesh(parent, _ball(), _mat("blush" if blush else "pearl"), at, Vector3.ZERO)
	mi.scale = Vector3.ONE * r
	return mi


## A few notes that float up off the tune.
func _notes(root: Node3D, count: int, at: Vector3, r: float, delay := 0.0) -> void:
	var was := SkinKit.painting
	SkinKit.painting = null
	TossFx.fling(root, MomentKit.mesh("note"), Color("E88AB8"), Color("FFE6B0"), count, at, {"size": 0.3, "out": 0.9, "up": 1.9, "gravity": 0.9, "drag": 1.6, "spin": 1.2, "ring": r, "life": 1.1, "heat": 0.7, "metal": 0.0, "delay": delay})
	SkinKit.painting = was


# ------------------------------------------------------------------ pieces

## Her planets are pearls, each in a gold ring with the team's light on it.
func model(thing: String, team_col: Color, _rec: Dictionary) -> Node3D:
	if thing != "planet":
		return null
	var root := Node3D.new()
	_pearl(root, Vector3.ZERO, 0.2)
	var hoop := AbilityFx._mesh(root, _torus(0.16), DarkRelay.glow_mat(team_col, ArtDirection.TEAM_ENERGY), Vector3.ZERO, Vector3(20, 0, 14))
	hoop.scale = Vector3.ONE * 0.245
	var band := AbilityFx._mesh(root, _loop(), _mat("satin"), Vector3.ZERO, Vector3(-30, 0, -24))
	band.scale = Vector3.ONE * 0.34
	for s: float in [-1.0, 1.0]:
		AbilityFx._mesh(root, _ball(), _mat("gold"), Vector3(0, 0.21 * s, 0), Vector3.ZERO).scale = Vector3.ONE * 0.045
	return root


## Loops of ribbon instead of brass rings, a pearl running on each.
func _machine(root: Node3D, at: Vector3, r: float, count: int, life: float, swell: Vector2, rate := 4.0) -> void:
	var hub := Node3D.new()
	hub.position = at
	hub.scale = Vector3.ONE * swell.x
	root.add_child(hub)
	for i in count:
		var tilt := Node3D.new()
		tilt.rotation = Vector3(0.35 + 0.75 * i, 1.1 * i, 0.25 - 0.5 * i)
		hub.add_child(tilt)
		var spin := Turn.new()
		spin.rate = rate * 0.8 * (1.0 if i % 2 == 0 else -0.8)
		tilt.add_child(spin)
		var far := r * (1.0 - 0.13 * i)
		AbilityFx._mesh(spin, _loop(), _mat("satin" if i % 2 == 0 else "gold"), Vector3.ZERO, Vector3.ZERO).scale = Vector3(far, far * (1.3 if i % 2 == 0 else 0.5), far)
		StrandFx.up(spin, StrandFx.hoop(), SATIN if i % 2 == 0 else GILT, [[Transform3D(Basis.from_scale(Vector3.ONE * far * 1.04), Vector3.ZERO), 0.0, 0.12]], life, {"taper": 0.0, "beads": 6.0, "bead_speed": 0.8, "bead_power": 1.6, "strength": 0.6})
		_pearl(spin, Vector3(far, 0, 0), (0.12 + 0.03 * (i % 2)) * maxf(r, 0.8), i % 2 == 1)
	var tw := hub.create_tween()
	tw.tween_property(hub, "scale", Vector3.ONE * swell.y, minf(0.32, life * 0.4)).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.tween_interval(maxf(life - 0.32 - 0.2, 0.0))
	tw.tween_property(hub, "scale", Vector3.ONE * 0.02, 0.2).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	tw.tween_callback(hub.queue_free)


## A string of pearls, going round so fast that it leaves a pink line.
func _track(root: Node3D, r: float, high: float, life: float, rate: float) -> void:
	super(root, r, high, life, rate)
	var spin := AbilityFx.Spin.new()
	spin.rate = rate * 0.5
	spin.position = Vector3(0, high, 0)
	root.add_child(spin)
	for i in 9:
		var a := TAU * i / 9.0
		_pearl(spin, Vector3(sin(a) * r, 0, cos(a) * r), 0.075 if i % 3 else 0.12, i % 3 == 0)
	var tw := spin.create_tween()
	tw.tween_interval(maxf(life - 0.2, 0.05))
	tw.tween_property(spin, "scale", Vector3.ONE * 0.05, 0.2)
	tw.tween_callback(spin.queue_free)


func _stars(root: Node3D, r: float, count: int) -> void:
	super(root, r, count)
	_notes(root, 3 + count / 12, Vector3(0, 1.3, 0), r * 0.7)


## A round box `r` wide that turns up at `at`, throws its lid open, lets three
## pearls out and shuts again.
class Box extends Node3D:
	var kit
	var r := 0.5
	var drop := 1.6
	var spread := 0.9
	var _lid: Node3D
	var _pearls: Array = []
	var _t := 0.0

	func _ready() -> void:
		AbilityFx._mesh(self, kit._cylinder(1.0, 0.9, 0.5), kit._mat("satin"), Vector3.ZERO, Vector3.ZERO)
		for y: float in [-0.25, 0.25]:
			AbilityFx._mesh(self, kit._torus(0.12), kit._mat("gold"), Vector3(0, y, 0), Vector3.ZERO).scale = Vector3(0.96 + 0.2 * y, 0.9, 0.96 + 0.2 * y)
		AbilityFx._mesh(self, kit._cylinder(0.9, 0.9, 0.06), kit._mat("mirror"), Vector3(0, 0.23, 0), Vector3.ZERO)
		for i in 8:
			var a := TAU * i / 8.0
			AbilityFx._mesh(self, kit._ball(), kit._mat("pearl"), Vector3(sin(a), 0, cos(a)) * 0.97, Vector3.ZERO).scale = Vector3.ONE * 0.09
		_lid = Node3D.new()
		_lid.position = Vector3(0, 0.28, -0.95)
		add_child(_lid)
		AbilityFx._mesh(_lid, kit._cylinder(0.8, 1.0, 0.2), kit._mat("satin"), Vector3(0, 0.1, 0.95), Vector3.ZERO)
		AbilityFx._mesh(_lid, kit._torus(0.12), kit._mat("gold"), Vector3(0, 0.02, 0.95), Vector3.ZERO)
		AbilityFx._mesh(_lid, kit._cylinder(0.86, 0.86, 0.02), kit._mat("mirror"), Vector3(0, -0.02, 0.95), Vector3.ZERO)
		AbilityFx._mesh(_lid, kit._ball(), kit._mat("pearl"), Vector3(0, 0.28, 0.95), Vector3.ZERO).scale = Vector3.ONE * 0.16
		for i in 3:
			var p: Node3D = kit._pearl(get_parent(), Vector3.ZERO, 0.16, i == 1)
			p.visible = false
			_pearls.append(p)
		scale = Vector3.ONE * 0.02

	func _process(delta: float) -> void:
		_t += delta
		var in_ := clampf(_t / 0.14, 0.0, 1.0)
		var out := clampf((_t - 0.95) / 0.2, 0.0, 1.0)
		scale = Vector3.ONE * r * maxf((1.0 - pow(1.0 - in_, 3.0)) * (1.0 - out * out), 0.01)
		_lid.rotation.x = -1.9 * smoothstep(0.12, 0.32, _t) * (1.0 - smoothstep(0.72, 0.9, _t))
		for i in 3:
			var k := clampf((_t - 0.24 - 0.09 * i) / 0.42, 0.0, 1.0)
			var p: Node3D = _pearls[i]
			p.visible = k > 0.0 and k < 1.0
			var a := TAU * i / 3.0 + 0.5 + 2.2 * k
			p.position = position + Vector3(sin(a) * spread * k, 0.25 + 1.4 * k * (1.0 - k) - drop * k * k, cos(a) * spread * k)
		if out >= 1.0:
			queue_free()


func _box(root: Node3D, at: Vector3, r: float, drop: float, spread: float) -> void:
	var b := Box.new()
	b.kit = self
	b.r = r
	b.drop = drop
	b.spread = spread
	b.position = at
	root.add_child(b)
	RayFx.light(root, SATIN, [[at, Vector3(0, -at.y, 0), spread * 1.3, 0.2]], 0.7, {"flow": -2.0, "tip": 0.35, "foot": 0.1, "boil": 0.3})


# --------------------------------------------------------------- abilities

func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.key:
		"orrery:E":
			# She turns on one foot, on the box's little round stage.
			_track(root, 1.15 * sc, 1.35, 1.0, 11.0)
			var stage := AbilityFx._mesh(root, _cylinder(1.0, 1.08, 0.08), _mat("mirror"), Vector3(0, 0.04, 0), Vector3.ZERO)
			stage.scale = Vector3(0.1, 1, 0.1)
			var trim := AbilityFx._mesh(stage, _torus(0.1), _mat("gold"), Vector3.ZERO, Vector3.ZERO)
			trim.scale = Vector3(1.05, 1, 1.05)
			var tw := stage.create_tween()
			tw.tween_property(stage, "scale", Vector3(0.95 * sc, 1, 0.95 * sc), 0.16).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
			tw.tween_interval(0.62)
			tw.tween_property(stage, "scale", Vector3(0.02, 1, 0.02), 0.2)
			tw.tween_callback(stage.queue_free)
			var wound := Transform3D(Basis.from_scale(Vector3(1.0, 1.9, 1.0) * sc), Vector3(0, 0.1, 0))
			StrandFx.up(root, StrandFx.helix(1.5, 0.45), SATIN, [[wound, 0.0, 0.26], [Transform3D(Basis(Vector3.UP, PI) * wound.basis, wound.origin), 0.05, 0.26]], 0.95, {"spin": 11.0, "wisp": 0.15})
			_notes(root, 4, Vector3(0, 1.2, 0) * sc, 0.8 * sc)
		"orrery:R":
			_machine(root, Vector3(0, 1.5 * sc, -0.1), 1.75 * sc, 3, 1.35, Vector2(0.15, 1.0), 2.6)
			_box(root, Vector3(0, 3.0 * sc, -0.5), 0.72 * sc, 1.7 * sc, 1.3 * sc)
			_stars(root, 1.2 * sc, 36)
		_:
			super(root, rec, sc)


func help(root: Node3D, rec: Dictionary, sc: float, u, src) -> bool:
	if rec.key == "orrery:R":
		_box(root, Vector3(0, 2.75 * sc, -0.2), 0.42 * sc, 1.6 * sc, 0.95 * sc)
	return super(root, rec, sc, u, src)


## A pearl on its way, its ribbon out behind it.
func head(node: Node3D, _rec: Dictionary, w: float) -> void:
	_flying(node, w * 0.42, w * 3.0)


func _flying(node: Node3D, r: float, long: float) -> void:
	_pearl(node, Vector3.ZERO, r)
	var ring := AbilityFx._mesh(node, _torus(0.12), _mat("gold"), Vector3.ZERO, Vector3(24, 0, 18))
	ring.scale = Vector3.ONE * r * 1.45
	HandShots.streak(node, SATIN, long * 0.8, r * 2.4)
	HandShots.threads(node, SATIN, 2, r * 0.6, long, r * 0.7, {"wriggle": 0.22, "wriggle_size": 2.0, "wisp": 0.0})
	AbilityFx.particles(node, {"tex": "star", "col": Color(2.0, 1.5, 1.8, 1.0), "sphere": r * 0.8, "amount": 14, "life": 0.5, "speed": 0.4, "spread": 180.0, "size": 0.12, "world": true})


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	if rec.key != "orrery:W" and rec.key != "orrery:E":
		return
	# The pearl breaks on them.
	SkinKit.painting = null
	StrandFx.up(root, StrandFx.hoop(), SATIN, [[Transform3D(Basis(Vector3.RIGHT, 0.6) * Basis.from_scale(Vector3.ONE * 0.95 * sc), Vector3.ZERO), 0.0, 0.26],
		[Transform3D(Basis(Vector3.BACK, 1.0) * Basis.from_scale(Vector3.ONE * 0.8 * sc), Vector3.ZERO), 0.03, 0.18]], 0.38, {"swell": Vector2(0.2, 1.0), "taper": 0.0})
	TossFx.fling(root, TossFx.shard(), Color("F3C9DA"), Color("FFF6FA"), 9, Vector3.ZERO, {"up": 3.0, "out": 3.0, "size": 0.18, "heat": 0.4, "metal": 0.1, "rough": 0.15})
	TossFx.fling(root, _ball(), PEARL, PEARL, 6, Vector3.ZERO, {"up": 3.4, "out": 2.2, "size": 0.06, "heat": 0.3, "metal": 0.1, "rough": 0.15})
	_notes(root, 2, Vector3(0, 0.3, 0), 0.3 * sc)


func bolt(node: Node3D, _rec: Dictionary, _u) -> void:
	_flying(node, 0.15, 1.0)


func loose(f: Node3D, _rec: Dictionary, _u) -> void:
	HandShots.hoop(f, SATIN, 0.3, 0.26)
	HandShots.hoop(f, GILT, 0.2, 0.26, 0.18, 0.08, 0.03)


func landed(root: Node3D, _rec: Dictionary, _u) -> void:
	SkinKit.painting = null
	StrandFx.up(root, StrandFx.hoop(), SATIN, [[Transform3D(Basis(Vector3.RIGHT, 0.5) * Basis.from_scale(Vector3.ONE * 0.5), Vector3.ZERO), 0.0, 0.12]], 0.32, {"swell": Vector2(0.3, 1.0), "taper": 0.0})
	HandShots.burst(root, SATIN, 5, 0.42, 0.1, 0.24, -0.6)
	TossFx.fling(root, _ball(), PEARL, PEARL, 5, Vector3.ZERO, {"up": 2.6, "out": 1.8, "size": 0.05, "heat": 0.3, "life": 0.6, "metal": 0.1, "rough": 0.15})
	_notes(root, 1, Vector3(0, 0.2, 0), 0.1)
