extends FxKit
## Wiretap's effects: a phone line and a tape deck. Square pulses, blocks of
## noise that go on and off with a busy tone, brown tape with a green edge, and
## small green screens that show whose ultimate is on the reel.

const NOISE := preload("res://visuals/fx_kits/wiretap_noise.gdshader")
const SCREEN := preload("res://visuals/fx_kits/wiretap_screen.gdshader")
## Glow, body and heart of a pulse, and of a fainter one.
const LINE := ["2E7A22", "B4FF7A", "F8FFEC"]
const FAINT := ["1C5A22", "6FD06A", "D8FFC4"]
const GREEN := Color("B4FF7A")
const TAPE := Color("4A3024")
const TAPE_LIGHT := Color("7A5440")
## How many ticks a busy tone has.
const TONES := 3.0

## The colors of its noise blocks (see blocks()), for a skin with noise of its own.
var ink := []

static var _box: BoxMesh
static var _quad: QuadMesh


## Blocks of noise drawn at once.
class Blocks extends MultiMeshInstance3D:
	var mat: ShaderMaterial
	var age := 0.0
	## How high it stands off the deck.
	var tall := 0.0

	func _process(delta: float) -> void:
		age += delta
		mat.set_shader_parameter("age", age)


## A small screen that faces the camera and frees itself after `life` seconds.
class Screen extends MeshInstance3D:
	var mat: ShaderMaterial
	var age := 0.0
	var life := 600.0
	## Meters it floats up each second.
	var climb := 0.0

	func _process(delta: float) -> void:
		age += delta
		position.y += climb * delta
		mat.set_shader_parameter("age", age)
		if age > life:
			queue_free()


## Two tapes streaming out behind Wiretap while it runs in Fast Forward.
class Tape extends MeshInstance3D:
	const KEEP := 0.75
	const EVERY := 0.05
	var who = null
	var running := false
	## [position, age, side] from the newest back.
	var _past := []
	var edge := GREEN
	var dark := TAPE
	var light := TAPE_LIGHT
	var _wait := 0.0
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		_wait -= delta
		var here: bool = is_instance_valid(who) and who.is_inside_tree() and who.alive and AbilityFx.viewer_sees(who)
		if not here:
			# A path through the fog stays hidden.
			running = false
			_past.clear()
		for p: Array in _past:
			p[1] += delta
		while not _past.is_empty() and _past[-1][1] > KEEP:
			_past.pop_back()
		if running and here:
			var at: Vector3 = who.global_position - who.global_basis.z * 0.25
			if _wait <= 0.0 or _past.is_empty():
				_wait = EVERY
				_past.push_front([at, 0.0, who.global_basis.x])
			else:
				_past[0] = [at, 0.0, who.global_basis.x]
		if _past.is_empty() and not running:
			queue_free()
			return
		_draw_tape()

	func _draw_tape() -> void:
		var im: ImmediateMesh = mesh
		im.clear_surfaces()
		if _past.size() < 2 or (_past[0][0] as Vector3).distance_to(_past[-1][0]) < 0.2:
			return
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		for strip in 2:
			for i in _past.size() - 1:
				var a := _across(strip, i)
				var b := _across(strip, i + 1)
				# A dark band with a bright edge on both sides.
				for band in 3:
					_quad_of(im, a, b, band)
		im.surface_end()

	## Four points across the tape at step `i`, and how solid it is there.
	func _across(strip: int, i: int) -> Array:
		var p: Array = _past[i]
		var u: float = p[1] / KEEP
		var wave := sin(_t * 13.0 - u * 9.0 + strip * 2.4)
		var side: Vector3 = p[2]
		var mid: Vector3 = p[0] + side * ((0.22 if strip == 0 else -0.24) * (1.0 + u) + 0.16 * u * wave)
		mid.y = 1.15 - 0.35 * strip - 0.5 * u + 0.12 * wave * (0.3 + u)
		# It twists as it goes, so both faces show.
		var up := (Vector3.UP * (0.75 + 0.25 * wave) + side * 0.6 * sin(_t * 9.0 - u * 7.0 + strip)).normalized() * 0.11
		return [mid - up, mid - up * 0.72, mid + up * 0.72, mid + up, 1.0 - smoothstep(0.45, 1.0, u), 0.5 + 0.5 * wave]

	func _quad_of(im: ImmediateMesh, a: Array, b: Array, band: int) -> void:
		for v: Array in [[a, 0], [b, 0], [b, 1], [a, 0], [b, 1], [a, 1]]:
			var row: Array = v[0]
			var col := edge if band != 1 else dark.lerp(light, row[5])
			im.surface_set_color(Color(col, row[4]))
			im.surface_add_vertex(row[band + v[1]])


## Calls `draw` with this kit as `by` wears it, in the tones of its skin: for
## what WiretapKit draws itself (screens, tape, the spot a pulse repeats from).
static func worn(by, draw: Callable) -> void:
	var fx := SkinKit.effects(SkinKit.worn_as("wiretap", by))
	if fx is ToneKit:
		SkinKit.painting = fx.skin
		fx = fx.kit
	draw.call(fx if fx != null else FxKit.of("wiretap"))
	SkinKit.painting = null


func _init() -> void:
	shader = preload("res://visuals/fx_kits/wiretap.gdshader")
	grounds = ["call_back", "busy_cells", "fast_forward", "reel_plan"]
	shapes = ["dial_pulse", "noise_wall"]
	fronts = ["noise_wall"]


## One stretch of a phone line's square pulse, one unit long up its Y axis.
static func _pulse() -> ArrayMesh:
	return StrandFx.sign_of("wiretap_pulse", [Vector2(0, 0), Vector2(0, 0.1), Vector2(0.5, 0.1), Vector2(0.5, 0.28), Vector2(-0.5, 0.28), Vector2(-0.5, 0.46),
		Vector2(0.5, 0.46), Vector2(0.5, 0.64), Vector2(-0.5, 0.64), Vector2(-0.5, 0.82), Vector2(0, 0.82), Vector2(0, 1)], false)


static func _square() -> ArrayMesh:
	return StrandFx.sign_of("wiretap_square", [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)])


## Blocks of noise under `root`, each [the middle of its foot, its size, delay].
## `colors` are [dark cell, lit cell, white], or the usual ones (in a skin's tones).
static func blocks(root: Node3D, all: Array, life: float, tones := 0.0, colors := []) -> Blocks:
	if _box == null:
		_box = BoxMesh.new()
		_box.size = Vector3.ONE
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _box
	mm.instance_count = all.size()
	var reach := AABB()
	for i in all.size():
		var b: Array = all[i]
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(b[1]), b[0]))
		mm.set_instance_custom_data(i, Color(b[2], maxf(life, 0.05), RiseFx.odd(i * 3 + 1), 0))
		reach = reach.expand(b[0] + b[1]).expand(b[0] - b[1])
	var out := Blocks.new()
	out.name = "Blocks"
	out.multimesh = mm
	out.custom_aabb = reach.grow(0.5)
	out.tall = reach.end.y
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.mat = ShaderMaterial.new()
	out.mat.shader = NOISE
	out.mat.set_shader_parameter("tones", tones)
	if colors.is_empty() and SkinKit.painting != null:
		colors = SkinKit.toned_all(["1A571A", "8FF261", "F2FFDB"])
	for i in colors.size():
		out.mat.set_shader_parameter(["deep", "mid", "hot"][i], Color(colors[i]))
	out.material_override = out.mat
	root.add_child(out)
	return out


## A square of blocks on a grid, as many as fit in a circle `r` wide.
static func _patch(r: float, cell: float, height: float, full := 1.0) -> Array:
	var out := []
	var n := int(r / cell)
	for x in range(-n, n + 1):
		for z in range(-n, n + 1):
			var at := Vector3(x, 0, z) * cell
			if at.length() > r - cell * 0.35:
				continue
			var i := x * 17 + z * 5 + 200
			var rim := at.length() / r
			if RiseFx.odd(i) > full * (0.42 + 0.55 * rim):
				continue
			out.append([at, Vector3(cell * 0.82, height * (0.35 + 1.0 * RiseFx.odd(i + 9)) * (0.55 + 0.6 * rim), cell * 0.82), 0.03 * RiseFx.odd(i + 4)])
	return out


## A screen `size` wide under `parent`: `pic` is the icon, or null for a reel.
static func screen(parent: Node3D, pic: Texture2D, at: Vector3, size: float, life := 600.0, look := {}) -> Screen:
	if _quad == null:
		_quad = QuadMesh.new()
	var s := Screen.new()
	s.name = "Screen"
	s.mesh = _quad
	s.life = life
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.mat = ShaderMaterial.new()
	s.mat.shader = SCREEN
	s.mat.set_shader_parameter("mode", 2 if pic == null else 0)
	if pic != null:
		s.mat.set_shader_parameter("icon", pic)
	s.mat.set_shader_parameter("life", life)
	if SkinKit.painting != null:
		s.mat.set_shader_parameter("mid", SkinKit.toned(Color("B2FF7A")))
		s.mat.set_shader_parameter("deep", SkinKit.toned(Color("0D1F0F")))
	for k: String in look:
		s.mat.set_shader_parameter(k, look[k])
	s.material_override = s.mat
	s.scale = Vector3.ONE * size
	parent.add_child(s)
	s.position = at
	return s


static func icon_of(id: String) -> Texture2D:
	return AbilityIcons.by_id(WiretapKit.icon_of(id))


static func _name_at(ev: Dictionary) -> String:
	var n := int(ev.get("n", -1))
	return WiretapKit.CAN_RECORD[n] if n >= 0 and n < WiretapKit.CAN_RECORD.size() else ""


## Square frames flying off along `aim`, each wider than the last.
func _frames(root: Node3D, aim: Vector3, sc: float, colors := LINE) -> void:
	var turn := StrandFx.facing(Vector3.ZERO, 1.0).basis if aim == Vector3.ZERO else Basis.looking_at(-aim, Vector3.UP)
	var all := []
	for i in 3:
		all.append([Transform3D(turn * Basis.from_scale(Vector3.ONE * (0.4 + 0.24 * i) * sc), Vector3(0, 1.05 * sc, 0) + aim * (0.7 + 0.5 * i)), 0.05 * i, 0.12])
	StrandFx.up(root, _square(), colors, all, 0.3, {"swell": Vector2(0.6, 1.1), "taper": 0.0})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"call_back":
			StrandFx.up(root, _square(), LINE, [[StrandFx.facing(Vector3(0, 1.15, 0) * sc, 0.7 * sc), 0.0, 0.11], [StrandFx.facing(Vector3(0, 1.15, 0) * sc, 1.05 * sc), 0.05, 0.08]], 0.26, {"swell": Vector2(0.4, 1.0), "taper": 0.0})
		"busy_cells":
			# The key goes down and the first of the noise jumps out round it.
			var ring := []
			for i in 7:
				var a := TAU * i / 7.0 + 0.3
				ring.append([Vector3(cos(a), 0, sin(a)) * 0.7 * sc, Vector3(0.24, 0.5 + 0.7 * RiseFx.odd(i * 5), 0.24) * sc, 0.03 * i])
			blocks(root, ring, 0.34, 0.0, ink)
		"fast_forward":
			# A turn of tape whips off the reel.
			StrandFx.up(root, StrandFx.helix(1.4, 0.7), [TAPE.darkened(0.3), TAPE_LIGHT, GREEN], [[Transform3D(Basis.from_scale(Vector3(0.75, 1.7, 0.75) * sc), Vector3(0, 0.2, 0)), 0.0, 0.2]], 0.45, {"spin": 9.0, "taper": 0.5})
		"reel_plan":
			screen(root, null, Vector3(0, 1.5, 0) * sc, 1.5 * sc, 0.6, {"turn": -16.0, "strength": 0.75})


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	var sc := AbilityFx._scale(u)
	match rec.ground:
		"call_back":
			_frames(root, AbilityFx.aim_dir(ev, u), sc)
		"fast_forward":
			# Fast Forward's two arrowheads, over and over, the way it runs.
			var way: Vector3 = Vector3(u.global_basis.z.x, 0, u.global_basis.z.z).normalized()
			var lie := Basis(way, way.cross(Vector3.UP), Vector3.UP)
			var arrow := StrandFx.sign_of("wiretap_ff", [Vector2(-0.4, -0.5), Vector2(0.4, 0), Vector2(-0.4, 0.5)], false)
			var all := []
			for i in 4:
				all.append([Transform3D(lie * Basis.from_scale(Vector3.ONE * 1.25 * sc), Vector3(0, 0.25, 0) + way * (0.55 + 0.6 * i) * sc), 0.06 * i, 0.17])
			StrandFx.up(root, arrow, LINE, all, 0.4, {"taper": 0.0})


## Busy Signal on its way: the cells flicker low before the tone.
func warn(area, tel: Node3D, _rec: Dictionary) -> void:
	blocks(tel, _patch(area.radius * 0.94, 0.52, 0.3, 0.7), area.delay + 0.1, 0.0, ink)


## Three busy tones: the blocks stand up and drop, all together.
func land(area, root: Node3D, _rec: Dictionary, _mat: ShaderMaterial) -> void:
	var r: float = area.radius
	blocks(root, _patch(r * 0.96, 0.52, 1.35), 0.8, TONES, ink)
	var rims := []
	for i in 3:
		rims.append([Transform3D(Basis(Vector3.RIGHT, PI / 2.0) * Basis(Vector3.BACK, PI / 4.0 * (i % 2)) * Basis.from_scale(Vector3.ONE * r * 1.35), Vector3(0, 0.3 + 0.45 * i, 0)), 0.26 * i, 0.16])
	StrandFx.up(root, _square(), LINE, rims, 0.24, {"swell": Vector2(0.75, 1.0), "taper": 0.0})


## The noise that stays: low blocks that keep flickering, over a floor that
## shows the true circle and whose it is.
func noise(zone: KitZone) -> Node3D:
	var root := Node3D.new()
	zone.add_child(root)
	blocks(root, _patch(zone.radius * 0.96, 0.52, 0.5, 0.75), zone.left, 0.0, ink)
	_noise_floor(root, zone)
	return root


func _noise_floor(root: Node3D, zone: KitZone) -> void:
	var rec := FxCatalog.recipe("wiretap:W", "", zone)
	var m := AbilityFx.ground_decal(root, Vector3.ZERO, rec, zone.radius, Color(rec.accent), "busy_cells")
	AbilityFx.mark_zone(m, zone.team, null)
	m.set_shader_parameter("edge_color", Color(rec.accent))
	m.set_shader_parameter("fade", 0.75)


func head(node: Node3D, rec: Dictionary, w: float) -> void:
	if rec.shape == "noise_wall":
		_wall(node, w)
		return
	# A square pulse running down a line, with its last beats behind it.
	var back := HandShots.BACK
	StrandFx.up(node, _pulse(), LINE, [[Transform3D(back * Basis.from_scale(Vector3(w * 1.5, 1.7, 1)), Vector3(0, 0, w * 0.6)), 0.0, w * 0.32],
		[Transform3D(Basis(Vector3.BACK, PI / 2.0) * back * Basis.from_scale(Vector3(w * 1.0, 1.7, 1)), Vector3(0, 0, w * 0.6)), 0.0, w * 0.24]], 60.0, {"taper": 0.0, "strength": 1.4})
	StrandFx.up(node, _square(), LINE, [[Transform3D(Basis.from_scale(Vector3.ONE * w * 1.5), Vector3(0, 0, w * 0.7)), 0.0, w * 0.24]], 60.0, {"taper": 0.0})
	blocks(node, [[Vector3(0, 0, w * 0.7), Vector3.ONE * w * 0.55, 0.0]], 60.0, 0.0, ink)
	TrackFx.shot(node, 1.1, func(root: Node3D, way: Vector3, _n: int) -> void:
		StrandFx.up(root, _square(), FAINT, [[Transform3D(Basis.looking_at(-way, Vector3.UP) * Basis.from_scale(Vector3.ONE * w * 1.2), Vector3(0, 1.0, 0)), 0.0, 0.08]], 0.4, {"swell": Vector2(1.0, 0.5), "taper": 0.0}), 0.5)


## The static when nothing is recorded: a wall of blocks as wide as what it hits.
func _wall(node: Node3D, w: float) -> void:
	var all := []
	var n := maxi(4, int(w / 0.42))
	var cell := w / n
	for i in n:
		var x := (i + 0.5) * cell - w * 0.5
		all.append([Vector3(x, -0.55, 0.05 * (i % 2)), Vector3(cell * 0.86, 1.0 + 1.0 * RiseFx.odd(i * 5 + 2), 0.36), 0.0])
		if i % 2 == 0:
			all.append([Vector3(x, -0.75, -0.5), Vector3(cell * 0.86, 0.5 + 0.8 * RiseFx.odd(i * 7 + 1), 0.3), 0.0])
	blocks(node, all, 60.0, 0.0, ink)
	StrandFx.up(node, _pulse(), LINE, [[Transform3D(Basis(Vector3.BACK, PI / 2.0) * Basis.from_scale(Vector3(0.7, w, 1)), Vector3(w * 0.5, 0.2, 0.35)), 0.0, 0.16]], 60.0, {"taper": 0.0, "strength": 1.4})
	TrackFx.shot(node, 0.9, func(root: Node3D, way: Vector3, k: int) -> void:
		var side := way.cross(Vector3.UP)
		var left := []
		for i in 3:
			left.append([side * (RiseFx.odd(k * 3 + i) - 0.5) * w * 0.9, Vector3(0.34, 0.35 + 0.5 * RiseFx.odd(k + i * 5), 0.34), 0.04 * i])
		blocks(root, left, 0.42, 0.0, ink), 0.6)


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	# The pulse jumps out of the target, and square bits of noise fly off.
	var waves := []
	for i in 3:
		var way := Vector3(cos(PI * i / 3.0 + 0.2), sin(PI * i / 3.0 + 0.2), 0)
		var long := (1.9 if i == 0 else 1.4) * sc
		waves.append([Transform3D(RiftFx.turned(way) * Basis.from_scale(Vector3(0.5 * sc, long, 1)), Vector3(0, 0, 0.2) - way * long * 0.5), 0.03 * i, 0.13 * sc])
	StrandFx.up(root, _pulse(), LINE, waves, 0.36, {"taper": 0.0})
	var bits := []
	for i in 6 if rec.key != "wiretap:R" else 11:
		var a := TAU * RiseFx.odd(i * 7)
		bits.append([Vector3(cos(a), 0.7 * sin(a), 0.4 * sin(a * 3.0)) * sc * (0.4 + 0.5 * RiseFx.odd(i)), Vector3.ONE * (0.14 + 0.14 * RiseFx.odd(i * 3)) * sc, 0.02 * i])
	blocks(root, bits, 0.4, 2.0, ink)


# ---------------------------------------------------------------- basic attack

func bolt(node: Node3D, _rec: Dictionary, _u) -> void:
	StrandFx.up(node, _pulse(), LINE, [[Transform3D(HandShots.BACK * Basis.from_scale(Vector3(0.26, 0.95, 1)), Vector3(0, 0, 0.15)), 0.0, 0.11],
		[Transform3D(Basis(Vector3.BACK, PI / 2.0) * HandShots.BACK * Basis.from_scale(Vector3(0.18, 0.7, 1)), Vector3(0, 0, 0.15)), 0.0, 0.08]], HandShots.FLIGHT, {"taper": 0.0, "strength": 1.3})
	blocks(node, [[Vector3(0, 0, 0.14), Vector3.ONE * 0.17, 0.0]], HandShots.FLIGHT, 0.0, ink)


func loose(f: Node3D, _rec: Dictionary, _u) -> void:
	StrandFx.up(f, _square(), LINE, [[Transform3D(Basis.from_scale(Vector3.ONE * 0.34), Vector3(0, 0, 0.1)), 0.0, 0.1], [Transform3D(Basis.from_scale(Vector3.ONE * 0.5), Vector3(0, 0, 0.3)), 0.04, 0.08]], 0.22, {"swell": Vector2(0.4, 1.0), "taper": 0.0})


func landed(root: Node3D, _rec: Dictionary, _u) -> void:
	StrandFx.up(root, _square(), LINE, [[Transform3D(Basis.from_scale(Vector3.ONE * 0.6), Vector3.ZERO), 0.0, 0.12], [Transform3D(Basis(Vector3.BACK, PI / 4.0) * Basis.from_scale(Vector3.ONE * 0.85), Vector3.ZERO), 0.05, 0.09]], 0.28, {"swell": Vector2(0.3, 1.0), "taper": 0.0})
	var bits := []
	for i in 4:
		var a := TAU * i / 4.0 + 0.6
		bits.append([Vector3(cos(a), sin(a), -0.2) * 0.36, Vector3.ONE * 0.13, 0.02 * i])
	blocks(root, bits, 0.3, 0.0, ink)


# ------------------------------------------------------------------- the tapes

## What Wiretap carries: each recording's icon on a screen over the hip
## recorder, so both teams can read it, and tape behind it in Fast Forward.
func tapes(c, recordings: Array[String], active: int, fast: bool, _delta: float) -> void:
	var m = c.model
	if m == null or not is_instance_valid(m) or m.get("_recorder") == null:
		return
	var held: Array = c.get_meta(&"wiretap_screens", [])
	var want := " ".join(recordings) + "/%d" % active if c.alive else ""
	if str(c.get_meta(&"wiretap_shown", "")) != want or held.any(func(s) -> bool: return not is_instance_valid(s)):
		for s in held:
			if is_instance_valid(s):
				s.queue_free()
		held = []
		if c.alive:
			for i in recordings.size():
				var chosen := i == active
				held.append(screen(m._recorder, icon_of(recordings[i]), Vector3(0.24, 0.12, 0.2) if chosen else Vector3(0.30, 0.52, 0.12),
					0.54 if chosen else 0.34, 600000.0, {"strength": 1.0 if chosen else 0.7}))
		c.set_meta(&"wiretap_screens", held)
		c.set_meta(&"wiretap_shown", want)
	var tape = c.get_meta(&"wiretap_tape") if c.has_meta(&"wiretap_tape") else null
	if is_instance_valid(tape) and not tape.is_queued_for_deletion():
		tape.running = fast and c.alive
	elif fast and c.alive and AbilityFx.viewer_sees(c):
		var t := Tape.new()
		t.name = "FastTape"
		t.who = c
		t.running = true
		t.mesh = ImmediateMesh.new()
		t.top_level = true
		t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		t.material_override = _tape_paint()
		_dye(t)
		if AbilityFx.spawn_into_world(t, Vector3.ZERO):
			c.set_meta(&"wiretap_tape", t)


## The light on the head reel's housing while Wiretap holds a Sound Bite.
func bite_light(c, on: bool) -> void:
	var m = c.model
	if m == null or not is_instance_valid(m) or m.get("_dial") == null:
		return
	var lamp = m._dial.get_node_or_null(^"BiteLight")
	if lamp == null:
		if not on:
			return
		lamp = Node3D.new()
		lamp.name = "BiteLight"
		lamp.position = Vector3(0.2, 0.25, 0.06)
		m._dial.add_child(lamp)
		StrandFx.up(lamp, _square(), LINE, [[StrandFx.facing(Vector3.ZERO, 0.27), 0.0, 0.12]], 600000.0, {"taper": 0.0, "strength": 1.5})
		blocks(lamp, [[Vector3(0, -0.07, 0), Vector3.ONE * 0.15, 0.0]], 600000.0, 0.0, ink)
	lamp.visible = on and c.alive


## The colors of the tape behind Wiretap.
func _dye(t: Tape) -> void:
	t.edge = SkinKit.toned(GREEN)


static var _paint: StandardMaterial3D


static func _tape_paint() -> StandardMaterial3D:
	if _paint == null:
		_paint = StandardMaterial3D.new()
		_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_paint.vertex_color_use_as_albedo = true
		_paint.vertex_color_is_srgb = true
		_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _paint


## The spot a pulse repeats from: a reel standing there, winding down, and the
## line the next pulse takes.
func echo_mark(zone: KitZone) -> Node3D:
	var root := Node3D.new()
	zone.add_child(root)
	screen(root, null, Vector3(0, 1.05, 0), 0.72, zone.left, {"turn": -7.0, "strength": 0.85})
	var way: Vector3 = zone.dir if zone.dir.length() > 0.1 else Vector3.BACK
	StrandFx.up(root, StrandFx.line(), FAINT, [[Transform3D(RiftFx.turned(way) * Basis.from_scale(Vector3(1, 2.6, 1)), Vector3(0, 0.06, 0)), 0.0, 0.1]], zone.left, {"beads": 5.0, "bead_speed": 2.5, "taper": 0.3})
	StrandFx.up(root, _square(), FAINT, [[Transform3D(Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3.ONE * 0.95), Vector3(0, 0.05, 0)), 0.0, 0.09]], zone.left, {"taper": 0.0})
	return root


func moment(what: String, ev: Dictionary, u, target, root: Node3D, _rec: Dictionary) -> void:
	var id := _name_at(ev)
	match what:
		"passive":
			_listen(u)
			if target != null:
				screen(target, null, Vector3(0, _over(target), 0), 0.7, float(ev.get("dur", 3.0)), {"turn": 6.0})
				_wave_in(target, AbilityFx._scale(target))
		"bite":
			if target != null:
				_wave_in(target, 0.6 * AbilityFx._scale(target))
		"caught":
			# The noise closes on whoever spoke in it: a box of blocks jumps up.
			if target != null:
				var cage := []
				for i in 10:
					var a := TAU * i / 10.0
					cage.append([Vector3(cos(a), 0, sin(a)) * 0.95, Vector3(0.26, 1.1 + 0.9 * RiseFx.odd(i * 5), 0.26), 0.015 * i])
				blocks(root, cage, 0.42, 2.0, ink)
				_frames(root, Vector3.ZERO, 1.2, LINE)
		"bite_hit":
			# The scrap of someone else's sound bursts out of the target.
			_frames(root, Vector3.ZERO, 1.1, LINE)
			var bits := []
			for i in 7:
				var a := TAU * i / 7.0 + 0.4
				bits.append([Vector3(cos(a) * 0.7, 0.9 + 0.5 * RiseFx.odd(i * 5), sin(a) * 0.7), Vector3.ONE * (0.14 + 0.12 * RiseFx.odd(i * 3)), 0.02 * i])
			blocks(root, bits, 0.36, 2.0, ink)
		"blocked":
			if target != null:
				var own := FxCatalog.champion_id(target)
				screen(target, icon_of(own), Vector3(0, _over(target), 0), 0.62, float(ev.get("dur", 3.0)), {"mode": 1})
		"played":
			_replay(root, id)
		"switched":
			if target != null and id != "":
				screen(target, icon_of(id), Vector3(0, _over(target), 0), 0.6, 0.8).climb = 0.4
		"q_repeat":
			_frames(root, Vector3(float(ev.get("px", 0.0)), 0, float(ev.get("pz", 1.0))).normalized(), 0.9, FAINT)


## Above the health bar and the name.
static func _over(t) -> float:
	return 3.55 * AbilityFx._scale(t)


static func _listen(u) -> void:
	if u != null and is_instance_valid(u) and u.get("model") != null and u.model.has_method("listen"):
		u.model.listen()


## A pulse runs up the enemy and into the reel.
func _wave_in(target: Node3D, sc: float) -> void:
	# Turned to the camera whichever way the enemy looks.
	var level := target.global_basis.orthonormalized().inverse()
	StrandFx.up(target, _pulse(), LINE, [[Transform3D(level * Basis.from_scale(Vector3(0.9 * sc, 2.4 * sc, 1)), Vector3(0, 0.3 * sc, 0) + level * Vector3(0, 0, 0.5)), 0.0, 0.13]], 0.55, {"taper": 0.0, "climb": 0.6})


## Playback: the reel runs backward, the ultimate's icon comes up big and green
## with scan lines over it, and its own sound comes through an old speaker.
func _replay(root: Node3D, id: String) -> void:
	if id == "":
		return
	screen(root, icon_of(id), Vector3(0, 4.0, 0), 1.2, 1.1).climb = 0.35
	screen(root, null, Vector3(0, 1.2, -0.15), 2.1, 0.7, {"turn": -18.0, "strength": 0.6})
	var scans := []
	for i in 6:
		scans.append([Transform3D(Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3.ONE * 1.5), Vector3(0, 0.15 + 0.4 * i, 0)), 0.05 * i, 0.09])
	StrandFx.up(root, _square(), LINE, scans, 0.4, {"taper": 0.0, "climb": 0.5})
	old_speaker("champions/%s_r" % id, root.global_position)


## Plays `sound` the way a cheap speaker would: no lows, no highs, a rattle.
static func old_speaker(sound: String, pos: Vector3) -> void:
	var p: AudioStreamPlayer3D = Audio.play_at(sound, pos)
	if p == null:
		return
	const BUS := "OldSpeaker"
	var at := AudioServer.get_bus_index(BUS)
	if at < 0:
		at = AudioServer.bus_count
		AudioServer.add_bus(at)
		AudioServer.set_bus_name(at, BUS)
		AudioServer.set_bus_send(at, p.bus)
		var low := AudioEffectHighPassFilter.new()
		low.cutoff_hz = 480.0
		var high := AudioEffectLowPassFilter.new()
		high.cutoff_hz = 3200.0
		var rattle := AudioEffectDistortion.new()
		rattle.mode = AudioEffectDistortion.MODE_OVERDRIVE
		rattle.drive = 0.35
		rattle.post_gain = -3.0
		for fx: AudioEffect in [low, high, rattle]:
			AudioServer.add_bus_effect(at, fx)
	p.bus = BUS
