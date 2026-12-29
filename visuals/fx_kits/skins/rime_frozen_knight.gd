extends "res://visuals/fx_kits/rime.gd"
## Frozen Knight (Rime): the winter he guarded the gate through. A knight's
## lance of clear ice, a field where the swords of the fallen still stand,
## heater shields that turn round him, and a ring of great blades for the
## freeze. Presentation only.

const Ice := preload("res://visuals/fx_kits/skins/ice.gd")


## Swords in a ring `r` wide, `tall` high, stuck at all angles.
static func _stuck(count: int, r: float, tall: float, delay := 0.0, lean := 0.35, turn := 0.0) -> Array:
	var out := []
	for i in count:
		var a := TAU * (i + 0.35 * RiseFx.odd(i * 3)) / count + turn
		var way := Vector3(sin(a), 0, cos(a))
		var high := tall * (0.8 + 0.4 * RiseFx.odd(i * 7)) * (0.7 if way.z > 0.5 else 1.0)
		var tip := Basis(way.cross(Vector3.UP).normalized(), -lean * (0.4 + RiseFx.odd(i * 5)))
		out.append([Transform3D(tip * Basis(Vector3.UP, i * 1.9) * Basis.from_scale(Vector3(high, high, high)), way * r - Vector3(0, 0.12 * high, 0)), delay + 0.015 * i])
	return out


## Heater shields standing round someone, facing out.
static func _wall(root: Node3D, count: int, r: float, y: float, size: float, life: float, spin: float) -> void:
	PropFx.play(root, Ice.heater(), count, life, r + y + size, func(i: int, t: float) -> Transform3D:
		var a := TAU * i / count + spin * t
		return Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -0.08) * Basis.from_scale(Vector3.ONE * size * PropFx.pop(t, life, 0.2, 0.2)), Vector3(sin(a) * r, y + 0.04 * sin(t * 2.0 + i), cos(a) * r)), {"glow": 0.7, "rough": 0.15})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	SkinKit.painting = null
	match rec.ground:
		"ice_lance":
			Ice.grow(root, RiseFx.ring(6, 0.7 * sc, Vector3(0.24, 0.7, 0.24) * sc, 0.45), 0.55)
			Ice.puffs(root, PuffFx.ring(6, 0.45 * sc, 0.55 * sc, 1.8, 0.4), 0.55, 0.4)
		"floe":
			Ice.swords(root, _stuck(1, 0.75 * sc, 1.5 * sc, 0.0, 0.0), 0.6, 3.0)
			Ice.puffs(root, PuffFx.ring(9, 0.5 * sc, 0.7 * sc, 2.4, 0.3), 0.8, 0.4)
		"frost_shell":
			Ice.grow(root, RiseFx.ring(9, 0.98 * sc, Vector3(0.46, 1.5, 0.4) * sc, -0.14), 0.7)
			Ice.shatter(root, Vector3(0, 1.0, 0) * sc, 8, 2.0, 2.0, 0.18 * sc, 0.6)
		"whiteout":
			Ice.swords(root, _stuck(6, 0.95 * sc, 1.5 * sc, 0.0, 0.3), 0.8, 3.0)
			Ice.puffs(root, PuffFx.ring(10, 0.6 * sc, 0.8 * sc, 2.6, 0.5), 0.8, 0.5)
		_:
			Ice.grow(root, RiseFx.ring(5, 0.6 * sc, Vector3(0.2, 0.55, 0.2) * sc, 0.4), 0.55)
			Ice.shatter(root, Vector3(0, 0.6, 0) * sc, 5, 1.8, 2.0, 0.14 * sc, 0.5)


## Cryo Field: a frozen battlefield, for as long as the field stands. Low, so
## the fight on it stays readable.
func fill(field, zone: Node3D, _rec: Dictionary) -> void:
	SkinKit.painting = null
	var r: float = field.ability.radius
	var from: float = field.ability.delay
	var last := maxf(field.ability.duration, 0.3)
	Ice.swords(zone, _stuck(9, r * 0.80, 0.95, from, 0.5), last, r + 2.0)
	Ice.swords(zone, _stuck(4, r * 0.38, 0.75, from + 0.12, 0.6, 0.6), last, r + 2.0)
	Ice.grow(zone, RiseFx.ring(12, r * 0.88, Vector3(0.3, 0.5, 0.3), 0.45, from, 0.6), last)
	# Two shields somebody let go of.
	PropFx.play(zone, Ice.heater(), 2, from + last, r + 1.0, func(i: int, t: float) -> Transform3D:
		var a := 1.1 + PI * i
		return Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -1.05) * Basis.from_scale(Vector3.ONE * 0.8 * PropFx.pop(t - from - 0.1, last - 0.1, 0.15, 0.3)), Vector3(sin(a) * r * 0.58, 0.22, cos(a) * r * 0.58)), {"glow": 0.6, "rough": 0.2})
	Ice.puffs(zone, PuffFx.ring(12, r * 0.5, 0.9, 1.4, 0.3, from), 1.0, 0.4)


## Frost Shell: four shields of ice march round him while it holds.
func aura(root: Node3D, _rec: Dictionary, life: float, sc: float) -> void:
	SkinKit.painting = null
	_wall(root, 4, 1.0 * sc, 0.95 * sc, 1.1 * sc, life, 1.5)
	Ice.grow(root, RiseFx.ring(8, 0.85 * sc, Vector3(0.22, 0.42, 0.22) * sc, 0.4, 0.2), life)


func land(area, root: Node3D, _rec: Dictionary, _mat: ShaderMaterial) -> void:
	SkinKit.painting = null
	var r: float = area.radius
	# A crown of great swords round whoever stood there, ice between them.
	Ice.swords(root, _stuck(7, r * 0.42, r * 0.78, 0.0, 0.22), 1.3, r * 2.0)
	Ice.swords(root, _stuck(12, r * 0.78, r * 0.46, 0.07, 0.45, 0.3), 1.15, r * 2.0)
	Ice.grow(root, RiseFx.ring(10, r * 0.60, Vector3(r * 0.2, r * 0.42, r * 0.2), 0.5, 0.04), 1.2)
	Ice.grow(root, RiseFx.ring(16, r * 0.86, Vector3(r * 0.13, r * 0.24, r * 0.13), 0.65, 0.1), 1.1)
	Ice.shatter(root, Vector3(0, 0.5, 0), 16, r * 1.1, 4.0, 0.3, 0.9)
	Ice.puffs(root, PuffFx.ring(14, r * 0.45, 1.0, 2.4, 0.7), 1.0, 0.45)


## Ice Lance: a tournament lance of clear ice, guard and all.
func head(node: Node3D, _rec: Dictionary, w: float) -> void:
	SkinKit.painting = null
	var lance := PropFx.made("ice_tilting_lance", func(st: SurfaceTool) -> void:
		var ice := PropFx.paint("8FD6FF", 0.4)
		var pale := PropFx.paint("F2FBFF", 0.55)
		# Along +Y here, laid down below: grip, guard, then the long cone.
		PropFx.lathe(st, [[0.035, 0.0, PropFx.paint("1F3A78")], [0.035, 0.20, PropFx.paint("C8A860")], [0.17, 0.17, PropFx.paint("C8A860")], [0.17, 0.20, pale], [0.075, 0.30, ice], [0.055, 0.62, pale], [0.045, 0.66, ice], [0.0, 1.0, ice]], 8)
		for i in 3:
			var a := TAU * i / 3.0
			PropFx.box(st, Vector3(cos(a), 0, sin(a)) * 0.055 + Vector3(0, 0.5, 0), Vector3(0.02, 0.5, 0.02), pale, 0.2))
	PropFx.play(node, lance, 1, 60.0, 4.0, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Basis(Vector3.BACK, t * 5.0) * Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3(w * 2.1, w * 4.2, w * 2.1)), Vector3(0, 0, -w * 2.6)), {"glow": 0.9, "rough": 0.12})
	RayFx.light(node, Ice.LINE, [[Vector3(0, 0, -w * 1.4), Vector3(0, 0, -3.4 * w), w * 0.7, 0.0]], 60.0, {"flow": 8.0, "tip": 0.8, "taper": 0.7})
	node.add_child(FrostPath.new())


func hit(root: Node3D, _rec: Dictionary, sc: float, _u, _src) -> void:
	SkinKit.painting = null
	Ice.shatter(root, Vector3.ZERO, 8, 3.0, 2.4, 0.2 * sc, 0.6)


# --------------------------------------------------------- leaving and dying

## The block has slid away: chips of it are left, and the frost it stood on.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	# Crumbs off the foot of the block, which has just slid up and away.
	Ice.shatter(root, Vector3(0, 0.8, 0) * sc, 7, 0.7, 0.4, 0.14 * sc, 0.8)
	Ice.grow(root, RiseFx.ring(8, 0.82 * sc, Vector3(0.2, 0.35, 0.2) * sc, 0.5), 1.1)
	Ice.puffs(root, PuffFx.ring(9, 0.6 * sc, 0.6 * sc, 1.0, 0.3), 0.9, 0.4)
	return true


## The ice bursts off him first. The empty suit lies down on its own; then a
## last sword stands where he kept watch.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	Ice.shatter(root, Vector3(0, 1.3, 0) * sc, 18, 2.8, 2.8, 0.24 * sc, 0.9)
	Ice.puffs(root, PuffFx.ring(7, 0.4 * sc, 0.6 * sc, 1.4, 0.8), 0.7, 0.35)
	MomentKit.later(root, VoyagerMoments.BODY_GONE - 0.1, func() -> void:
		SkinKit.painting = null
		Ice.swords(root, [[Transform3D(Basis(Vector3.BACK, 0.1) * Basis(Vector3.UP, 0.4) * Basis.from_scale(Vector3.ONE * 1.3 * sc), Vector3(0, -0.15, 0)), 0.0]], 1.0, 2.5)
		Ice.grow(root, RiseFx.ring(7, 0.45 * sc, Vector3(0.18, 0.35, 0.18) * sc, 0.5), 1.0)
		Ice.puffs(root, PuffFx.ring(9, 0.4 * sc, 0.6 * sc, 1.1, 0.5), 0.9, 0.45))
	return true
