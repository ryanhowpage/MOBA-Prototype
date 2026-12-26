extends "res://visuals/fx_kits/null.gd"
## Broken Idol's effects: marble that crumbles, breaks open and shuts again,
## and the night sky it was covering. The reach, timing and warnings are all
## Null's own.

const TORN := preload("res://visuals/fx_kits/skins/null_broken_idol.gdshader")

## The sky behind a tear, its glow, its lip.
const NIGHT := ["060716", "8C9CFF", "FFFFFF"]
## The same through the gold of Quick Collapse.
const DAWN := ["1A0F05", "FFC85A", "FFF6DC"]
## Glow, body and heart of a line of starlight.
const STAR := ["4A55B8", "C4D2FF", "FFFFFF"]
const STONE := Color("D9D2C6")
const FRESH := Color("FFFBF2")
const DUST := [Color("8E877C"), Color("F4EEE2")]
const GOLD := Color("FFC85A")


func _init() -> void:
	super()
	# It throws stone and dust of its own instead of the recipe's motes.
	motes = false


## Slabs of marble standing up out of the deck.
static func slabs(root: Node3D, count: int, r: float, size: Vector3, lean: float, life: float, delay := 0.0) -> void:
	RiseFx.up(root, RiseFx.slab(), STONE, FRESH, RiseFx.ring(count, r, size, lean, delay, 0.6), life, 0.12)


## Chips of it thrown about.
static func chips(root: Node3D, count: int, at: Vector3, size: float, out: float, up: float, deck := 0.0, delay := 0.0) -> void:
	TossFx.fling(root, TossFx.shard(), STONE, FRESH, count, at, {"size": size, "out": out, "up": up, "life": 0.75, "heat": 0.1, "metal": 0.0, "rough": 0.8, "deck": deck, "delay": delay})


static func dust(root: Node3D, puffs: Array, life := 0.7, thick := 0.5) -> void:
	PuffFx.burst(root, DUST[0], DUST[1], puffs, life, thick)


## A statue standing where Null stood, going to pieces from the top down.
static func crumble(root: Node3D, sc: float) -> void:
	for i in 4:
		var y := 1.75 - 0.45 * i
		chips(root, 7, Vector3(0, y, 0) * sc, (0.34 - 0.03 * i) * sc, 0.9, 0.5, 0.0, 0.05 * i)
	var puffs := []
	for i in 5:
		puffs.append([Vector3(0.12 * (i % 2), 1.8 - 0.4 * i, 0) * sc, Vector3(0.3 * (i % 3 - 1), -0.5, 0), 0.8 * sc, 0.05 * i])
	dust(root, puffs + PuffFx.ring(8, 0.3 * sc, 0.9 * sc, 2.0, 0.3, 0.15), 0.75)


## A piece of the floor torn open like paper with the night under it: `long`
## meters down +Z and `half` radians to each side (PI is a round hole). It
## opens, holds and closes within `life` seconds. `band` is Void Cut's deep strip.
static func tear(root: Node3D, long: float, half: float, life: float, band := 0.0) -> void:
	var m := Torn.new()
	m.mesh = PlaneMesh.new()
	m.mesh.size = Vector2(long, long) * 2.0
	m.life = life
	m.mat = ShaderMaterial.new()
	m.mat.shader = TORN
	m.mat.set_shader_parameter("half_angle", half)
	m.mat.set_shader_parameter("long", long)
	m.mat.set_shader_parameter("life", life)
	m.mat.set_shader_parameter("band", band)
	# Over the plain fill of a strike or a landing, under its team edges.
	m.mat.render_priority = 2
	m.material_override = m.mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position.y = 0.085
	root.add_child(m)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"blink_door":
			crumble(root, sc)
		"void_edge":
			# The stone comes off the blade: a full turn of starlight throws it.
			StrokeFx.sweep(root, STAR, 4.6, 0.34, [[StrokeFx.at(Vector3(0, 0.75, 0) * sc, 1.35 * sc, 0.4, 0.16), 0.0], [StrokeFx.at(Vector3(0, 1.25, 0) * sc, 1.0 * sc, 2.6, -0.2, true), 0.07]], 0.5, {"cover": 0.7})
			chips(root, 14, Vector3(0, 1.0, 0) * sc, 0.24 * sc, 3.2, 2.4)
			dust(root, PuffFx.ring(7, 0.6 * sc, 0.6 * sc, 1.6, 0.5), 0.55, 0.35)
		"void_cut":
			StrokeFx.sweep(root, STAR, 3.0, 0.32, [[StrokeFx.at(Vector3(0, 1.1, 0) * sc, 0.95 * sc, 0.0, 0.35), 0.0]], 0.35, {"cover": 0.7})
		"event_void":
			slabs(root, 9, 0.85 * sc, Vector3(0.5, 0.7, 0.4) * sc, 0.6, 0.6)
			chips(root, 10, Vector3(0, 0.3, 0), 0.26 * sc, 2.6, 3.6)
			dust(root, PuffFx.ring(9, 0.6 * sc, 0.9 * sc, 2.4, 0.4), 0.6, 0.45)
		_:
			# Reset: the pieces fly back up and close around the statue again.
			for i in 3:
				slabs(root, 7, (0.95 - 0.12 * i) * sc, Vector3(0.36, 0.7 + 0.45 * i, 0.3) * sc, -0.3, 0.75, 0.07 * i)
			var hoops := []
			for i in 3:
				hoops.append([Transform3D(Basis.from_scale(Vector3(1.2, 1, 1.2) * sc), Vector3(0, 0.4 + 0.6 * i, 0) * sc), 0.08 * i, 0.12 * sc])
			StrandFx.up(root, StrandFx.arc(4.4), StrandFx.tint(GOLD), hoops, 0.55, {"swell": Vector2(1.2, 0.3), "spin": -8.0})
			# The sunburst comes back over the head for a moment.
			var rays := []
			for i in 12:
				var a := TAU * i / 12.0
				rays.append([Transform3D(Basis(Vector3.BACK, -a) * Basis.from_scale(Vector3(1, 0.42, 1) * sc), Vector3(sin(a) * 0.62, 2.1 + cos(a) * 0.62, -0.3) * sc), 0.15 + 0.012 * i, 0.08 * sc])
			StrandFx.up(root, StrandFx.line(), StrandFx.tint(GOLD), rays, 0.6)


## Blink's arrival: dust is drawn in and the statue stands up again.
func acted(ev: Dictionary, u, _root: Node3D, rec: Dictionary) -> void:
	if rec.ground != "blink_door":
		return
	var to := AbilityFx.blink_dest(ev, u.global_position)
	if not Game.viewer_sees_landing(u.team, to):
		return
	var out := AbilityFx.spawn_root(to, 1.0)
	if out == null:
		return
	var sc := AbilityFx._scale(u)
	slabs(out, 8, 0.7 * sc, Vector3(0.42, 1.5, 0.3) * sc, -0.22, 0.42)
	slabs(out, 7, 0.95 * sc, Vector3(0.4, 0.7, 0.34) * sc, -0.45, 0.5, 0.05)
	chips(out, 9, Vector3(0, 0.9, 0) * sc, 0.2 * sc, 2.4, 2.6, 0.0, 0.3)
	dust(out, PuffFx.ring(9, 1.1 * sc, 0.8 * sc, -1.8, 0.5), 0.6, 0.45)
	StrandFx.up(out, StrandFx.hoop(), StrandFx.tint(GOLD), [[Transform3D(Basis.from_scale(Vector3(1.25, 1, 1.25) * sc), Vector3(0, 0.12, 0)), 0.2, 0.1]], 0.45, {"swell": Vector2(0.5, 1.0), "taper": 0.0})


## Blink's shield: a shell of standing marble around the body.
func help(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> bool:
	if rec.ground != "blink_door":
		return false
	slabs(root, 7, 0.9 * sc, Vector3(0.42, 0.9, 0.3) * sc, -0.12, 1.3)
	return true


## Void Edge ready: the blade is a strip of night with a white edge, and stars
## fall off it.
func aura(root: Node3D, _rec: Dictionary, life: float, sc: float) -> void:
	var strip := Strip.new()
	strip.life = life
	root.add_child(strip)
	StrandFx.up(root, StrandFx.arc(2.6), STAR, [[Transform3D(Basis(Vector3.RIGHT, 0.25) * Basis.from_scale(Vector3(0.85, 1, 0.85) * sc), Vector3(0, 1.0 * sc, 0)), 0.3, 0.1 * sc]], life, {"spin": 6.0})
	AbilityFx.particles(root, {"pos": Vector3(0, 0.9 * sc, 0), "col": Color("EEF2FF"), "tex": "dot", "amount": 14, "life": 0.9, "ring": [0.4 * sc, 0.75 * sc],
		"speed": 0.3, "size": 0.05 * sc, "gravity": Vector3(0, -0.8, 0)})


## A line of stone breaks open along the dash.
func dash(u, rec: Dictionary) -> bool:
	if rec.ground != "event_void":
		return false
	var sc := AbilityFx._scale(u)
	TrackFx.dash(u, 0.6, func(root: Node3D, way: Vector3, n: int) -> void:
		var side := way.cross(Vector3.UP)
		var row := []
		for s in [-1.0, 1.0]:
			# Each side of the crack lifts and leans away from it.
			var odd := RiseFx.odd(n * 3 + int(s))
			var lean := Basis(way, s * (0.55 + 0.5 * odd)) * Basis(Vector3.UP, atan2(way.x, way.z) + PI / 2.0)
			row.append([Transform3D(lean * Basis.from_scale(Vector3(0.85, 0.42 + 0.4 * odd, 0.5) * sc), side * s * (0.26 + 0.1 * odd) * sc), 0.0])
		RiseFx.up(root, RiseFx.slab(), STONE, FRESH, row, 0.75, 0.12)
		RiftFx.open(root, NIGHT, [[-way * 0.6 + Vector3(0, 0.08, 0), 0.5 * sc, way * 1.1, 0.0]], 0.7, {"stars": 1.0, "rag": 0.9, "halo": 0.6})
		chips(root, 3, Vector3(0, 0.2, 0), 0.2 * sc, 1.6, 3.2)
		if n % 2 == 0:
			dust(root, PuffFx.ring(4, 0.3, 0.7 * sc, 1.0, 0.5), 0.6, 0.4))
	return true


## Event Void's landing: the floor opens on the night and a ring of shards lifts.
func land(area, root: Node3D, _rec: Dictionary, _mat: ShaderMaterial) -> void:
	var r: float = area.radius
	tear(root, r * 0.86, PI, 0.75)
	slabs(root, 13, r * 0.86, Vector3(0.62, 0.95, 0.5), 0.3, 0.75)
	chips(root, 16, Vector3(0, 0.3, 0), 0.3, 2.4, 5.2)
	dust(root, PuffFx.ring(12, r * 0.7, 1.0, 1.4, 0.5), 0.7, 0.4)


## Void Cut: the strike tears like paper, with the stars behind the tear, then
## seals. The curled edges stand up along it.
func cone(cone, root: Node3D, _rec: Dictionary) -> bool:
	var long: float = cone.length
	var half := deg_to_rad(float(cone.angle)) * 0.5
	tear(root, long, half, 0.7, cone.ability.band_width * 0.5 if cone.ability != null else 0.0)
	var curls := []
	for s in [-1.0, 1.0]:
		for i in 7:
			var z := long * (0.2 + 0.125 * i)
			var a: float = s * half * 0.9
			var turn := Basis(Vector3.UP, a) * Basis(Vector3.BACK, -s * (0.55 + 0.35 * RiseFx.odd(i * 3 + int(s)))) * Basis(Vector3.UP, PI / 2.0)
			curls.append([Transform3D(turn * Basis.from_scale(Vector3(long * 0.17, 0.3 + 0.32 * RiseFx.odd(i * 7), 1.0)), Vector3(sin(a) * z, 0, cos(a) * z)), 0.02 * i])
	RiseFx.up(root, RiseFx.cut("idol_curl", PackedVector2Array([Vector2(-0.5, 0), Vector2(0.5, 0), Vector2(0.36, 0.55), Vector2(0.12, 0.42), Vector2(-0.08, 1.0), Vector2(-0.3, 0.5)]), 0.03, 0.4), STONE, FRESH, curls, 0.62, 0.35)
	var waves := []
	for i in 3:
		waves.append([StrokeFx.at(Vector3(0, 0.35 + 0.22 * i, 0), long * (0.5 + 0.25 * i), 0.0, 0.0, i == 1), 0.04 * i])
	StrokeFx.sweep(root, STAR, half * 2.0, 0.2, waves, 0.4, {"cover": 0.6})
	return true


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	match rec.ground:
		"void_edge":
			# The blade goes through and leaves a strip of sky in the wound.
			var way := Vector3(2.0, 1.7, 0) * sc
			RiftFx.open(root, NIGHT, [[-way * 0.5 + Vector3(0, 0, 0.2), 0.5 * sc, way, 0.03]], 0.6, {"rag": 0.5, "stars": 1.0})
			StrokeFx.sweep(root, STAR, 2.4, 0.4, [[StrokeFx.across(Vector3(0, 0, 0.1), 1.45 * sc, 2.4), 0.0]], 0.4, {"cover": 0.7})
			_splinters(root, 9, sc)
		"void_cut":
			RiftFx.open(root, NIGHT, [[Vector3(-0.15, -0.9, 0.15) * sc, 0.26 * sc, Vector3(0.3, 1.9, 0) * sc, 0.0]], 0.45, {"stars": 0.6})
		"blink_door", "event_void":
			var way := Vector3(-1.5, 1.5, 0) * sc
			RiftFx.open(root, NIGHT, [[-way * 0.5 + Vector3(0, 0, 0.2), 0.36 * sc, way, 0.0]], 0.5, {"rag": 0.6, "stars": 0.8})
			_splinters(root, 6, sc)


func _splinters(root: Node3D, count: int, sc: float) -> void:
	chips(root, count, Vector3.ZERO, 0.28 * sc, 3.4, 3.2, -0.95 * sc)
	dust(root, PuffFx.ring(5, 0.1, 0.5 * sc, 1.4, 0.3), 0.45, 0.35)


func hole(quick: bool) -> Array:
	return DAWN if quick else NIGHT


## The floor's tear (null_broken_idol.gdshader), keeping its time.
class Torn extends MeshInstance3D:
	var mat: ShaderMaterial
	var life := 0.7
	var age := 0.0

	func _process(delta: float) -> void:
		age += delta
		mat.set_shader_parameter("age", age)
		if age > life:
			queue_free()


## A strip of night laid along Null's blade while Void Edge is ready. It rides
## where the blade is drawn, past the bent elbow, and hides with Null.
class Strip extends Node3D:
	var life := 4.0
	var _model: ChampionModel
	var _blade: Node3D

	func _ready() -> void:
		var n := get_parent()
		while n != null and not n.get("model") is ChampionModel:
			n = n.get_parent()
		if n == null or not n.model.get("_blade") is Node3D:
			return
		_model = n.model
		_blade = n.model.get("_blade")
		top_level = true
		_follow()
		RiftFx.open(self, NIGHT, [[Vector3(-0.04, 0.14, 0.02), 0.24, Vector3(0, -0.92, 0.06), 0.0]], life, {"rag": 0.25, "stars": 1.4, "halo": 0.6})

	func _process(_delta: float) -> void:
		_follow()

	func _follow() -> void:
		if is_instance_valid(_blade) and is_instance_valid(_model):
			global_transform = _model.global_transform * (_model.sculpted.drawn_xform(_blade) if _model.sculpted != null else BlendedBody.model_xform(_model, _blade))
