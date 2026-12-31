extends FxKit
## Tardigrade's effects: old Moon dust off a dry hide, eight sets of claws, and
## the water he carries. Green claw marks and rings are his; the dust is what
## he leaves everywhere.

const DUST := [Color("5E5848"), Color("D6CDB0")]
const CRUST := Color("6E6248")
const CRUST_PALE := Color("C9BC96")
const CLAW := Color("8E7F58")
const CLAW_PALE := Color("F2E8C6")
const WATER := Color("2E8C8A")
const WATER_PALE := Color("C6FFF4")
const LIT := [Color(0.82, 1.0, 0.56), Color(0.16, 0.2, 0.09)]
const RING_SHADER := preload("res://visuals/fx_kits/tardigrade_ring.gdshader")


func _init() -> void:
	shader = preload("res://visuals/fx_kits/tardigrade.gdshader")
	grounds = ["claw_rake", "wet_ring", "belly_print", "roll_track", "dry_husk"]
	motes = false


func _dust(root: Node3D, puffs: Array, life := 0.8, thick := 0.55) -> void:
	PuffFx.burst(root, DUST[0], DUST[1], puffs, life, thick)


## Flakes of dry hide and grit thrown clear.
func _crumbs(root: Node3D, count: int, at: Vector3, opts := {}) -> void:
	TossFx.fling(root, RiseFx.rock(), CRUST, CRUST_PALE, count, at, {"size": 0.13, "heat": 0.0, "out": 2.2, "up": 3.6,
		"gravity": 12.0, "life": 0.8, "rough": 0.95, "metal": 0.0}.merged(opts, true))


## One hooked claw, one unit tall, its point at the top bent toward +X.
static func claw() -> ArrayMesh:
	return RiseFx.cut("tardigrade_claw", PackedVector2Array([Vector2(-0.2, 0.0), Vector2(0.2, 0.0), Vector2(0.17, 0.3),
		Vector2(0.24, 0.56), Vector2(0.4, 0.78), Vector2(0.62, 1.0), Vector2(0.24, 0.92), Vector2(-0.04, 0.68), Vector2(-0.18, 0.36)]), 0.24, 0.35)


## One drop of water, one unit tall with its point up.
static func drop() -> ArrayMesh:
	return RiseFx._made("tardigrade_drop", func(st: SurfaceTool) -> void:
		var rows := [[0.0, 0.02], [0.08, 0.2], [0.26, 0.33], [0.45, 0.32], [0.68, 0.17], [1.0, 0.01]]
		var at := func(y: int, i: int) -> Vector3:
			var a := TAU * i / 8.0
			return Vector3(cos(a) * rows[y][1], rows[y][0], sin(a) * rows[y][1])
		for y in rows.size() - 1:
			for i in 8:
				RiseFx._face(st, [at.call(y, i), at.call(y, i + 1), at.call(y + 1, i + 1), at.call(y + 1, i)])
		st.generate_normals())


## `count` claws in a ring `r` wide at height `y`, all hooked toward the middle.
func _claw_ring(count: int, r: float, y: float, tall: float, delay := 0.0) -> Array:
	var out := []
	for i in count:
		var a := TAU * (i + 0.5) / count
		var here := Vector3(cos(a) * r, y, sin(a) * r)
		# The claw's own +X looks back at the middle.
		out.append([Transform3D(Basis(Vector3.UP, PI - a) * Basis(Vector3.BACK, -0.35) * Basis.from_scale(Vector3.ONE * tall), here), delay + 0.025 * (i % 4)])
	return out


## Three slanted scratches side by side, facing the camera.
func _scratches(root: Node3D, green: Color, size: float, flip: bool, life := 0.32) -> void:
	var marks := []
	for i in 3:
		var side := (i - 1) * 0.3 * size
		var lean := (0.6 if flip else -0.6) + 0.07 * (i - 1)
		var tall := size * (1.0 if i == 1 else 0.78)
		var way := Basis(Vector3.RIGHT, -0.6) * Basis(Vector3.BACK, lean) * Basis.from_scale(Vector3.ONE * tall)
		marks.append([Transform3D(way, Vector3(side, 0.25 + 0.05 * (i - 1), 0.8) - way.y * 0.5), 0.03 * i, 0.17 * size])
	StrandFx.up(root, StrandFx.line(), StrandFx.tint(green), marks, life, {"draw_time": 0.09, "taper": 1.0, "strength": 1.2})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"claw_rake":
			# He throws himself forward: hind feet kick the dust back.
			_dust(root, PuffFx.ring(9, 0.6 * sc, 0.75, 2.0, 0.6), 0.6)
			_crumbs(root, 5, Vector3(0, 0.15, 0))
		"wet_ring":
			# The tap opens: water splashes out round his feet.
			_drops(root, 9, Vector3(0, 0.9 * sc, 0), {"out": 1.6, "up": 2.6})
		"belly_print":
			_dust(root, PuffFx.ring(8, 0.55 * sc, 0.8, 1.6, 0.9), 0.6)
			_crumbs(root, 6, Vector3(0, 0.15, 0), {"up": 4.5})
		"roll_track":
			# He tucks in and spins up on the spot.
			_dust(root, PuffFx.ring(12, 0.75 * sc, 1.0, 2.8, 0.7), 0.8)
			StrandFx.up(root, StrandFx.hoop(), StrandFx.tint(rec.accent), [[Transform3D(Basis.from_scale(Vector3.ONE * 0.95 * sc), Vector3(0, 0.12, 0)), 0.0, 0.26]],
				0.45, {"swell": Vector2(1.5, 0.75), "taper": 0.0, "spin": 6.0, "beads": 3.0})
			_crumbs(root, 8, Vector3(0, 0.2, 0))
		_:
			_dust(root, PuffFx.ring(9, 0.6 * sc, 0.8, 1.2, 0.8), 0.7)


func _drops(root: Node3D, count: int, at: Vector3, opts := {}) -> void:
	TossFx.fling(root, drop(), WATER, WATER_PALE, count, at, {"size": 0.17, "heat": 0.35, "out": 1.8, "up": 2.8,
		"gravity": 9.0, "life": 0.75, "rough": 0.1, "metal": 0.0, "spin": 0.5}.merged(opts, true))


## Soak: beads of water stand on his hide and soft green rings climb off him,
## one for each half second he drinks.
func acted(ev: Dictionary, u, _root: Node3D, rec: Dictionary) -> void:
	if rec.ground != "wet_ring" or not is_instance_valid(u):
		return
	var life := maxf(float(ev.get("dur", 0.0)), 2.0)
	var on := AbilityFx.attach_root(u, life + 0.6)
	if on == null:
		return
	var sc := AbilityFx._scale(u)
	var beads := []
	for i in 18:
		var a := i * 2.39996
		var y := 0.35 + 1.05 * RiseFx.odd(i * 3)
		var r := 0.78 * sqrt(maxf(0.15, 1.0 - pow((y - 0.8) / 0.95, 2.0)))
		var size := 0.15 + 0.1 * RiseFx.odd(i * 5)
		beads.append([Transform3D(Basis.from_scale(Vector3.ONE * size * sc), Vector3(cos(a) * r, y, sin(a) * r) * sc), life * 0.45 * RiseFx.odd(i * 7)])
	RiseFx.up(on, drop(), WATER, WATER_PALE, beads, life, 0.35)
	var hoops := []
	for i in int(life / 0.5):
		hoops.append([Transform3D(Basis.from_scale(Vector3.ONE * 1.0 * sc), Vector3(0, 0.1, 0)), 0.5 * i, 0.16 * sc])
	StrandFx.up(on, StrandFx.hoop(), StrandFx.tint(rec.accent), hoops, 0.9, {"climb": 1.7, "swell": Vector2(1.05, 0.7), "taper": 0.0, "beads": 6.0, "bead_speed": 0.6, "strength": 0.75})


## Belly Flop's shield: dust baked hard round him.
func aura(root: Node3D, rec: Dictionary, life: float, sc: float) -> void:
	var plates := []
	for i in 7:
		var a := TAU * i / 7.0
		var at := Vector3(sin(a), 0, cos(a)) * 0.95 * sc + Vector3(0, (0.3 + 0.35 * (i % 2)) * sc, 0)
		plates.append([Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3(0.34, 0.4, 0.14) * sc), at), 0.03 * i])
	RiseFx.up(root, RiseFx.rock(), CRUST, CRUST_PALE, plates, life, 0.05)
	StrandFx.up(root, StrandFx.hoop(), StrandFx.tint(rec.accent), [[Transform3D(Basis.from_scale(Vector3.ONE * 1.05 * sc), Vector3(0, 0.55 * sc, 0)), 0.1, 0.1]],
		life, {"taper": 0.0, "beads": 5.0, "bead_speed": 0.8, "strength": 0.6})


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	match rec.ground:
		"claw_rake":
			_scratches(root, rec.color, 1.35 * sc, Engine.get_process_frames() % 2 == 0)
		"belly_print", "roll_track":
			_crumbs(root, 5, Vector3.ZERO, {"up": 2.6, "deck": 0.05})


func land(area, root: Node3D, rec: Dictionary, _mat: ShaderMaterial) -> void:
	var r: float = area.radius
	match rec.ground:
		"belly_print":
			# The floor cracks into slabs under his stomach and the dust goes out
			# in one flat ring.
			RiseFx.up(root, RiseFx.slab(), CRUST, CRUST_PALE, RiseFx.ring(9, r * 0.62, Vector3(r * 0.3, r * 0.13, r * 0.26), 0.8, 0.0, 0.5), 0.8, 0.04)
			_dust(root, PuffFx.ring(18, r * 0.55, r * 0.5, r * 1.9, 0.5), 0.85, 0.65)
			_crumbs(root, 14, Vector3(0, 0.2, 0), {"out": r * 1.6, "up": 4.6, "ring": r * 0.4, "size": 0.18})
			AbilityFx.shock_ring(root, Vector3(0, 0.05, 0), rec.accent, r, 0.4, 0.07)
		"roll_track":
			# He uncurls: a wall of green rolls out and lifts everything.
			var hoops := []
			for i in 4:
				hoops.append([Transform3D(Basis.from_scale(Vector3.ONE * r), Vector3(0, 0.12 + 0.34 * i, 0)), 0.03 * i, 0.42 - 0.08 * i])
			StrandFx.up(root, StrandFx.hoop(), StrandFx.tint(rec.color), hoops, 0.6, {"swell": Vector2(0.18, 1.0), "taper": 0.0, "climb": 0.6, "strength": 1.15})
			AbilityFx.shock_ring(root, Vector3(0, 0.05, 0), rec.accent, r, 0.5, 0.08)
			_dust(root, PuffFx.ring(20, r * 0.5, r * 0.45, r * 1.7, 1.2), 1.0, 0.6)
			_crumbs(root, 18, Vector3(0, 0.3, 0), {"out": r * 1.4, "up": 6.5, "ring": r * 0.35, "size": 0.2})


func moment(what: String, ev: Dictionary, _u, target, root: Node3D, rec: Dictionary) -> void:
	match what:
		"grab":
			# Claws close round whoever he holds and stay for as long as he does.
			var life := float(ev.get("dur", 1.25))
			var on: Node3D = AbilityFx.attach_root(target, life + 0.3) if target != null else root
			if on == null:
				return
			var sc := AbilityFx._scale(target) if target != null else 1.0
			RiseFx.up(on, claw(), CLAW, CLAW_PALE, _claw_ring(8, 0.95 * sc, 0.02, 0.5 * sc), life, 0.12)
			StrandFx.up(on, StrandFx.hoop(), StrandFx.tint(rec.color), [[Transform3D(Basis.from_scale(Vector3.ONE * 0.95 * sc), Vector3(0, 0.1, 0)), 0.0, 0.26]],
				life, {"swell": Vector2(1.35, 1.0), "taper": 0.0, "beads": 8.0, "bead_speed": -0.8})
			_dust(root, PuffFx.ring(8, 0.6, 0.6, 1.8, 0.7), 0.55)
		"lap":
			# He drinks out of his own puddle: it jumps up round him.
			_drops(root, 16, Vector3(0, 0.1, 0), {"out": 1.2, "up": 4.2, "ring": 0.9, "size": 0.2})
		"slick":
			_drops(root, 20, Vector3(0, 0.1, 0), {"out": 3.2, "up": 3.0, "ring": 0.6, "size": 0.2})
		"passive":
			# He dries out: the dust drops off him in a sheet.
			var puffs := PuffFx.ring(12, 0.55, 0.7, 0.7, -0.4)
			for p: Array in puffs:
				p[0] += Vector3(0, 1.1, 0)
			_dust(root, puffs, 0.9)
			_dust(root, PuffFx.ring(14, 0.7, 0.8, 1.9, 0.3, 0.12), 1.0)
			_crumbs(root, 16, Vector3(0, 1.0, 0), {"out": 1.1, "up": 1.2, "ring": 0.6, "life": 0.9})
		"uncurl":
			# Water gets in and he swells back: the husk pops off.
			_crumbs(root, 18, Vector3(0, 0.7, 0), {"out": 3.4, "up": 4.2, "ring": 0.5, "size": 0.18})
			_drops(root, 10, Vector3(0, 0.8, 0), {"up": 4.0})
			_dust(root, PuffFx.ring(10, 0.6, 0.8, 2.4, 0.8), 0.7)
			var hoops := []
			for i in 3:
				hoops.append([Transform3D(Basis.from_scale(Vector3.ONE * 1.2), Vector3(0, 0.15 + 0.4 * i, 0)), 0.07 * i, 0.24])
			StrandFx.up(root, StrandFx.hoop(), StrandFx.tint(rec.accent), hoops, 0.7, {"swell": Vector2(0.4, 1.3), "climb": 1.2, "taper": 0.0})


## The puddle he leaves: a sheet of water as wide as it counts, rings running
## out over it, and a drop now and then. It hurts nobody, so it has no teeth.
func puddle_look(z: TardigradeKit.Puddle, rec: Dictionary, delta: float) -> void:
	var look: Dictionary = z.get_meta("look", {})
	if look.is_empty():
		var sheet := CylinderMesh.new()
		sheet.top_radius = z.radius
		sheet.bottom_radius = z.radius
		sheet.height = 0.02
		sheet.radial_segments = 40
		sheet.rings = 1
		look.water = StandardMaterial3D.new()
		look.water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		look.water.albedo_color = puddle_color()
		look.water.roughness = 0.08
		look.water.metallic_specular = 0.9
		AbilityFx._mesh(z, sheet, look.water, Vector3(0, 0.035, 0), Vector3.ZERO)
		look.rings = AbilityFx.ground_decal(z, Vector3.ZERO, rec, z.radius, Color(rec.accent), "wet_ring")
		AbilityFx.mark_zone(look.rings, z.team, null)
		look.rings.set_shader_parameter("hostile", 0.0)
		# It hurts nobody, so its rim is only wet, not a warning.
		look.rings.set_shader_parameter("edge_color", Color(puddle_color(), 1.0).lightened(0.35))
		look.next = 0.0
		z.set_meta("look", look)
	var on := clampf((z.total - z.left) / 0.25, 0.0, 1.0) * clampf(z.left / 0.6, 0.0, 1.0)
	look.water.albedo_color.a = puddle_color().a * on
	look.rings.set_shader_parameter("fade", 0.8 * on)
	look.next -= delta
	if look.next <= 0.0 and z.left > 0.8:
		look.next = 0.7
		var spray := Node3D.new()
		z.add_child(spray)
		_drops(spray, 3, Vector3(0, 0.05, 0), {"out": z.radius * 0.6, "up": 1.6, "ring": z.radius * 0.5, "size": 0.11})
		spray.create_tween().tween_callback(spray.queue_free).set_delay(1.2)


func puddle_color() -> Color:
	return Color(WATER, 0.55)


## The lunge and the roll leave dust; the hop leaves none in the air.
func dash(u, rec: Dictionary) -> bool:
	if rec.ground == "claw_rake":
		var t := PuffFx.trail(u, DUST[0], DUST[1], 0.5)
		if t != null:
			t.size = 0.5
			t.count = 2
			t.dashing = true
	return true


## The ball's trail: dust thrown out behind and to both sides. Called every 0.7 m.
func roll_dust(at: Vector3, way: Vector3, _rec: Dictionary) -> void:
	var root := AbilityFx.spawn_root(Vector3(at.x, 0.0, at.z), 1.0)
	if root == null:
		return
	var side := Vector3(-way.z, 0.0, way.x)
	var puffs := []
	for i in 5:
		var s := (i % 2) * 2.0 - 1.0
		puffs.append([side * s * (0.3 + 0.25 * RiseFx.odd(i)) - way * 0.4 + Vector3(0, 0.2, 0), side * s * (0.9 + RiseFx.odd(i * 3)) - way * 1.3 + Vector3(0, 0.7 + 0.5 * RiseFx.odd(i * 5), 0),
			0.62 + 0.3 * RiseFx.odd(i * 7), 0.03 * i])
	_dust(root, puffs, 0.8, 0.6)
	_crumbs(root, 3, Vector3(0, 0.1, 0), {"aim": -way + Vector3.UP * 0.8, "size": 0.1})


## The ring under the dried-out ball. The kit empties it by setting `left`.
func timer_ring(radius: float) -> MeshInstance3D:
	var ring := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * (radius + 0.75) * 2.0
	ring.mesh = plane
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.position.y = 0.09
	var mat := ShaderMaterial.new()
	mat.shader = RING_SHADER
	if SkinKit.painting != null:
		mat.set_shader_parameter("lit", SkinKit.toned(LIT[0]))
		mat.set_shader_parameter("spent", SkinKit.toned(LIT[1]))
	ring.material_override = mat
	return ring
