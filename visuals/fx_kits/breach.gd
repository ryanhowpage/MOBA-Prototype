extends FxKit
## Breach's effects: shaped charges, a ram that buckles the deck, armor that
## slams shut, and a hull torn open from the inside.

const ARMOR := Color("59616E")
const AMBER := Color("FFB13C")
const DECK := Color("5C6070")
## The charge's blast, and the ultimate's, which burns magenta at its edge.
const BLAST := ["CC3E08", "FF9A2A", "FFEDB0"]
const HULL := ["C80E62", "FF7A34", "FFEFB8"]
const SOOT := [Color("26211F"), Color("8C7360")]
const DUST := [Color("56575F"), Color("BDB8AE")]


func _init() -> void:
	shader = preload("res://visuals/fx_kits/breach.gdshader")
	grounds = ["run_up", "charge_ring", "ripple", "hull_plating", "torn_hull"]
	motes = false


func _smoke(root: Node3D, puffs: Array, life := 0.9, thick := 0.6, glow := 0.0) -> void:
	PuffFx.burst(root, SOOT[0], SOOT[1], puffs, life, thick, {"glow": glow})


func _dust(root: Node3D, puffs: Array, life := 0.8, thick := 0.55) -> void:
	PuffFx.burst(root, DUST[0], DUST[1], puffs, life, thick)


## Torn deck plates standing on edge, their lips lit by the blast.
func _torn(root: Node3D, pieces: Array, life: float, edge := AMBER) -> void:
	RiseFx.up(root, RiseFx.slab(), DECK, edge, pieces, life, 0.6, 0.86)


func _scrap(root: Node3D, count: int, at: Vector3, opts := {}) -> void:
	TossFx.fling(root, RiseFx.slab(), ARMOR, Color("FF8A30"), count, at, {"size": 0.24, "out": 4.0, "up": 5.0, "heat": 0.55, "life": 0.9}.merged(opts, true))


## A fireball `r` wide: tongues thrown out every way from one point, and soot
## rolling up out of it.
func _fireball(root: Node3D, r: float, colors: Array, life := 0.5) -> void:
	var tongues := []
	for i in 13:
		var a := i * 2.39996
		var lift := 0.15 + 0.75 * RiseFx.odd(i * 3)
		var way := Vector3(cos(a), lift, sin(a)).normalized()
		tongues.append([way * r * 0.12 + Vector3(0, r * 0.12, 0), r * 0.75, r * (0.75 + 0.3 * RiseFx.odd(i)), 0.03 * RiseFx.odd(i * 7), way])
	# The last goes straight up, so the embers do as well.
	tongues.append([Vector3.ZERO, r * 0.9, r * 1.1, 0.0, Vector3.UP])
	FlameFx.light(root, colors, tongues, life)
	_smoke(root, PuffFx.ring(9, r * 0.35, r * 0.7, r * 1.5, r * 1.5, 0.08), life + 0.5, 0.5, 0.2)


## `count` slabs of armor that shoot in from outside and lock round the body.
func _plates(root: Node3D, count: int, r: float, size: Vector3, life: float, turn := 0.0) -> Node3D:
	var ring := Node3D.new()
	root.add_child(ring)
	RiseFx.up(ring, RiseFx.plate(), ARMOR, AMBER, RiseFx.ring(count, r, size, 0.12, 0.0, 0.0), life, 1.0, 0.86)
	ring.scale = Vector3(1.8, 1.0, 1.8)
	var tw := ring.create_tween()
	tw.tween_property(ring, "scale", Vector3.ONE, 0.2).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	if turn != 0.0:
		ring.create_tween().tween_property(ring, "rotation:y", turn * life, life)
	return ring


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"charge_ring":
			FlameFx.light(root, BLAST, FlameFx.ring(6, 0.6 * sc, 0.8, 1.3 * sc), 0.4)
			_smoke(root, PuffFx.ring(9, 0.6 * sc, 1.0, 3.0, 0.9), 0.8, 0.5)
		"ripple":
			# The ram comes down: the ripple itself is the landing.
			_scrap(root, 6, Vector3(0, 0.2, 0), {"size": 0.2, "up": 4.0})
			_torn(root, RiseFx.ring(6, 0.6 * sc, Vector3(0.45, 0.45, 0.5) * sc, 0.5), 0.4)
		"hull_plating":
			_plates(root, 7, 1.15 * sc, Vector3(0.8, 1.35, 0.7) * sc, 0.6)
			_dust(root, PuffFx.ring(9, 1.0 * sc, 0.8, 1.6, 0.6, 0.12), 0.7)
		"torn_hull":
			FlameFx.light(root, HULL, FlameFx.ring(9, 0.8 * sc, 1.0, 1.9 * sc), 0.5)
			_smoke(root, PuffFx.ring(12, 0.8 * sc, 1.3, 3.6, 1.2), 1.0, 0.55)
			_torn(root, RiseFx.ring(7, 0.9 * sc, Vector3(0.6, 0.65, 0.6) * sc, 0.7), 0.6, Color("FF6A3C"))
		_:
			_plates(root, 5, 0.85 * sc, Vector3(0.62, 0.7, 0.6) * sc, 0.55)
			_smoke(root, PuffFx.ring(5, 0.6 * sc, 0.6, 1.4, 0.7, 0.15), 0.6, 0.4)


func land(area, root: Node3D, rec: Dictionary, _mat: ShaderMaterial) -> void:
	var r: float = area.radius
	match rec.ground:
		"ripple":
			# The deck itself rolls outward, plate after plate, ahead of the air.
			for i in 3:
				_torn(root, RiseFx.ring(7 + 4 * i, r * (0.36 + 0.27 * i), Vector3(r * 0.25, r * (0.34 - 0.04 * i), r * 0.26), 0.5, 0.08 * i, 0.15), 0.5)
			var flat := Basis.from_scale(Vector3(r, 1, r))
			StrandFx.up(root, StrandFx.hoop(), ["C07A28", "FFD9A0", "FFFFFF"], [[Transform3D(flat, Vector3(0, 0.35, 0)), 0.0, 0.42], [Transform3D(flat, Vector3(0, 0.8, 0)), 0.05, 0.2]],
				0.42, {"swell": Vector2(0.2, 1.0)})
			_dust(root, PuffFx.ring(20, r * 0.35, r * 0.45, r * 2.0, 0.8), 0.7, 0.6)
			_scrap(root, 10, Vector3(0, 0.2, 0), {"size": 0.2, "out": r * 1.8, "up": 3.0, "heat": 0.4, "ring": r * 0.3})
		"torn_hull":
			# Hull plating peels back round the hole like a tin lid.
			_petals(root, RiseFx.ring(9, r * 0.60, Vector3(r * 0.36, r * 0.46, r * 0.36), 0.75, 0.02, 0.25), 1.15)
			_petals(root, RiseFx.ring(13, r * 0.86, Vector3(r * 0.24, r * 0.26, r * 0.24), 0.95, 0.08, 0.35, 0.2), 1.05)
			_fireball(root, r * 0.85, HULL, 0.65)
			FlameFx.light(root, HULL, FlameFx.ring(11, r * 0.72, r * 0.32, r * 0.42, 0.12), 0.8)
			_smoke(root, PuffFx.ring(16, r * 0.7, r * 0.5, r * 1.1, 1.8, 0.1), 1.15, 0.5)
			_scrap(root, 22, Vector3(0, 0.5, 0), {"out": r * 1.5, "up": 8.0, "size": 0.34, "life": 1.1, "ring": r * 0.3})
		_:
			# The shaped charge on the ram goes off.
			_fireball(root, r * 0.95, BLAST)
			_torn(root, RiseFx.ring(10, r * 0.74, Vector3(r * 0.36, r * 0.4, r * 0.36), 0.7), 0.8)
			_scrap(root, 13, Vector3(0, 0.5, 0), {"out": r * 2.4})
			_dust(root, PuffFx.ring(12, r * 0.7, r * 0.55, r * 1.4, 0.8), 0.9)


## Plating torn into points, its edges still glowing.
func _petals(root: Node3D, pieces: Array, life: float) -> void:
	var mesh := RiseFx.cut("petal", PackedVector2Array([Vector2(-0.5, 0), Vector2(-0.46, 0.42), Vector2(-0.24, 0.62), Vector2(-0.2, 0.9), Vector2(0.06, 0.74),
		Vector2(0.2, 1.0), Vector2(0.3, 0.6), Vector2(0.48, 0.44), Vector2(0.5, 0)]), 0.16, 0.5)
	RiseFx.up(root, mesh, DECK, Color("FF6A34"), pieces, life, 1.5, 0.68)


## Assault Plating: heavy armor stands round the body, turning, until it is spent.
func aura(root: Node3D, _rec: Dictionary, life: float, sc: float) -> void:
	_plates(root, 6, 1.1 * sc, Vector3(0.78, 0.95, 0.7) * sc, life, 0.7)


func help(root: Node3D, _rec: Dictionary, sc: float, _u, _src) -> bool:
	_plates(root, 5, 0.9 * sc, Vector3(0.6, 0.65, 0.6) * sc, 0.6)
	return false


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	if rec.ground in ["charge_ring", "torn_hull"]:
		FlameFx.light(root, HULL if rec.ground == "torn_hull" else BLAST, FlameFx.ring(5, 0.25 * sc, 0.6 * sc, 1.0 * sc), 0.35, Vector2.ZERO, false)
	_scrap(root, 6, Vector3.ZERO, {"size": 0.18, "up": 3.0})


## The ram: a steel hammer face behind three rings of charge.
func _ram(w: float, glow: Color) -> Node3D:
	var out := Node3D.new()
	var steel := DarkRelay.hull_mat(ARMOR)
	var dark := DarkRelay.hull_mat(ARMOR.darkened(0.35))
	var lit := DarkRelay.glow_mat(glow, 2.4)
	var along := Vector3(90, 0, 0)
	AbilityFx._mesh(out, AbilityFx._cyl(w * 0.3, w * 0.9), dark, Vector3(0, 0, 0), along)
	for i in 3:
		var ring := TorusMesh.new()
		ring.inner_radius = w * 0.29
		ring.outer_radius = w * (0.40 + 0.03 * i)
		ring.rings = 20
		ring.ring_segments = 8
		AbilityFx._mesh(out, ring, lit, Vector3(0, 0, w * (-0.3 + 0.27 * i)), along)
	var face := AbilityFx._cyl(w * 0.5, w * 0.26)
	face.top_radius = w * 0.42
	face.radial_segments = 8
	AbilityFx._mesh(out, face, steel, Vector3(0, 0, w * 0.52), along)
	return out


func dash(u, rec: Dictionary) -> bool:
	var sc := AbilityFx._scale(u)
	var deep: bool = rec.ground == "torn_hull"
	var fire: Array = HULL if deep else BLAST
	var lead := WakeFx.lead(u, 0.85 * sc)
	if lead != null:
		var ram := _ram((1.35 if deep else 1.05) * sc, Color("FF5A2A") if deep else AMBER)
		ram.position = Vector3(0, 0, 0.95 * sc)
		lead.add_child(ram)
		# Air burning off the face of the ram, and the jets behind.
		var flames := []
		for s: float in [-1.0, 1.0]:
			flames.append([Vector3(s * 0.45, 0, 1.3) * sc, 0.8 * sc, (2.2 if deep else 1.5) * sc, -0.3, Vector3(s * 0.45, 0.25, -1).normalized()])
			flames.append([Vector3(s * 0.25, 0.2, -0.5) * sc, 0.7 * sc, (2.6 if deep else 1.8) * sc, -0.3, Vector3(s * 0.05, 0.05, -1).normalized()])
		FlameFx.light(lead, fire, flames, 60.0, Vector2.ZERO, false)
	WakeFx.behind(u, 1.3 if deep else 1.0, func(root: Node3D, way: Vector3, n: int) -> void:
		var side := way.cross(Vector3.UP)
		_smoke(root, [[side * 0.3 + Vector3(0, 0.3, 0), side * 1.8 + Vector3.UP * 1.0, 1.1, 0.0], [-side * 0.3 + Vector3(0, 0.3, 0), -side * 1.8 + Vector3.UP * 0.7, 1.0, 0.05]], 0.8, 0.45)
		var lips := []
		for k: float in [-1.0, 1.0]:
			# Peeled up and out, each a little askew.
			var out := side * k
			var tip := Basis(Vector3.UP, atan2(out.x, out.z) + 0.9 * (RiseFx.odd(n * 5 + int(k)) - 0.5)) * Basis(Vector3.RIGHT, 0.6)
			lips.append([Transform3D(tip * Basis.from_scale(Vector3(0.6, (0.62 if deep else 0.48) * (0.7 + 0.6 * RiseFx.odd(n * 3 + int(k))), 0.6)), out * 0.5 + way * 0.25 * k), 0.02])
		_torn(root, lips, 0.6, Color("FF6A3C") if deep else AMBER)
		if deep:
			FlameFx.light(root, fire, [[side * 0.35, 0.7, 1.0, 0.02, (Vector3.UP - way * 0.5).normalized()], [-side * 0.35, 0.7, 0.9, 0.05, (Vector3.UP - way * 0.5).normalized()]], 0.5, Vector2.ZERO, false))
	return true
