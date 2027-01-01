extends "res://visuals/fx_kits/lumen.gd"
## Guardian Angel (Lumen): soft white feathers and round halos. Paper feathers
## and one pair of wings in its first form, porcelain ones edged in lilac in its
## second, and three pairs of light in its third. Heals keep their crosses, so
## they still read as heals. Presentation only.

const Winter := preload("res://visuals/fx_kits/skins/winter.gd")
const HALO := ["B8822A", "FFDF96", "FFFFFF"]
const VIOLET := ["6A4AC0", "CDBBFF", "FFFFFF"]
const PAIRS := [1, 1, 3]


static func _tone(f: int) -> Array:
	return VIOLET if f == 1 else HALO


## Halos: `count` rings one over the other, the way each form wears them.
static func _rings(root: Node3D, f: int, r: float, y: float, life: float, count := 1, delay := 0.0) -> void:
	var rows := []
	for i in count:
		rows.append([y + 0.32 * i, r * (1.0 - 0.14 * i), 0.24 - 0.04 * i, delay + 0.08 * i])
	Winter.hoops(root, HALO, rows, life, {"beads": 3.0 + 3.0 * f, "bead_speed": 0.8, "swell": Vector2(0.6, 1.0)})
	if f > 0:
		Winter.hoops(root, _tone(f), [[y, r * 1.16, 0.08, delay + 0.05]], life, {"swell": Vector2(0.6, 1.0)})


func _crosses(root: Node3D, sc: float, count: int, size: float, life: float) -> void:
	var signs := []
	for i in count:
		var a := TAU * (i + 0.3) / count
		var near := maxf(sin(a), 0.0)
		signs.append([StrandFx.facing(Vector3(cos(a) * 0.85, 0.7 + 0.7 * RiseFx.odd(i * 3 + 2) - 0.3 * near, sin(a) * 0.6) * sc, size * sc * (0.75 + 0.5 * RiseFx.odd(i * 5))), 0.08 * i, 0.15 * sc])
	StrandFx.up(root, _cross(), HALO, signs, life, {"climb": 1.0 * sc, "taper": 0.0, "swell": Vector2(0.4, 1.0)})


func _flare(root: Node3D, at: Vector3, size: float, life: float) -> void:
	var rays := []
	for i in 8:
		var a := PI / 4.0 * i
		rays.append([at, Basis(Vector3.RIGHT, -0.6) * Vector3(cos(a), sin(a), 0) * size * (1.0 if i % 2 == 0 else 0.5), size * 0.2, 0.0])
	RayFx.light(root, HALO, rays, life, {"tip": 0.9, "taper": 0.8})


func light() -> Array:
	return HALO


func _tick_color() -> Color:
	return Color(HALO[1])


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	var f := Winter.form(rec)
	match rec.ground:
		"triage_glint":
			Winter.toss(root, Winter.feather(f), 5 + 3 * f, Vector3(0, 1.0, 0) * sc, 1.6, 1.4, 0.34 * sc, 0.7)
			_rings(root, f, 0.75 * sc, 1.0 * sc, 0.45)
		"nanite_mend":
			Winter.wind(root, Winter.feather(f), 8 + 4 * f, 0.9 * sc, 1.9 * sc, 0.4 * sc, 0.9)
			_rings(root, f, 0.85 * sc, 0.3 * sc, 0.6, 2)
		"halo_field":
			_descend(root, f, sc, 1.0)
			Winter.toss(root, Winter.feather(f), 6 + 3 * f, Vector3(0, 2.0, 0) * sc, 1.2, 0.4, 0.34 * sc, 1.0)
		"mass_reboot":
			# It opens every wing it has, under a column of light.
			Winter.wings(root, f, PAIRS[f], 1.6 * sc, 1.3, Vector3(0, 1.2, -0.45) * sc)
			_rings(root, f, 1.5 * sc, 2.5 * sc, 1.1, 1 + f, 0.1)
			RayFx.light(root, HALO, [RayFx.column(Vector3(0, 0, -0.5) * sc, (0.8 + 0.2 * f) * sc, 7.0)], 0.7, {"floor": 1.3 * sc}).power = 0.4
			Winter.toss(root, Winter.feather(f), 12 + 5 * f, Vector3(0, 1.8, 0) * sc, 3.2, 2.2, 0.4 * sc, 1.3, 0.1)
		_:
			var reach: float = rec.get("reach", 6.0)
			Winter.hoops(root, HALO, [[0.1, reach, 0.16, 0.0], [0.1, reach * 0.82, 0.09, 0.1]], 0.75, {"swell": Vector2(0.12, 1.0), "strength": 0.7})
			Winter.toss(root, Winter.feather(f), 5 + 2 * f, Vector3(0, 0.9, 0) * sc, 2.0, 1.4, 0.32 * sc, 0.8)


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	if rec.ground != "mass_reboot":
		return
	var a = AbilityFx._ability_of(u, "R")
	var r := float(ev.get("ally_radius", a.ally_radius if a != null else 12.0))
	var f := Winter.form(rec)
	Winter.hoops(root, HALO, [[0.12, r, 0.34, 0.12], [0.12, r * 0.8, 0.16, 0.26], [0.12, r * 0.55, 0.12, 0.36]], 0.95, {"swell": Vector2(0.1, 1.0), "beads": 8.0, "bead_speed": 0.6, "strength": 0.8})
	# Feathers come down over the whole of it.
	PropFx.play(root, Winter.feather(f), 18 + 8 * f, 1.7, r + 3.0, func(i: int, t: float) -> Transform3D:
		var far := sqrt((i + 1.0) / (19.0 + 8 * f)) * r * 0.92
		t -= 0.1 + 0.3 * far / r
		if t <= 0.0 or t >= 1.2:
			return PropFx.GONE
		var at := Vector3(sin(i * 2.39996) * far + 0.22 * sin(t * 4.0 + i), 1.8 * (1.0 - t / 1.2) + 0.08, cos(i * 2.39996) * far)
		return Transform3D(Basis(Vector3.UP, i + t) * Basis(Vector3.RIGHT, 1.1 + 0.5 * sin(t * 4.0 + i)) * Basis.from_scale(Vector3.ONE * 0.5 * PropFx.pop(t, 1.2, 0.15, 0.25)), at), {"glow": 0.8})


## The halo comes down from over the head and stops round the body.
func _descend(root: Node3D, f: int, sc: float, life: float) -> void:
	var ring := Node3D.new()
	root.add_child(ring)
	ring.position.y = 2.7 * sc
	_rings(ring, f, 1.05 * sc, 0.0, life, 1)
	ring.create_tween().tween_property(ring, "position:y", 1.0 * sc, 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func help(root: Node3D, rec: Dictionary, sc: float, u, src) -> bool:
	var f := Winter.form(rec)
	match rec.ground:
		"halo_field":
			_descend(root, f, sc, 1.3)
			# Wings close round whoever is kept safe.
			PropFx.play(root, Winter.feather(f), 12 + 2 * f, 1.3, 4.0, func(i: int, t: float) -> Transform3D:
				var a := TAU * i / (12.0 + 2 * f)
				var shut := smoothstep(0.0, 0.35, t)
				var tall := (1.25 if cos(a) < 0.4 else 0.8) * sc
				return Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, lerpf(0.9, -0.08, shut)) * Basis.from_scale(Vector3(1.5, 1, 1) * tall * PropFx.pop(t, 1.3, 0.15, 0.25)), Vector3(sin(a) * 0.8, 0.12, cos(a) * 0.8) * sc), {"glow": 0.8})
			_crosses(root, sc, 2, 0.4, 0.8)
		"mass_reboot":
			Winter.wings(root, f, PAIRS[f], 0.95 * sc, 1.2, Vector3(0, 1.1, -0.35) * sc)
			_rings(root, f, 0.7 * sc, 2.3 * sc, 1.1)
			_crosses(root, sc, 5, 0.5, 1.1)
		"nanite_mend":
			Winter.wind(root, Winter.feather(f), 6 + 3 * f, 0.9 * sc, 2.0 * sc, 0.38 * sc, 0.95)
			_rings(root, f, 0.8 * sc, 0.3 * sc, 0.8)
			_crosses(root, sc, 3, 0.5, 0.9)
		_:
			Winter.toss(root, Winter.feather(f), 3 + f, Vector3(0, 1.4, 0) * sc, 0.8, 0.6, 0.26 * sc, 0.7)
			_crosses(root, sc, 1, 0.38, 0.7)
	if rec.ground == "halo_field" and AbilityFx._ok(src) and src != u:
		var stream := StrandFx.cord(src, u, 0.6, HALO, [], 0.26)
		if stream != null:
			for l in stream.lines:
				l.mat.set_shader_parameter("beads", 6.0)
				l.mat.set_shader_parameter("bead_speed", 3.0)
	return true


## Glint: a small angel's dart, three feathers behind a turning halo.
func head(node: Node3D, rec: Dictionary, w: float) -> void:
	var f := Winter.form(rec)
	node.add_child(AbilityFx.sprite(Color(1.6, 1.45, 1.1), w * 0.8, "dot", Vector3.ZERO))
	var spin := HandShots.spinner(node, 4.0)
	var n := 3 + f
	PropFx.play(spin, Winter.feather(f), n, 60.0, 4.0, func(i: int, _t: float) -> Transform3D:
		var a := TAU * i / n
		return Transform3D(Basis(Vector3.BACK, a) * Basis(Vector3.RIGHT, -PI * 0.5 + 0.35) * Basis.from_scale(Vector3(1.3, 1, 1) * w * 2.2), Basis(Vector3.BACK, a) * Vector3(0, w * 0.12, w * 0.3)), {"glow": 1.0})
	StrandFx.up(spin, StrandFx.hoop(), HALO, [[Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3.ONE * w * 0.85), Vector3(0, 0, w * 0.35)), 0.0, w * 0.26]], 60.0, {"taper": 0.0})
	RayFx.light(node, _tone(f), [[Vector3.ZERO, Vector3(0, 0, -w * (3.6 + f)), w * 0.7, 0.0]], 60.0, {"tip": 0.9, "taper": 0.7, "flow": 5.0})


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	if rec.ground != "triage_glint":
		return
	var f := Winter.form(rec)
	_flare(root, Vector3.ZERO, 1.4 * sc, 0.4)
	_rings(root, f, 1.1 * sc, -0.4 * sc, 0.5)
	Winter.toss(root, Winter.feather(f), 5 + 2 * f, Vector3.ZERO, 2.0, 1.8, 0.3 * sc, 0.7)


## Light first, then what is left of a wing.
func moment(what: String, ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> void:
	super(what, ev, u, target, root, rec)
	var f := Winter.form(rec)
	match what:
		"bounce", "snap":
			Winter.toss(root, Winter.feather(f), 4 + 2 * f, Vector3(0, 1.0, 0), 1.6, 1.4, 0.3, 0.7)
		"collapse":
			Winter.toss(root, Winter.feather(f), 6 + 3 * f, Vector3(0, 1.8, 0), 1.2, 0.3, 0.34, 1.2)


## Basic attack: one feather, quill first, and a thread of light.
func bolt(node: Node3D, rec: Dictionary, _u) -> void:
	var f := Winter.form(rec)
	Winter.one(HandShots.spinner(node, 7.0), Winter.feather(f), HandShots.FLIGHT, 2.0, func(_t: float) -> Transform3D:
		return Transform3D(Basis(Vector3.RIGHT, -PI * 0.5) * Basis.from_scale(Vector3(0.9, 0.62, 0.9)), Vector3(0, 0, 0.3)), 1.0)
	RayFx.light(node, HALO, [[Vector3(0, 0, 0.3), Vector3(0, 0, -1.3 - 0.3 * f), 0.24, 0.0]], HandShots.FLIGHT, {"foot": 0.05, "tip": 0.7, "taper": 0.6, "flow": 10.0, "boil": 0.2})


func loose(f: Node3D, _rec: Dictionary, _u) -> void:
	HandShots.hoop(f, HALO, 0.32, 0.25, 0.06)


func landed(root: Node3D, rec: Dictionary, _u) -> void:
	_flare(root, Vector3.ZERO, 0.6, 0.26)
	HandShots.hoop(root, _tone(Winter.form(rec)), 0.36, 0.28, 0.0, 0.1)
	Winter.toss(root, Winter.feather(Winter.form(rec)), 2, Vector3.ZERO, 0.9, 0.9, 0.2, 0.5)


# --------------------------------------------------------- leaving and dying

## The hands open, empty: feathers come down where it was.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := Winter.form(rec)
	_rings(root, f, 0.8 * sc, 2.2 * sc, 1.1, 1 + f)
	Winter.toss(root, Winter.feather(f), 7 + 4 * f, Vector3(0, 2.4, 0) * sc, 1.1, 0.5, 0.36 * sc, 1.6)
	RayFx.light(root, HALO, [RayFx.column(Vector3.ZERO, 0.6 * sc, 6.0)], 0.7, {"floor": 0.9 * sc}).power = 0.35
	return true


## The wings close and it folds down to a paper angel, all on the model. When
## that goes (1.55 s) its halo lies on the floor and goes out.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := Winter.form(rec)
	Winter.toss(root, Winter.feather(f), 5 + 3 * f, Vector3(0, 1.3, 0) * sc, 1.3, 0.9, 0.34 * sc, 1.2)
	MomentKit.later(root, 1.55, func() -> void:
		_rings(root, f, 0.75 * sc, 0.12, 1.0)
		Winter.sparks(root, Color(HALO[1]), Vector3(0, 0.2, 0), 10 + 5 * f, 1.4))
	return true
