extends "res://visuals/fx_kits/regolith.gd"
## Bone Digger (Regolith): every hole he makes has something in it. Ribs and
## backbones come up with the rock, amber takes the ore's place, and each find
## gets its label. Presentation only.

const Finds := preload("res://visuals/fx_kits/skins/finds.gd")
const SAND := [Color("8A7354"), Color("F4E6C6")]
const CLAY := Color("8C6A44")
const CLAY_LIT := Color("E8CFA0")


func _dust(root: Node3D, puffs: Array, life := 0.9, thick := 0.6) -> void:
	Finds.own(func() -> void: PuffFx.burst(root, SAND[0], SAND[1], puffs, life, thick * 0.85))


## Every other rock is a bone: a rib if it stands tall, a backbone if not.
func _rocks(root: Node3D, pieces: Array, life: float) -> void:
	var rocks := []
	var ribs := []
	var links := []
	for i in pieces.size():
		var at: Transform3D = pieces[i][0]
		var s := at.basis.get_scale()
		if i % 2 == 0:
			rocks.append([at.scaled_local(Vector3(0.9, 0.62, 0.9)), pieces[i][1]])
		elif s.y > s.x * 1.25:
			# It arches in over the hole, whichever way the rock leaned.
			var out := Vector3(at.origin.x, 0, at.origin.z)
			var a := atan2(out.x, out.z) if out.length() > 0.05 else 0.0
			var thick := clampf(s.y * 1.05, 0.5, 2.2)
			ribs.append([Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3(thick, s.y * 1.5, thick * 0.75)), at.origin), pieces[i][1]])
		else:
			links.append([Transform3D(at.basis.orthonormalized() * Basis.from_scale(Vector3.ONE * clampf(s.length() * 0.62, 0.25, 0.8)), at.origin), pieces[i][1]])
	Finds.own(func() -> void: RiseFx.up(root, RiseFx.rock(), CLAY, CLAY_LIT, rocks, life, 0.05))
	if not ribs.is_empty():
		Finds.stand(root, Finds.rib(), ribs, life, {"sway": 0.02})
	if not links.is_empty():
		Finds.stand(root, Finds.vertebra(), links, life, {"sway": 0.02})


func _throw(root: Node3D, count: int, at: Vector3, opts := {}) -> void:
	var size: float = opts.get("size", 0.24)
	Finds.own(func() -> void:
		TossFx.fling(root, RiseFx.rock(), CLAY, CLAY_LIT, maxi(count / 2, 2), at, {"size": size, "heat": 0.0, "out": 3.2, "up": 5.0, "gravity": 14.0, "life": 0.95, "rough": 0.95, "metal": 0.0}.merged(opts, true)))
	if size < 0.12:
		return
	var out: float = opts.get("out", 3.2)
	var up: float = opts.get("up", 5.0)
	Finds.throw(root, Finds.bone(), clampi(count / 3, 2, 6), at, out, up, size * 2.2, opts.get("life", 0.95))
	if count > 8:
		Finds.throw(root, Finds.vertebra(), 3, at, out * 0.8, up * 1.1, size * 1.7, opts.get("life", 0.95))


func _labels(root: Node3D, count: int, r: float, size: float, life: float, delay := 0.0) -> void:
	var spots := []
	for i in count:
		var a := TAU * (i + 0.5) / count + 0.3
		# They all face the reader, more or less.
		spots.append([Transform3D(Basis(Vector3.UP, 0.5 * (RiseFx.odd(i * 3) - 0.5)) * Basis(Vector3.RIGHT, -0.25) * Basis.from_scale(Vector3.ONE * size), Vector3(sin(a) * r, 0, cos(a) * r)), delay + 0.05 * i])
	Finds.stand(root, Finds.label(), spots, life)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	super(root, rec, sc)
	match rec.ground:
		"ram_track":
			_rocks(root, RiseFx.ring(8, 0.95 * sc, Vector3(0.35, 0.7, 0.35) * sc, 0.4), 0.55)
		"ore_plate":
			Finds.stand(root, Finds.rib(), Finds.ring(8, 0.85 * sc, 1.25 * sc), 0.7)
		"charge_pit":
			_labels(root, 2, 0.95 * sc, 0.6 * sc, 0.7)
		"ore_seam":
			Finds.stand(root, Finds.vertebra(), Finds.ring(7, 0.8 * sc, 0.45 * sc), 0.8)
			_labels(root, 2, 1.0 * sc, 0.7 * sc, 0.95, 0.1)


## The site is marked out before it blows.
func warn(area, tel: Node3D, rec: Dictionary) -> void:
	super(area, tel, rec)
	if rec.ground == "charge_pit":
		_labels(tel, 4, area.radius * 0.72, 0.6, area.delay + 0.1)


func land(area, root: Node3D, rec: Dictionary, mat: ShaderMaterial) -> void:
	super(area, root, rec, mat)
	var r: float = area.radius
	if rec.ground == "charge_pit":
		# A whole rib cage comes up with the blast.
		Finds.stand(root, Finds.rib(), Finds.ring(10, r * 0.55, r * 0.85, 0.0, 0.05, 0.2), 0.95, {"sway": 0.02})
	elif rec.ground == "bore_hole":
		Finds.stand(root, Finds.rib(), Finds.ring(12, r * 0.72, r * 0.75, 0.0, 0.12, 0.25), 1.1, {"sway": 0.02})
		_labels(root, 3, r * 0.8, 0.8, 0.8, 0.4)


## Ore Plating: a cage of ribs and amber turns round him.
func aura(root: Node3D, _rec: Dictionary, life: float, sc: float) -> void:
	var ring := Node3D.new()
	root.add_child(ring)
	var ribs := []
	var links := []
	var amber := []
	for i in 8:
		var a := TAU * i / 8.0
		var at := Vector3(sin(a), 0, cos(a)) * sc
		if i % 2 == 0:
			ribs.append([Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3(1.0, 0.95, 0.6) * sc), at * 1.05 + Vector3(0, 0.3 * sc, 0)), 0.03 * i])
			amber.append([Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.25) * Basis.from_scale(Vector3(0.15, 0.4, 0.15) * sc), at * 1.1 + Vector3(0, 0.25 * sc, 0)), 0.03 * i])
		else:
			links.append([Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3.ONE * 0.36 * sc), at + Vector3(0, 0.55 * sc, 0)), 0.03 * i])
	Finds.stand(ring, Finds.rib(), ribs, life, {"sway": 0.02})
	Finds.stand(ring, Finds.vertebra(), links, life, {"sway": 0.08})
	_ore(ring, amber, life)
	var tw := ring.create_tween().set_loops()
	tw.tween_property(ring, "rotation:y", TAU, 5.0).from(0.0)


func hit(root: Node3D, rec: Dictionary, _sc: float, _u, _src) -> void:
	if rec.ground in ["ram_track", "bore_hole"]:
		_throw(root, 6, Vector3.ZERO, {"size": 0.18, "up": 3.0, "deck": 0.05})


## The bit is a bone cone wound with teeth, point along +Z.
func _drill(w: float) -> Node3D:
	var out := Node3D.new()
	var spin := MeshInstance3D.new()
	spin.mesh = PropFx.made("bone_digger_drill", func(st: SurfaceTool) -> void:
		Finds.tube(st, [Vector3(0, 0, -0.05), Vector3(0, 0, 0.2), Vector3(0, 0, 0.7), Vector3(0, 0, 1.2), Vector3(0, 0, 1.55)], [0.5, 0.46, 0.33, 0.17, 0.01], Finds._blend("C09A62", "FFF4DC", 0.08), 9)
		for i in 16:
			var u := (i / 2) / 8.0
			var a := PI * (i % 2) + u * 5.4
			var way := Vector3(cos(a), sin(a), 0)
			var at := way * 0.46 * (1.0 - u * 0.9) + Vector3(0, 0, 0.08 + 1.25 * u)
			var long := 0.30 * (1.0 - 0.5 * u)
			Finds.tube(st, [at - way * 0.05, at + way * long * 0.6 + Vector3(0, 0, long * 0.35), at + way * long + Vector3(0, 0, long * 0.9)], [0.085 * (1.0 - 0.4 * u), 0.055 * (1.0 - 0.4 * u), 0.004], Finds._blend("FFB850", "FFF8E6", 0.35), 5))
	var mat := ShaderMaterial.new()
	mat.shader = PropFx.SHADER
	spin.material_override = mat
	spin.scale = Vector3.ONE * w
	out.add_child(spin)
	var tw := spin.create_tween().set_loops()
	tw.tween_property(spin, "rotation:z", TAU, 0.22).from(0.0)
	return out


## Only the tag was showing, and now not even that (the model's own recall).
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	_dust(root, PuffFx.ring(12, 0.5 * sc, 0.8 * sc, 1.8, 0.7), 1.3, 0.6)
	_throw(root, 6, Vector3(0, 0.2, 0), {"out": 1.4, "up": 3.2, "size": 0.2})
	return true


## The pile has settled and its label has dropped (the model's own death).
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	_dust(root, PuffFx.ring(10, 0.7 * sc, 0.7 * sc, 1.6, 0.4, 0.45), 1.0, 0.5)
	MomentKit.later(root, VoyagerMoments.BODY_GONE, func() -> void:
		SkinKit.painting = null
		_dust(root, PuffFx.ring(12, 0.6 * sc, 0.9 * sc, 1.2, 0.6), 1.3, 0.55)
		Finds.stand(root, Finds.vertebra(), Finds.ring(5, 0.5 * sc, 0.4 * sc), 0.9)
		_labels(root, 1, 0.6 * sc, 0.8 * sc, 1.2, 0.15))
	return true
